%MAIN Runs the Phases of the pipeline and writes the figure PDFs.
%   Press Run in the MATLAB editor, or run the sections one after another with Run Section: a
%   section reads the variables that the sections above it made.
%
%   The settings of the run are those of config.m.
%
%   When a check or a Phase stops the run, main prints where it stopped and the identifier of the
%   error, releases the run lock, and raises the error again.

%% package folder
try
    root = fileparts(mfilename('fullpath'));
    addpath(genpath(fullfile(root, 'src')));
catch err
    stop_run('before the first Phase', err);
end

%% configuration and plan
% The plan names, for each Phase and Channel, whether the run reuses the stored results or
% recomputes them. The run lock keeps a second run from writing into the same results folder; it is
% held in the variable lock until the summary clears it. An interrupted run leaves its lock in the
% workspace, so the first line clears it before the lock is taken again.
clear lock
try
    cfg = load_config(root);
    plan = plan_phases(cfg);
    check_toolboxes(cfg, plan);
    lock = run_lock(lock_dir_for(cfg), 'main'); %#ok<NASGU>
    print_plan(cfg, plan);
    if prepare_results_dir(cfg)
        fprintf('Copied the shipped results into %s.\n', cfg.results_dir);
    end
catch err
    clear lock
    stop_run('before the first Phase', err);
end

%% run the Phases
% Each row of the plan whose action is recompute runs its Phase script, in a workspace of its own
% that holds cfg and the Channel.
names = phase_names();
phaseSeconds = zeros(1, numel(names));
ran = false(1, numel(names));
plotsStart = [];
where = 'the run of the Phases';
try
    for k = 1:height(plan)
        if plan.action(k) ~= "recompute"
            continue
        end
        phaseName = char(plan.phase(k));
        channel = plan.channel(k);
        if isnan(channel)
            channel = [];
            where = sprintf('the %s Phase', phaseName);
        else
            where = sprintf('the %s Phase of Channel %d', phaseName, channel);
        end
        fprintf('\nRunning %s\n', where);
        if strcmp(phaseName, 'plots')
            plotsStart = datetime('now');
        end
        t = tic;
        run_script(fullfile(cfg.package_root, 'src', 'phases', ['phase_' phaseName '.m']), cfg, channel);
        elapsed = toc(t);
        phaseIdx = strcmp(names, phaseName);
        phaseSeconds(phaseIdx) = phaseSeconds(phaseIdx) + elapsed;
        ran(phaseIdx) = true;
        fprintf('Finished %s in %.1f s\n', where, elapsed);
    end
catch err
    clear lock
    stop_run(where, err);
end

%% summary
try
    print_summary(cfg, names, phaseSeconds, ran, plotsStart);
catch err
    clear lock
    stop_run('after the last Phase', err);
end
clear lock

%% local functions

function stop_run(where, err)
% Prints where main stopped and the identifier of the error, then raises the error again.
id = err.identifier;
if isempty(id)
    id = 'an error without identifier';
end
if startsWith(where, 'the ')
    where = ['in ' where];
end
fprintf('main stopped %s: %s\n', where, id);
rethrow(err);
end

function print_plan(cfg, plan)
% Prints the folders of the run and one line per row of the plan: Phase, Channel, action.
state = results_dir_state(cfg.results_dir);
switch state
    case 'shipped'
        note = 'the shipped results, which the run reads and does not write';
    case 'new'
        note = 'a new folder, filled with a copy of the shipped results before the first Phase';
    otherwise
        note = 'a working folder';
end
fprintf('Plan of the run\n');
fprintf('  results_dir: %s (%s)\n', cfg.results_dir, note);
fprintf('  figures_dir: %s\n', cfg.figures_dir);
fprintf('  Phase      Channel  action\n');
for k = 1:height(plan)
    phase = char(plan.phase(k));
    if ~isnan(plan.channel(k))
        ch = sprintf('%d', plan.channel(k));
    elseif strcmp(phase, 'identify')
        ch = strjoin(arrayfun(@num2str, cfg.channels, 'UniformOutput', false), ' ');
    else
        ch = '-';
    end
    fprintf('  %-10s %-8s %s\n', phase, ch, char(plan.action(k)));
end
end

function print_summary(cfg, names, phaseSeconds, ran, plotsStart)
% Prints the seconds of each Phase and the PDFs that the plots Phase wrote.
fprintf('\nSeconds per Phase\n');
for k = 1:numel(names)
    if ran(k)
        fprintf('  %-10s %.1f s\n', names{k}, phaseSeconds(k));
    else
        fprintf('  %-10s reused\n', names{k});
    end
end
written = {};
if ~isempty(plotsStart)
    for n = figure_names()
        f = fullfile(cfg.figures_dir, [n{1} '.pdf']);
        if cfg.figures.(n{1}) && isfile(f)
            info = dir(f);
            if info.datenum >= datenum(plotsStart) - 1/86400
                written{end + 1} = f; %#ok<AGROW>
            end
        end
    end
end
switchedOn = cellfun(@(n) logical(cfg.figures.(n)), figure_names());
if isempty(written) && ~any(switchedOn)
    fprintf('No PDF written: every figure of cfg.figures is false.\n');
elseif isempty(written)
    fprintf('No PDF written.\n');
else
    fprintf('PDFs written (%d)\n', numel(written));
    fprintf('  %s\n', written{:});
end
end
