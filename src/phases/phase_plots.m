%% settings
if ~exist('cfg', 'var') || isempty(cfg)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(root);
    addpath(genpath(fullfile(root, 'src')));
    cfg = load_config(root);
end

%% figures
% Phase plots draws the figures that cfg.figures switches on, from the results in
% cfg.results_dir, and writes each one as <name>.pdf into cfg.figures_dir. It writes nothing into
% the results folder.
% Each figure script runs through run_script, in a workspace of its own that holds cfg and
% nothing else, and leaves its figure in the variable fig.
% The graphics defaults are pinned by plot_defaults while the figures are drawn, and the root
% defaults of the session are put back when the last figure is written or a figure script fails.
% A second run of this cell keeps the first token while it is valid and makes a new one
% otherwise.
if ~exist('plot_state', 'var') || ~isvalid(plot_state)
    plot_state = plot_defaults();
end
figuresBefore = findall(groot, 'Type', 'figure');
try
    if ~isfolder(cfg.figures_dir)
        mkdir(cfg.figures_dir);
    end
    names = figure_names();
    shown = names(cellfun(@(n) logical(cfg.figures.(n)), names));
    fprintf('plots phase: %d of %d figures from %s into %s\n', numel(shown), numel(names), ...
        cfg.results_dir, cfg.figures_dir);
    for k = 1:numel(names)
        name = names{k};
        if ~cfg.figures.(name)
            fprintf('  %-24s skipped: cfg.figures.%s is false\n', name, name);
            continue
        end
        figuresBefore = findall(groot, 'Type', 'figure');
        tFigure = tic;
        fig = run_script(fullfile(cfg.package_root, 'src', 'figures', ['fig_' name '.m']), ...
            cfg, [], 'fig');
        fprintf('  %-24s %6.1f s  %s\n', name, toc(tFigure), fullfile(cfg.figures_dir, [name '.pdf']));
        if ~cfg.show_figures
            close(fig);
        end
    end
catch err
    if exist('plot_state', 'var'), delete(plot_state); end
    opened = setdiff(findall(groot, 'Type', 'figure'), figuresBefore);
    for k = 1:numel(opened)
        try
            close(opened(k));
        catch
            % a figure whose CloseRequestFcn fails stays open; the error of the script is raised
        end
    end
    rethrow(err);
end
if exist('plot_state', 'var'), delete(plot_state); end

%% settings of the identification
% The figures draw the parameters files of the results folder. The assemble Phase builds the
% parameters file of a Channel from the stage cache entries of the rows of the stage table that
% are marked as consumed, and each entry records the settings of the identification that wrote
% it. For each Channel, one line gives the values of swarm_size, max_iterations, seed_base and
% cost_weight found in those entries, and marks a value that differs from production_settings():
% the figures then show a fit made with that setting.
production = production_settings();
settingNames = fieldnames(production)';
stages = stage_table();
variants = stages.variant(stages.consumed)';
fprintf('Settings recorded in the stage cache entries of the parameters files (%s):\n', cfg.cache_dir);
for ch = [1 2]
    recorded = cell(0, 1);
    absentEntries = {};
    for k = 1:numel(variants)
        entry = fullfile(cfg.cache_dir, sprintf('%d_%s_%s.mat', ch, cfg.ocv_grid, variants{k}));
        if ~isfile(entry)
            absentEntries{end + 1} = variants{k}; %#ok<SAGROW>
            continue
        end
        E = load(entry, 'res');
        recorded{end + 1, 1} = E.res.provenance; %#ok<SAGROW>
    end
    if isempty(recorded)
        fprintf('  Channel %d: no stage cache entry of the %d consumed stages exists\n', ch, numel(variants));
        continue
    end
    parts = cell(1, numel(settingNames));
    for q = 1:numel(settingNames)
        setting = settingNames{q};
        values = {};
        for k = 1:numel(recorded)
            if isfield(recorded{k}, setting)
                values{end + 1} = char(string(recorded{k}.(setting))); %#ok<SAGROW>
            else
                values{end + 1} = '(not recorded)'; %#ok<SAGROW>
            end
        end
        values = unique(values, 'stable');
        parts{q} = sprintf('%s %s', setting, strjoin(values, ' and '));
        wanted = char(string(production.(setting)));
        if any(~strcmp(values, wanted))
            parts{q} = sprintf('%s (differs from the production value %s)', parts{q}, wanted);
        end
    end
    report = sprintf('  Channel %d: %s', ch, strjoin(parts, ', '));
    if ~isempty(absentEntries)
        report = sprintf('%s; no entry for %s', report, strjoin(absentEntries, ', '));
    end
    fprintf('%s\n', report);
end
