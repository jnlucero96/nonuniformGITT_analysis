function S = replay_gitt_step(cfg, channel, direction, steps)
%REPLAY_GITT_STEP Re-simulate GITT steps as the fit did.
%   S = REPLAY_GITT_STEP(CFG, CHANNEL, DIRECTION, STEPS)
%
%   CFG        struct with the fields data_dir, the absolute path of the folder
%              of the processed files, and results_dir, the absolute path of
%              the results folder
%   CHANNEL    number of an Arbin channel of the study, scalar 1 or 2
%   DIRECTION  char or string: 'ch' or 'dis'
%   STEPS      integers, 1-based indices in run order, numbered as the
%              parameters file's SOC_RC_double_<DIRECTION>_joint
%   S          1 x numel(STEPS) struct array, one element per step, in the
%              order of STEPS
%
%   EACH ELEMENT OF S
%     soc0              the SOC at the pulse onset (fraction)
%     t                 seconds from the pulse onset, the cycler's timestamps
%     I, v              measured current [A] (positive on discharge), voltage [V]
%     v_sim             simulated terminal voltage [V]
%     rmse_time         [V], weighted by the trapezoid weights of the samples,
%                       summing to 1
%   The per-sample fields are N x 1 columns.

    if ~(ischar(direction) || isstring(direction)) || ...
       ~ismember(char(direction), {'ch', 'dis'})
        error('replay_gitt_step:direction', 'DIRECTION must be ''ch'' or ''dis''.');
    end
    direction = char(direction);

    if ~(isnumeric(channel) && isscalar(channel) && ismember(channel, [1 2]))
        error('replay_gitt_step:channel', 'CHANNEL must be 1 or 2.');
    end
    src = load_sources(cfg, channel, direction);

    st  = stage_table();
    row = st(strcmp(st.variant, ['double_' direction '_joint']), :);
    if ~strcmp(row.soc_init_offset{1}, 'head')
        error('replay_gitt_step:offset', ...
              ['stage_table gives double_%s_joint the SOC_init offset ''%s''; ' ...
               'this replay reads SOC_init off the head of the OCV grid and ' ...
               'does not implement another rule.'], direction, row.soc_init_offset{1});
    end
    ocv_interp = row.ocv_interp{1};
    SOC_init   = src.SOC_grid(1:end-1);

    n = size(src.pulse_seg, 1);
    steps = reshape(steps, 1, []);
    if ~isempty(steps) && (any(steps ~= fix(steps)) || any(steps < 1) || any(steps > n))
        error('replay_gitt_step:step', ...
              'STEPS must be integers between 1 and %d.', n);
    end

    S = repmat(blank_step(), 1, numel(steps));
    for j = 1:numel(steps)
        k = steps(j);

        % The names and the forms are the stage walk's, on the raw timestamps.
        idx      = src.pulse_seg(k, 1):src.relax_seg(k, 2);
        time_res = reshape(src.time(idx), 1, []);
        I_res    = reshape(src.I(idx),    1, []);
        v_res    = reshape(src.v(idx),    1, []);
        dtv      = diff(time_res).';
        SOC_res  = SOC_init(k) - 1/(3600*src.Q) * cumtrapz(time_res, I_res);
        OCV_res  = interp1(src.SOC_grid, src.OCV_grid, SOC_res, ocv_interp, 'extrap');
        R0_res   = interp1(src.SOC_R0, src.R0_samples, SOC_res, 'linear', 'extrap');
        v_id     = ecm_sim(I_res', OCV_res', R0_res', src.R(:, k), src.tau(:, k), ...
                           dtv, zeros(2, 1));
        e_post   = v_res - v_id';
        w        = trapz_weights(dtv);
        se       = w .* (e_post(:) .* e_post(:));

        S(j).soc0      = SOC_init(k);
        S(j).t         = (time_res - time_res(1)).';   % shifted for output only
        S(j).I         = I_res(:);
        S(j).v         = v_res(:);
        S(j).v_sim     = v_id(:);
        S(j).rmse_time = sqrt(sum(se));
    end
end

function s = blank_step()
    s = struct('soc0', [], 't', [], 'I', [], 'v', [], 'v_sim', [], 'rmse_time', []);
end

function src = load_sources(cfg, channel, direction)
%LOAD_SOURCES The DATA struct of the stage walk, plus the fitted R and tau.
    gold = result_file(cfg, channel, 'parameters');
    if ~isfile(gold)
        error('replay_gitt_step:missingSource', 'Missing source file %s', gold);
    end
    src = load_gitt_run(cfg, channel, direction);

    variant = ['double_' direction '_joint'];
    P = load(gold, ['R1_' variant], ['R2_' variant], ['tau1_' variant], ...
                   ['tau2_' variant], ['SOC_R0_' direction '_pulses'], ...
                   ['R0_' direction '_pulses']);
    src.SOC_R0     = P.(['SOC_R0_' direction '_pulses']);
    src.R0_samples = P.(['R0_' direction '_pulses']);
    src.R          = [reshape(P.(['R1_' variant]),   1, []); ...
                      reshape(P.(['R2_' variant]),   1, [])];
    src.tau        = [reshape(P.(['tau1_' variant]), 1, []); ...
                      reshape(P.(['tau2_' variant]), 1, [])];
end
