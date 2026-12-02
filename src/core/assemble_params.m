function assemble_params(channel, cfg)
%ASSEMBLE_PARAMS Build the parameters file from per-stage cache entries.
%   ASSEMBLE_PARAMS(CH, CFG)
%
%   CH   numeric scalar, the channel assembled
%   CFG  struct with fields
%          cache_dir    path, the folder of the stage cache
%          ocv_grid     'full'
%
%   R0 cache entry shape, the res of an R0 stage:
%
%       res.SOC         1 x n double  SOC at the first sample of each segment
%                                      in this window
%       res.R0          1 x n double  instantaneous ohmic jump at that same
%                                      sample
%       res.provenance  struct        schema_version and the fields swarm_size,
%                                      max_iterations, seed_base, ocv_grid,
%                                      profile, cost_weight

    local_check_channel(channel);

    S = struct();
    T = stage_table();

    for k = 1:height(T)
        st = T(k, :);
        if ~st.consumed, continue, end
        key = struct('channel', channel, 'ocv_grid', cfg.ocv_grid, ...
                     'variant', st.variant{1});
        f = local_cache_file(key, cfg);
        if ~isfile(f)
            error('assemble_params:missing', ...
                  'No cache entry for %s. Run the identify phase first.', key.variant);
        end
        L = load(f, 'res');

        % An entry carries the current schema_version, the layout this code
        % reads: R and tau per branch, simulated with the exact zero-order hold.
        % An entry whose provenance holds another value is refused, and so is
        % one whose provenance has no schema_version field, which the code reads
        % as the earliest version: the rows of such an entry are positive
        % per-branch vectors like those of the current one, and nothing in the
        % numbers says what they hold.
        %
        % An entry with NO provenance at all has no version to read.
        if isfield(L.res, 'provenance')
            if isfield(L.res.provenance, 'schema_version')
                schema = L.res.provenance.schema_version;
            else
                schema = 1;
            end
            if schema ~= 2
                error('assemble_params:schemaVersion', ...
                      ['Cache entry ''%s'' is read as schema_version %d (1 when ' ...
                       'its provenance has no schema_version field); this ' ...
                       'code reads only schema_version 2, whose rows hold R and ' ...
                       'tau per branch, and refuses any other value.'], ...
                      key.variant, schema);
            end
        end

        S = local_scatter(S, st, L.res);
    end

    % The file holds exactly the names of LOCAL_NAMES and no others. The
    % consumed rows of STAGE_TABLE and LOCAL_NAMES are independent
    % statements of the same set; this is where they are required to agree.
    local_check_name_set(S);

    out = result_file(cfg, channel, 'parameters');
    save(out, '-struct', 'S', '-v7.3');
end

function names = local_names()
    names = {};
    for d = {'ch','dis'}
        D = d{1};
        for w = {'pulses','relax'}
            W = w{1};
            names = [names; {sprintf('SOC_R0_%s_%s', D, W); sprintf('R0_%s_%s', D, W)}]; %#ok<AGROW>
        end
        for w = {'pulse','relax'}
            W = w{1};
            names = [names; {sprintf('SOC_RC_single_%s_%s', D, W); ...
                             sprintf('R1_single_%s_%s', D, W); ...
                             sprintf('tau1_single_%s_%s', D, W)}]; %#ok<AGROW>
        end
        names = [names; {sprintf('SOC_RC_double_%s_joint', D); ...
                         sprintf('R1_double_%s_joint', D); ...
                         sprintf('tau1_double_%s_joint', D); ...
                         sprintf('R2_double_%s_joint', D); ...
                         sprintf('tau2_double_%s_joint', D)}]; %#ok<AGROW>
    end
    names = unique(names, 'stable');
end

function nm = local_stage_vars(st)
%LOCAL_STAGE_VARS The parameter-file variables one STAGE_TABLE row owns, by role.
%   NM.SOC  char         the stage's SOC variable
%   NM.R    1 x n cellstr  R1..Rorder, or the single R0 variable at order 0
%   NM.tau  1 x n cellstr  tau1..tauorder; empty at order 0

    variant = st.variant{1};
    if st.order == 0
        % R0 stages. 'R0_ch_pulses' -> SOC_R0_ch_pulses, R0_ch_pulses. The
        % file distinguishes the families, SOC_R0_* and SOC_RC_*.
        nm.SOC = ['SOC_' variant];
        nm.R   = {variant};
        nm.tau = {};
    else
        % PSO stages. 'double_ch_joint' -> SOC_RC_double_ch_joint,
        % R1_double_ch_joint, tau1_double_ch_joint, R2_..., tau2_...
        % The SOC_RC_ prefix names the family: a branch stage.
        nm.SOC = ['SOC_RC_' variant];
        nm.R   = arrayfun(@(j) sprintf('R%d_%s', j, variant), 1:st.order, ...
                          'UniformOutput', false);
        nm.tau = arrayfun(@(j) sprintf('tau%d_%s', j, variant), 1:st.order, ...
                          'UniformOutput', false);
    end
end

function S = local_scatter(S, st, res)
%LOCAL_SCATTER Write one stage result into the variables of the parameters file.

    nm = local_stage_vars(st);
    S.(nm.SOC) = res.SOC;
    if st.order == 0
        S.(nm.R{1}) = res.R0;
    else
        for j = 1:numel(nm.R)
            S.(nm.R{j})   = res.R(j, :);
            S.(nm.tau{j}) = res.tau(j, :);
        end
    end
end

function f = local_cache_file(key, cfg)
%LOCAL_CACHE_FILE STAGE_CACHE's filename rule.

    f = fullfile(cfg.cache_dir, ...
                 sprintf('%d_%s_%s.mat', key.channel, key.ocv_grid, key.variant));
end

function local_check_channel(channel)
    if ~(isnumeric(channel) && isscalar(channel))
        error('assemble_params:channel', ...
              ['CHANNEL must be a numeric scalar; it names the parameters file ' ...
               'and the cache entries. Got %s %s.'], ...
              mat2str(size(channel)), class(channel));
    end
end

function local_check_name_set(S)
    have = fieldnames(S);
    want = local_names();
    extra   = setdiff(have, want);
    missing = setdiff(want, have);
    if ~isempty(extra) || ~isempty(missing)
        error('assemble_params:nameSet', ...
              ['Assembly produced %d variables, not the 30 of the parameters ' ...
               'file. Unexpected: %s. Missing: %s. A script that loads the ' ...
               'whole file takes every variable in it, so an extra name could ' ...
               'shadow one of the script''s own; make the consumed rows of ' ...
               'stage_table and local_names agree.'], ...
              numel(have), local_or_none(extra), local_or_none(missing));
    end
end

function s = local_or_none(c)
    if isempty(c), s = '(none)'; else, s = strjoin(c', ', '); end
end
