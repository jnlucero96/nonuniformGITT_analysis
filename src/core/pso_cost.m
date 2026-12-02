function J = pso_cost(x, data, order)
%PSO_COST particleswarm objective for ECM identification.
%   J = PSO_COST(X, DATA, ORDER)
%
%   X      1 x 2*ORDER (one point) or P x 2*ORDER (a swarm), coordinates on the
%          unit cube, interleaved [x_R1, s_1, x_R2, s_2, ...]
%   DATA   struct with fields
%            I            N x 1, A (I > 0 on discharge)
%            OCV, v       N x 1, V
%            R0           N x 1 or scalar
%            dt           (N-1) x 1, s; vector of native intervals
%            tau_window   struct
%            R_log        [L U], log10 bounds on R
%            cost_weight  'sample' or 'time'; 'time' weights by elapsed time,
%                         'sample' weights every logged sample equally
%            w            N x 1, normalised trapezoid weights over the segment
%                         ('time' only)
%   ORDER  scalar, the number of RC branches
%   J      scalar (one point) or P x 1 (a swarm); RMS terminal-voltage error
%          over one segment, V

    cw = data.cost_weight;
    time_weighted = strcmp(cw, 'time');
    if ~time_weighted && ~strcmp(cw, 'sample')
        error('pso_cost:costWeight', ...
              'data.cost_weight must be ''sample'' or ''time''; got ''%s''.', cw);
    end
    if time_weighted && (~isfield(data, 'w') || isempty(data.w))
        error('pso_cost:missingWeights', ...
              ['cost_weight is ''time'' but data.w is absent. The trapezoid ' ...
               'weights are built once per step by IDENTIFY_ECM_STAGE rather ' ...
               'than per objective call; a cost that rebuilt them would pay ' ...
               'for it on every objective evaluation.']);
    end

    if size(x, 1) > 1 && size(x, 2) == 2*order
        % VECTORIZED: particleswarm hands over the whole swarm as
        % P x 2*order and wants P x 1 back. ECM_DECODE and TAU_COORDS take the
        % batch directly, so one copy of each map serves both shapes, and
        % ECM_SIM_BATCH runs the P simulations with the decay factors hoisted
        % over the segment's distinct intervals.
        [R, tau] = ecm_decode(x, order, data.tau_window, data.R_log);
        v_id = ecm_sim_batch(data.I, data.OCV, data.R0, R, tau, ...
                             data.dt, zeros(order, 1));
        E = data.v - v_id;                  % N x P
        if time_weighted
            % data.w broadcasts down the columns. The product is formed
            % elementwise and then summed, the same arithmetic as the scalar
            % path below, so the paths agree to the accumulation-order
            % tolerance of the sample path.
            J = sqrt(sum(data.w .* (E .* E), 1)).';     % P x 1
        else
            J = sqrt(mean(E .* E, 1)).';                % P x 1
        end
    else
        % SCALAR: one point. This path is the reference definition for the
        % batch path, and particleswarm may evaluate a single row.
        [R, tau] = ecm_decode(x, order, data.tau_window, data.R_log);
        v_id = ecm_sim(data.I, data.OCV, data.R0, R, tau, data.dt, zeros(order, 1));
        e = data.v - v_id;
        if time_weighted
            J = sqrt(sum(data.w .* (e .* e)));
        else
            J = rms(e);
        end
    end
end
