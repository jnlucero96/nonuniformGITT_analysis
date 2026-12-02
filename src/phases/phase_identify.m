%% settings
if ~exist('cfg', 'var') || isempty(cfg)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(root);
    addpath(genpath(fullfile(root, 'src')));
    cfg = load_config(root);
end

%% check inputs
% Phase identify fits the equivalent circuit model to every GITT step of every Channel in
% cfg.channels, one stage at a time, and stores one stage cache entry per stage in cfg.cache_dir.
% The Phase loops over cfg.channels itself, so the variable channel plays no part in it.
% The Phase reads, for each Channel, the GITT OCV file that the ocv Phase writes and the
% processed files of the GITT tests, charge_GITT for the charge stages and discharge_GITT for
% the discharge stages.
assert_writable_results(cfg);
inputFiles = {};
inputChannels = [];
for ch = cfg.channels
    in = struct();
    in.ocv = result_file(cfg, ch, 'OCV');
    in.charge_GITT = test_file(cfg, ch, 'charge_GITT');
    in.discharge_GITT = test_file(cfg, ch, 'discharge_GITT');
    files = struct2cell(in);
    inputFiles = [inputFiles; files]; %#ok<AGROW>
    inputChannels = [inputChannels; repmat(ch, numel(files), 1)]; %#ok<AGROW>
end
missing = find(~cellfun(@isfile, inputFiles), 1);
if ~isempty(missing)
    error('phase_identify:inputsMissing', ...
        ['The input file %s of Channel %d does not exist. Create the GITT OCV file with the ocv ' ...
         'Phase for this Channel or restore the results folder, and keep the processed test ' ...
         'files in %s, the folder that data_dir names in config.m.'], ...
        inputFiles{missing}, inputChannels(missing), cfg.data_dir);
end

