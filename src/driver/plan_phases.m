function P = plan_phases(cfg)
%PLAN_PHASES Which Phases a run executes, and where each reads and writes.
%
%   P = PLAN_PHASES(CFG)
%
%   CFG  struct with the fields channels, recompute, results_dir, figures_dir, package_root,
%        data_dir and figures
%   P    table with one row per Phase and, for captest, ocv and assemble, per channel in
%        cfg.channels, in the order the Phases run:
%          phase    string column, the Phase name
%          channel  double column, the channel; NaN for identify and for plots (one row each)
%          action   string column, 'reuse' or 'recompute'

phases = phase_names();
named = setdiff(cfg.recompute, {'plots'}, 'stable');
if ~isempty(named) || ~isempty(shipped_ancestor(cfg.results_dir))
    assert_writable_results(cfg);
end
check_figures_dir(cfg);
check_downstream(named);

assert_marked_results(cfg);
check_data(cfg);
state = results_dir_state(cfg.results_dir);
source = cfg;
if strcmp(state, 'new')
    source.results_dir = fullfile(cfg.package_root, 'results');
end

rows = struct('phase', {}, 'channel', {}, 'action', {});
for k = 1:numel(phases)
    phase = phases{k};
    if any(strcmp(phase, {'captest', 'ocv', 'assemble'}))
        channels = cfg.channels;
    else
        channels = NaN;
    end
    for ch = channels
        action = decide(phase, ch, named, source, state);
        rows(end + 1) = struct('phase', phase, 'channel', ch, 'action', action); %#ok<AGROW>
    end
end

P = table(string({rows.phase})', [rows.channel]', string({rows.action})', ...
    'VariableNames', {'phase', 'channel', 'action'});
end

function check_figures_dir(cfg)
% Stops when the location of figures_dir is the shipped results folder or lies inside it.
location = canonical_path(cfg.figures_dir);
if is_shipped_results(location)
    error('plan_phases:shippedFolderWrite', ...
        ['figures_dir is %s, the shipped results folder, and the plots Phase writes the ' ...
         'figure PDFs into figures_dir. Set figures_dir in config.m to a folder outside the ' ...
         'shipped results folder, such as figures.'], location);
end
outer = shipped_ancestor(location);
if ~isempty(outer)
    error('plan_phases:shippedFolderWrite', ...
        ['figures_dir is %s, which lies inside the shipped results folder %s, and the plots ' ...
         'Phase writes the figure PDFs into figures_dir. Set figures_dir in config.m to a ' ...
         'folder outside the shipped results folder, such as figures.'], location, outer);
end
end

function check_downstream(named)
% Check of the later Phases of a named Phase, other than plots.
downstream = struct('captest', {{}}, ...
                    'ocv', {{'identify', 'assemble'}}, ...
                    'identify', {{'assemble'}}, ...
                    'assemble', {{}});
needed = {};
for k = 1:numel(named)
    needed = union(needed, downstream.(named{k}));
end
toAdd = setdiff(needed, named);
if isempty(toAdd)
    return
end
order = phase_names();
toAdd = order(ismember(order, toAdd));
if isscalar(named), on = 'it'; else, on = 'them'; end
if isscalar(toAdd)
    phrase = sprintf('the Phase that depends on %s is', on);
    them = 'it';
else
    phrase = sprintf('the Phases that depend on %s are', on);
    them = 'them';
end
error('plan_phases:downstreamNotNamed', ...
    'recompute names %s while %s missing from it: %s. Add %s to recompute in config.m.', ...
    strjoin(named, ', '), phrase, strjoin(toAdd, ', '), them);
end

function action = decide(phase, channel, named, source, state)
% The action of one plan row.
if strcmp(phase, 'plots') || any(strcmp(phase, named))
    action = 'recompute';
    return
end
if strcmp(phase, 'identify')
    action = 'reuse';
    return
end
missing = missing_artifacts(phase_artifacts(source, phase, channel));
if isempty(missing)
    action = 'reuse';
elseif strcmp(state, 'shipped')
    error('plan_phases:artifactsMissing', ...
        ['The shipped results folder %s lacks stored results that %s of channel %d reads: %s. ' ...
         'Restore the package files, or set results_dir in config.m to another folder and name ' ...
         'the Phase in recompute.'], source.results_dir, phase, channel, strjoin(missing, '; '));
else
    action = 'recompute';
end
end

function missing = missing_artifacts(A)
% Descriptions of the missing artifacts.
missing = {};
for k = 1:numel(A)
    if ~isfile(A(k).path)
        missing{end + 1} = sprintf('%s is absent', A(k).path); %#ok<AGROW>
        continue
    end
    gap = setdiff(A(k).vars, who('-file', A(k).path));
    if ~isempty(gap)
        missing{end + 1} = sprintf('%s lacks %s', A(k).path, strjoin(gap, ', ')); %#ok<AGROW>
    end
end
end

function check_data(cfg)
% Check of data_dir for the processed files that a run reads: every test of each channel in
% cfg.channels and the discharge C50 and discharge GITT tests of Channel 2.
vars = {'time', 'I', 'v', 'SOC', 'Q'};
A = struct('path', {}, 'vars', {});
for ch = union(cfg.channels, 2)
    names = test_names();
    if ~ismember(ch, cfg.channels)
        names = {'discharge_C50', 'discharge_GITT'};
    end
    for name = names
        A(end + 1) = struct('path', test_file(cfg, ch, name{1}), 'vars', {vars}); %#ok<AGROW>
    end
end
missing = missing_artifacts(A);
if ~isempty(missing)
    error('plan_phases:dataMissing', ...
        ['%d of the %d processed files that this run reads are absent or incomplete in %s, ' ...
         'the folder that data_dir names. The first: %s. Put the processed test files into ' ...
         'that folder, or set data_dir in config.m to the folder that holds them.'], ...
        numel(missing), numel(A), cfg.data_dir, missing{1});
end
end
