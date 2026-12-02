%% settings
if ~exist('cfg', 'var') || isempty(cfg)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(root);
    addpath(genpath(fullfile(root, 'src')));
    cfg = load_config(root);
end

% Graphics defaults: every root default of the session is removed and the pins of plot_defaults
% are applied while this script runs. The export cell, and the catch block of a cell that fails,
% put the root defaults of the session back. A second run of this cell keeps the first token.
if ~exist('plot_state', 'var') || ~isvalid(plot_state)
    plot_state = plot_defaults();
end

%% load
% The figure compares the directions of Cell 1, which is Arbin Channel 2, and lays the
% sampling grid of Cell 1 on the GITT OCV of Cell 2, which is Arbin Channel 1.
% Inputs: the GITT OCV files of both cells and the parameters file of
% Cell 1, which appendix_differences_figure reads; the draw cell recomputes the transplanted
% grid of panel (e) from the GITT OCV files. SOC_samples_dis [fraction] and OCV_samples_dis
% [V] are the discharge GITT OCV samples of a cell.
try
    cell1Channel = 2;
    cell2Channel = 1;
    in = struct();
    in.OCV1 = result_file(cfg, cell1Channel, 'OCV');
    in.OCV2 = result_file(cfg, cell2Channel, 'OCV');
    in.parameters = result_file(cfg, cell1Channel, 'parameters');
    inputFiles = struct2cell(in);
    missing = inputFiles(~cellfun(@isfile, inputFiles));
    if ~isempty(missing)
        error('fig_appendix_differences_r0:inputsMissing', ...
            ['The input file %s does not exist. Create it with the ocv and assemble Phases ' ...
             'for its Channel, or restore the results folder.'], missing{1});
    end
    O1 = load(in.OCV1);  O2 = load(in.OCV2);
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% Stacked panels in one column, drawn by appendix_differences_figure:
%   (a) the OCV hysteresis of Cell 1, at its charge samples
%   (b) its ohmic resistance at both edges of the current steps, in both directions
%   (c) its polarization resistances and (d) its time constants, in both directions
%   (e) the top of the discharge GITT OCV of Cell 2, sampled at its finer interval, with the SOC
%       positions of Cell 1's grid laid on it (a transplanted grid) and a bar at the largest miss
%       of that grid
% The bar of (e) spans the largest miss that transplanted_grid returns and its label prints that
% miss; both are equalities of numbers and strings, so a difference is an error. The legend of (e)
% covers no sample of its curves; the extent of a legend follows the fonts of the machine, so a
% legend that does raises a warning and the script goes on and writes the figure.
% appendix_differences_figure makes its own figure, invisible and at the size it sets in pixels,
% and every call after its first drawnow names an object of that figure; this cell names fig or
% the tagged objects of fig in every call.
% The cell changes root defaults: new figures are invisible, and new axes start at the font
% size set below, which the panels of appendix_differences_figure take. The export cell puts both
% defaults back, and so does the catch block of this cell when a statement of it fails. A second
% run of this cell in the same workspace keeps the record of the first run. The graphics defaults
% are pinned again here when the export cell of an earlier run has released them.
if ~exist('plot_state', 'var') || ~isvalid(plot_state)
    plot_state = plot_defaults();
end
if ~exist('restoreDefaults', 'var') || ~isvalid(restoreDefaults)
    defaultsBefore = {get(groot, 'DefaultFigureVisible'), get(groot, 'DefaultAxesFontSize')};
    restoreDefaults = onCleanup(@() set(groot, 'DefaultFigureVisible', defaultsBefore{1}, ...
        'DefaultAxesFontSize', defaultsBefore{2}));
end
try
    set(groot, 'DefaultFigureVisible', 'off');
    set(0, 'DefaultAxesFontSize', 16);

    fig = appendix_differences_figure(cfg);
    drawnow;

    R2 = coarse_grid_runs(O2.SOC_samples_dis, O2.OCV_samples_dis);
    T  = transplanted_grid(O1.SOC_samples_dis, O2.SOC_samples_dis, O2.OCV_samples_dis, R2(1).idx);
    hBar = findobj(fig, 'Tag', 'miss_bar');  hLab = findobj(fig, 'Tag', 'miss_label');
    assert(isscalar(hBar) && isequal(hBar.XData, 100*T.err_soc*[1 1]) && ...
           isequal(hBar.YData, [T.run_ocv(T.i_max), T.run_ocv(T.i_max) + T.err(T.i_max)]), ...
           'fig_appendix_differences_r0:missBar', 'the bar of panel (e) is not the largest miss of the transplanted grid');
    assert(isscalar(hLab) && strcmp(hLab.String, sprintf('%.1f mV', T.err_mV)), ...
           'fig_appendix_differences_r0:missLabel', 'the label of the bar of panel (e) does not print the miss the bar spans');
    nUnder = samples_under_box(findobj(fig, 'Tag', 'panel_e'), findobj(fig, 'Tag', 'legend_e'));
    if nUnder > 0
        warning('fig_appendix_differences_r0:legendOverCurve', 'the legend of panel (e) covers %d samples', nUnder);
    end
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% export
% The root defaults that the draw cell changed are put back, and then those of the
% session; they are put back as well when the export fails.
try
    if ~isfolder(cfg.figures_dir)
        mkdir(cfg.figures_dir);
    end
    exportgraphics(fig, fullfile(cfg.figures_dir, 'appendix_differences_r0.pdf'), 'ContentType', 'vector');
    if cfg.show_figures
        fig.Visible = 'on';
    end
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end
if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
if exist('plot_state', 'var'), delete(plot_state); end
