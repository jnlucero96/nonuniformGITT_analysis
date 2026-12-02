function check_toolboxes(cfg, plan)
%CHECK_TOOLBOXES Check of the products that the Phases of a run need.
%
%   CHECK_TOOLBOXES(CFG, PLAN)
%
%   CFG   struct with the fields use_parallel (true or false) and figures (true or false per
%         figure; r0_rc_combined_cell1 is read)
%   PLAN  table with the string columns phase and action ('reuse' or 'recompute')

% {Phase, license feature name, ver short name, product name}
needs = {
    'identify', 'Optimization_Toolbox',      'optim',       'Optimization Toolbox'
    'identify', 'GADS_Toolbox',              'globaloptim', 'Global Optimization Toolbox'
    'identify', 'Distrib_Computing_Toolbox', 'parallel',    'Parallel Computing Toolbox'
    'plots',    'Statistics_Toolbox',        'stats',       'Statistics and Machine Learning Toolbox'};

running = union(cellstr(plan.phase(plan.action == "recompute")), {'plots'});
missing = {};
asked = {};
licensed = false(0, 1);
installed = false(0, 1);
for k = 1:size(needs, 1)
    phase = needs{k, 1};
    feature = needs{k, 2};
    if ~ismember(phase, running)
        continue
    end
    if strcmp(feature, 'Distrib_Computing_Toolbox') && ~cfg.use_parallel
        continue
    end
    if strcmp(feature, 'Statistics_Toolbox') && ~cfg.figures.r0_rc_combined_cell1
        continue
    end
    j = find(strcmp(asked, feature), 1);
    if isempty(j)
        asked{end + 1} = feature; %#ok<AGROW>
        licensed(end + 1, 1) = logical(license('test', feature)); %#ok<AGROW>
        installed(end + 1, 1) = ~isempty(ver(needs{k, 3})); %#ok<AGROW>
        j = numel(asked);
    end
    if licensed(j) && installed(j)
        continue
    end
    if licensed(j)
        reason = 'licensed but not installed';
    elseif installed(j)
        reason = 'not licensed';
    else
        reason = 'not licensed and not installed';
    end
    missing{end + 1} = sprintf('%s (needed by %s; %s)', needs{k, 4}, phase, reason); %#ok<AGROW>
end
if ~isempty(missing)
    error('check_toolboxes:missing', ...
        ['This MATLAB lacks products that the Phases of this run need: %s. ' ...
         'Install and license the missing products; set use_parallel to false in config.m to run ' ...
         'without the Parallel Computing Toolbox, switch off the figure r0_rc_combined_cell1 ' ...
         'to run without the Statistics and Machine Learning Toolbox, and ' ...
         'take a Phase out of recompute to skip the products only that Phase needs (plots always runs).'], ...
        strjoin(missing, ', '));
end
end
