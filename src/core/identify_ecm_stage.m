function res = identify_ecm_stage(stage, data, cfg)
%IDENTIFY_ECM_STAGE Identify one ECM stage over its GITT steps.
%   RES = IDENTIFY_ECM_STAGE(STAGE, DATA, CFG)
%
%   Inputs
%     STAGE  table, one row, with columns
%              variant          char
%              order            double; RC branches this stage's PSO call fits
%              window           'pulse' | 'relax' | 'joint'
%              id_type          double; cost selector, the model order of the
%                               cost simulation
%              soc_init_offset  'head' = (1:end-1), 'tail' = (2:end)
%              lb, ub           bounds on the UNIT BOX, interleaved
%                               [x_R1 s_1 x_R2 s_2 ...]; numel(lb) is 2*order
%              tau_window       [tau_min tau_max], seconds
%              R_log            [L U], log10 bounds on R
%              vrc0_rule        'zeros', 'v1_from_data' or 'n/a'; initial
%                               condition for the POST-FIT simulation
%              ocv_interp       interp1 method for the SOC -> OCV interpolation
%              cost_inputs      'direct', 'relax_rebaselined' or 'n/a'; what the
%                               PSO OBJECTIVE is fed
%     DATA   struct with fields
%              time        signal vector, s
%              I           signal vector, A (I > 0 on discharge)
%              v           signal vector, V
%              pulse_seg, relax_seg
%                          row pairs [start_index, end_index] into the signal
%                          vectors; relax_seg(i) follows pulse_seg(i)
%              SOC_grid    SOC, fraction
%              OCV_grid    OCV, V
%              Q           Ah
%              SOC_R0      SOC of the R0 samples, fraction
%              R0_samples  R0 at SOC_R0
%     CFG    struct with fields
%              seed_base       integer
%              swarm_size      particles
%              max_iterations  iterations
%              use_parallel    logical
%              max_workers     workers (Inf takes the pool size)
%              cost_weight     name; 'time' weights by elapsed time, 'sample'
%                              weights every logged sample equally
%              profile         'production'
%              overrides       1-by-n cell array of setting names
%              ocv_grid        'full'
%
%   Outputs
%     Every returned array is indexed by position within `steps` and is
%     numel(steps) long: position j is step steps(j).
%     RES.SOC   1 x n, fraction, the SOC at the start of each identified step
%     RES.R     order x n, ohms
%     RES.tau   order x n, seconds
%     RES.rmse       1 x n, V, sample-weighted, from the post-fit simulation
%     RES.rmse_time  1 x n, V, the same residual reduced by the trapezoid time
%                weights
%     RES.provenance  struct; what was run, with what settings. provenance.dt is
%                the text 'native', and provenance.n_samples gives the raw sample
%                count of each step.

    if height(stage) ~= 1
        error('identify_ecm_stage:notOneRow', ...
              ['STAGE must be exactly one row of stage_table; got %d. ' ...
               'Indexing row 1 of a wider slice would identify a different ' ...
               'stage than the caller asked for.'], height(stage));
    end

    % The R0_* rows are refused with their own identifier, so a caller learns
    % which situation it is in from the message alone. The guard reads the
    % order: the reason these rows cannot be walked is a property of the stage
    % itself.
    if stage.order == 0
        error('identify_ecm_stage:r0Stage', ...
              ['Stage ''%s'' is an R0 stage (order 0) and is not identified ' ...
               'by PSO. R0 is the instantaneous ohmic jump abs(dv)/abs(dI) at ' ...
               'the first sample of each segment, computed directly and never ' ...
               'optimized. The row carries no bounds, so there is ' ...
               'nothing for particleswarm to search. ' ...
               'R0 is computed by phase_identify.'], ...
              stage.variant{1});
    end

    switch stage.window{1}
        case 'pulse', seg = [data.pulse_seg(:,1), data.pulse_seg(:,2)];
        case 'relax', seg = [data.relax_seg(:,1), data.relax_seg(:,2)];
        case 'joint', seg = [data.pulse_seg(:,1), data.relax_seg(:,2)];
        otherwise,    error('identify_ecm_stage:window', 'Unknown window.');
    end

    switch stage.soc_init_offset{1}
        case 'head',  SOC_init = data.SOC_grid(1:end-1);
        case 'tail',  SOC_init = data.SOC_grid(2:end);
        otherwise,    error('identify_ecm_stage:offset', 'Unknown SOC offset.');
    end

    % Every GITT step this stage's window provides.
    steps = 1:size(seg, 1);

    order       = stage.order;
    lb          = stage.lb{1};
    ub          = stage.ub{1};
    ocv_interp  = stage.ocv_interp{1};
    cost_inputs = stage.cost_inputs{1};
    opts        = pso_options(cfg);

    % The decode windows. stage.tau_window{1} is the numeric pair
    % [tau_min tau_max]; tau_coords turns it into the window struct that
    % carries phi_min, phi_max, delta_min and the order's separation headroom.
    tau_window  = tau_coords('window', stage.tau_window{1}(1), ...
                             stage.tau_window{1}(2), stage.order);
    R_log       = stage.R_log{1};

    % Parallel over steps. The GITT steps are
    % independent -- each cuts its own segment, seeds its own RNG from
    % cfg.seed_base + ind_id, and runs its own particleswarm -- so this is the
    % coarse-grained axis. PSO_OPTIONS pins UseParallel false; cfg.use_parallel
    % steers this loop.
    %
    % SOC, R and tau are position-indexed so the loop body has no
    % order-dependent growth. Positions follow `steps` in order.
    nSteps = numel(steps);
    if cfg.use_parallel
        % Independent caps, both needed. LIMIT_POOL sizes the POOL, which
        % is what actually leaves cores free -- parfor's M argument alone still
        % lets MATLAB open a default-sized pool first, so asking for fewer
        % workers than the machine has cores would still start a worker per
        % core. The M argument then bounds the LOOP, so a pool someone else
        % opened larger still cannot pull more workers in.
        limit_pool(cfg.max_workers);
        nWorkers = cfg.max_workers;
    else
        nWorkers = 0;
    end

    SOC_p       = zeros(1, nSteps);
    R_p         = zeros(order, nSteps);
    tau_p       = zeros(order, nSteps);
    rmse_p      = zeros(1, nSteps);
    rmse_time_p = zeros(1, nSteps);
    n_samples_p = zeros(1, nSteps);
    bounds_hit  = 0;

    % Hoisted out of the loop so each worker is handed plain values.
    vrc0_rule   = stage.vrc0_rule{1};
    id_type     = stage.id_type;
    seed_base   = cfg.seed_base;
    cost_weight = cfg.cost_weight;

    parfor (ii = 1:nSteps, nWorkers)
        ind_id = steps(ii);
        % The tester samples adaptively: densely through a pulse, sparsely
        % through a relaxation, with occasional longer intervals where a sample
        % was dropped. The exact zero-order hold integrates on these native
        % intervals and needs no uniform grid.
        %
        % The _res suffix names the arrays cut from the segment (time_res,
        % I_res, v_res, SOC_res, OCV_res, R0_res); they hold native samples.
        idx = seg(ind_id,1):seg(ind_id,2);
        time_res = reshape(data.time(idx), 1, []);
        I_res    = reshape(data.I(idx),    1, []);
        v_res    = reshape(data.v(idx),    1, []);
        dtv      = diff(time_res).';        % (N-1) x 1, seconds
        n_samples_p(ii) = numel(idx);

        SOC_0    = SOC_init(ind_id);
        SOC_res  = SOC_0 - 1/(3600*data.Q) * cumtrapz(time_res, I_res);
        % Only the OCV interpolation method is stage-driven. The R0 method is
        % 'linear' for every stage and stays hard-coded, so it cannot drift
        % with the OCV one by accident.
        OCV_res  = interp1(data.SOC_grid, data.OCV_grid, SOC_res, ocv_interp, 'extrap');
        R0_res   = interp1(data.SOC_R0, data.R0_samples, SOC_res, 'linear', 'extrap');

        SOC_p(ii) = SOC_0;

        % time, OCV and dt are the same for every stage. What the cost is fed
        % for I, v and R0 depends on cost_inputs; d.time is assigned first
        % because the 'relax_rebaselined' current is sized from it.
        %
        % d is initialised empty in each iteration. Under PARFOR that is
        % required: a struct assembled field by field across a switch cannot be
        % classified as a loop temporary, and the loop is rejected with
        % "Unable to classify variable 'd'". It also guarantees that no field
        % survives from one step into the next.
        d = struct();
        d.time = time_res' - time_res(1);
        d.OCV  = OCV_res';
        d.dt         = dtv;
        d.tau_window = tau_window;
        d.R_log      = R_log;

        % The quadrature weights are built once per step, not per objective
        % call: particleswarm evaluates the objective at every iteration, up to
        % cfg.max_iterations, and, under UseVectorized, against the whole swarm
        % at once, so rebuilding them inside the cost would repeat the same
        % N-element construction on every call. Normalised, sum(w) == 1, so J
        % stays in volts.
        d.cost_weight = cost_weight;
        if strcmp(cost_weight, 'time')
            d.w = trapz_weights(dtv);
        else
            d.w = [];
        end

        switch cost_inputs
            case 'direct'
                d.I  = I_res';
                d.v  = v_res';
                d.R0 = R0_res';

            case 'relax_rebaselined'
                % Relaxation-only inputs: R0 zeroed, a constant negated
                % current, and the voltage shifted so that its first sample
                % equals v_res(end).
                % The bracket is negated as a whole and then shifted.
                % Floating-point addition is not associative, so the
                % operand order defines the value.
                d.I  = -I_res(1)*ones(size(d.time));
                d.v  = -(OCV_res' - R0_res'.*I_res' - v_res');
                d.v  = d.v - d.v(1) + v_res(end);
                d.R0 = 0;

            otherwise
                error('identify_ecm_stage:costInputs', ...
                      'Unknown cost_inputs ''%s''.', cost_inputs);
        end

        cost = @(x) pso_cost(x, d, id_type);
        rng(seed_base + ind_id, 'twister');
        myfit = particleswarm(cost, numel(lb), lb, ub, opts);

        % TAU_COORDS makes tau_1 < tau_2 < ... true by construction, so this
        % asserts. A failure here means the coordinate transform is broken: an
        % unordered optimum is not representable.
        [Rk, tauk] = ecm_decode(myfit, order, tau_window, R_log);
        if any(diff(tauk) <= 0)
            error('identify_ecm_stage:tauNotOrdered', ...
                  ['Decoded taus are not strictly ascending: %s. ' ...
                   'TAU_COORDS guarantees this by construction, so reaching ' ...
                   'here means the coordinate transform is broken.'], ...
                  mat2str(tauk.'));
        end
        R_p(:,ii)   = Rk;
        tau_p(:,ii) = tauk;

        % Bounds hit: a coordinate within the tolerance below of either edge of
        % the unit box counts. A nonzero count means the optimum sits at the
        % edge of its coordinate box; the total is stored in the provenance.
        bounds_hit = bounds_hit + nnz(myfit(:).' < 1e-3 | myfit(:).' > 1 - 1e-3);

        % post-fit simulation: a different initial condition
        switch vrc0_rule
            case 'zeros'
                vrc0 = zeros(order, 1);
            case 'v1_from_data'
                vrc0 = OCV_res(1) - R0_res(1)*I_res(1) - v_res(1);
            otherwise
                error('identify_ecm_stage:vrc0', 'Unknown vrc0 rule.');
        end
        % The segment's real I, OCV and R0. For a 'relax_rebaselined' stage d.I,
        % d.OCV and d.R0 are the cost's rebaselined inputs; the two sets are
        % identical whenever cost_inputs is 'direct'. The RMSE is taken against
        % the measured v_res.
        v_id = ecm_sim(I_res', OCV_res', R0_res', Rk, tauk, dtv, vrc0);
        e_post = v_res - v_id';
        % Both reductions of the same residual, always, whatever cost_weight
        % was. The weights are rebuilt here because d.w is empty when
        % cost_weight is 'sample'; it is one extra O(N) build per step, against
        % the PSO that just ran.
        rmse_p(ii)      = rmse(v_res, v_id');
        rmse_time_p(ii) = sqrt(sum(trapz_weights(dtv) .* (e_post(:) .* e_post(:))));
    end

    res.SOC       = SOC_p;
    res.R         = R_p;
    res.tau       = tau_p;
    res.rmse      = rmse_p;
    res.rmse_time = rmse_time_p;

    % The current schema_version: the parameters are (R, tau), integrated with
    % the exact zero-order hold.
    res.provenance = struct( ...
        'variant',          stage.variant{1}, ...
        'schema_version',   2, ...
        'order',            order, ...
        'window',           stage.window{1}, ...
        'id_type',          stage.id_type, ...
        'dt',               'native', ...
        'n_samples',        n_samples_p, ...
        'tau_window',       stage.tau_window{1}, ...
        'R_log',            R_log, ...
        'lb',               lb, ...
        'ub',               ub, ...
        'ocv_interp',       ocv_interp, ...
        'cost_inputs',      cost_inputs, ...
        'swarm_size',       cfg.swarm_size, ...
        'max_iterations',   cfg.max_iterations, ...
        'cost_weight',      cfg.cost_weight, ...
        'profile',          cfg.profile, ...
        'config_overrides', {cfg.overrides}, ...
        'seed_base',        cfg.seed_base, ...
        'seed_rule',        'rng(seed_base + ind_id, ''twister'')', ...
        'ocv_grid',         cfg.ocv_grid, ...
        'n_steps',          numel(steps), ...
        'bounds_hit',       bounds_hit, ...
        'matlab_version',   version, ...
        'timestamp',        datetime('now', 'TimeZone', 'UTC'));
end