%% select stages
% The stage table lists the stages: the R0 stages (order-0 rows) and the fitted stages.
% Every row runs.
% The identification uses every sample of the GITT OCV: cfg.ocv_grid is 'full', which load_config
% sets. stage_cache names each entry by the grid and watches the grid recorded in its provenance.
if ~strcmp(cfg.ocv_grid, 'full')
    error('phase_identify:ocvGrid', ...
          ['cfg.ocv_grid is ''%s'', and the package identifies on the full OCV grid, ' ...
           '''full'', which load_config sets. Use the configuration that load_config returns.'], ...
          char(string(cfg.ocv_grid)));
end
stages = stage_table();

% cost_weight is in the header because it selects the objective, so two runs that differ only in
% it are not comparable.
fprintf(['identify phase | ocv_grid %s | swarm %d | iters %d | ' ...
         'cost %s\n'], ...
        cfg.ocv_grid, cfg.swarm_size, cfg.max_iterations, ...
        cfg.cost_weight);
fprintf('cache: %s\n', cfg.cache_dir);

n_computed = 0;
n_cached   = 0;

%% identify
% The stage order is a dependency. The R0 stages run first, because every fitted stage
% interpolates R0 over SOC and needs those samples. R0 is never optimized: it is the instantaneous
% ohmic jump abs(dv)/abs(dI) across the first sample of a segment. identify_ecm_stage refuses
% order-0 rows, so the walk does not hand them to it.
assert_writable_results(cfg);
for channel = cfg.channels
    fprintf('\n--- Channel %d ---\n', channel);
    side = local_load_channel(channel, cfg);

    R0 = struct();
    for k = find(stages.order == 0)'
        st  = stages(k, :);
        key = struct('channel', channel, 'ocv_grid', cfg.ocv_grid, ...
                     'variant', st.variant{1});
        [res, hit] = stage_cache(key, ...
            @() local_identify_r0(st, side.(st.direction{1}), cfg), cfg);
        R0.(st.variant{1}) = res;
        local_report(st.variant{1}, hit, numel(res.R0));
        if hit, n_cached = n_cached + 1; else, n_computed = n_computed + 1; end
    end

    for k = find(stages.order > 0)'
        st = stages(k, :);

        % local_stage_data is called inside the thunk, so a cache hit does no data assembly at
        % all, and the checks inside it run only when a stage is about to be computed.
        s   = side.(st.direction{1});
        key = struct('channel', channel, 'ocv_grid', cfg.ocv_grid, ...
                     'variant', st.variant{1});
        [res, hit] = stage_cache(key, ...
            @() identify_ecm_stage(st, local_stage_data(st, s, R0), cfg), cfg);
        local_report(st.variant{1}, hit, numel(res.rmse));
        if hit, n_cached = n_cached + 1; else, n_computed = n_computed + 1; end
    end
end

fprintf('\nidentify phase done: %d computed, %d cached\n', n_computed, n_cached);
fprintf('the assemble Phase builds the parameters file from these entries\n');

%% local functions

function side = local_load_channel(channel, cfg)
%LOCAL_LOAD_CHANNEL Signals, aligned segments and OCV grid for both directions.

    for d = {'ch', 'dis'}
        s = load_gitt_run(cfg, channel, d{1});

        % SOC at the start of each step. 'head' is the sample the pulse starts from; 'tail' is the
        % sample the following relaxation starts from, the next OCV sample.
        s.SOC_init_head = s.SOC_grid(1:end-1);
        s.SOC_init_tail = s.SOC_grid(2:end);
        side.(d{1}) = s;
    end
end


function data = local_stage_data(st, s, R0)
%LOCAL_STAGE_DATA Assemble one fitted stage's inputs.

    if strcmp(st.window{1}, 'relax')
        need = sprintf('R0_%s_relax',  st.direction{1});
    else
        need = sprintf('R0_%s_pulses', st.direction{1});
    end
    r0 = R0.(need);

    % identify_ecm_stage derives SOC_init from data.SOC_grid by a fixed offset rule: 'head' is
    % SOC_grid(1:end-1) and 'tail' is SOC_grid(2:end). SOC_grid is also the OCV interpolation
    % grid, so one field serves both.

    data = struct( ...
        'time',       s.time, ...
        'I',          s.I, ...
        'v',          s.v, ...
        'pulse_seg',  s.pulse_seg, ...
        'relax_seg',  s.relax_seg, ...
        'SOC_grid',   s.SOC_grid, ...
        'OCV_grid',   s.OCV_grid, ...
        'Q',          s.Q, ...
        'SOC_R0',     r0.SOC, ...
        'R0_samples', r0.R0);
end


function res = local_identify_r0(st, s, cfg)
%LOCAL_IDENTIFY_R0 R0 for one window.

    switch st.window{1}
        case 'pulse', seg = s.pulse_seg;
        case 'relax', seg = s.relax_seg;
        otherwise
            error('phase_identify:r0Window', ...
                  'R0 stage ''%s'' has window ''%s''.', ...
                  st.variant{1}, st.window{1});
    end

    switch st.soc_init_offset{1}
        case 'head', SOC_init = s.SOC_init_head;
        case 'tail', SOC_init = s.SOC_init_tail;
        otherwise
            error('phase_identify:r0Offset', ...
                  ['R0 stage ''%s'' has soc_init_offset ''%s''; the R0 rows ' ...
                   'are ''head'' for pulses and ''tail'' for relaxations.'], ...
                  st.variant{1}, st.soc_init_offset{1});
    end

    Delta_v = [];
    Delta_I = [];
    SOC     = [];

    for ind_id = 1:size(seg, 1)
        i0 = seg(ind_id, 1);
        Delta_v = [Delta_v, abs(s.v(i0+1) - s.v(i0))]; %#ok<AGROW>
        Delta_I = [Delta_I, abs(s.I(i0+1) - s.I(i0))]; %#ok<AGROW>
        SOC     = [SOC, SOC_init(ind_id)];             %#ok<AGROW>
    end

    res.SOC = SOC;
    res.R0  = Delta_v ./ Delta_I;

    % The provenance holds the fields stage_cache watches (swarm_size, max_iterations,
    % cost_weight, seed_base, ocv_grid, profile), plus what identifies the stage.
    % The entry has no res.R, res.tau or res.rmse: R0 is not a branch resistance and nothing was
    % fitted, so there is no residual to report. swarm_size, max_iterations and cost_weight have
    % no effect on an R0 value; they are recorded because stage_cache watches them, so an R0
    % entry from a reduced-budget run is not reused by a production run.
    %
    % The schema_version written below names the layout of a stage cache entry that assemble_params reads: R and
    % tau per branch, simulated with the exact zero-order hold. identify_ecm_stage and this
    % function write it into every entry, and assemble_params refuses an entry with provenance
    % whose schema_version is absent or another value. An R0 entry holds no branch parameters and
    % carries the field all the same, so every entry passes the same check.
    res.provenance = struct( ...
        'variant',         st.variant{1}, ...
        'schema_version',  2, ...
        'order',           0, ...
        'window',          st.window{1}, ...
        'soc_init_offset', st.soc_init_offset{1}, ...
        'rule',            'abs(dv)/abs(dI) across the first sample of each segment', ...
        'n_steps',         size(seg, 1), ...
        'swarm_size',      cfg.swarm_size, ...
        'max_iterations',  cfg.max_iterations, ...
        'cost_weight',     cfg.cost_weight, ...
        'seed_base',       cfg.seed_base, ...
        'ocv_grid',        cfg.ocv_grid, ...
        'profile',         cfg.profile, ...
        'config_overrides', {cfg.overrides}, ...
        'matlab_version',  version, ...
        'timestamp',       datetime('now', 'TimeZone', 'UTC'));
end


function local_report(variant, hit, n)
%LOCAL_REPORT One progress line.
    if hit
        status = 'cached';
    else
        status = 'computed';
    end
    fprintf('  %-18s %-8s  %d steps\n', variant, status, n);
end
