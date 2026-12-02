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
% The figure shows Cell 1 of the study, which is Arbin Channel 2.
% SOC_R0_dis_pulses [fraction] and R0_dis_pulses [ohm] are
% the SOC and the ohmic resistance at the rising edge of each discharge pulse;
% SOC_RC_double_dis_joint [fraction] is the SOC at the start of each discharge GITT step; R1_, R2_
% [ohm] and tau1_, tau2_ [s] double_dis_joint are the polarization resistances and time constants
% of the second-order model fitted to each step.
try
    cell1Channel = 2;
    in = struct();
    in.parameters = result_file(cfg, cell1Channel, 'parameters');
    inputFiles = struct2cell(in);
    missing = inputFiles(~cellfun(@isfile, inputFiles));
    if ~isempty(missing)
        error('fig_r0_rc_combined_cell1:inputsMissing', ...
            ['The input file %s of Channel %d does not exist. Create it with the assemble Phase ' ...
             'for this Channel, or restore the results folder.'], missing{1}, cell1Channel);
    end
    P = load(in.parameters);
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% Maps over SOC, one under the other, each with a strip beside it that holds the histogram
% and the kernel density of its values: (a) the ohmic resistance at the rising edge of the pulses,
% (b) the polarization resistances and (c) the time constants.
% Every graphics object of the cell is made in fig: the figure is made current before each map
% axes is made, so that the calls that name no axes act on that map, and every other axes names
% fig as its parent.
% The cell changes root defaults: new figures are invisible, and new axes start at the font
% size set below. The figure is drawn invisible whatever cfg.show_figures says, so that the window
% of a display smaller than the figure cannot clamp it before the PDF is written. The export cell
% puts both defaults back, and so does the catch block of this cell when a statement of it fails.
% A second run of this cell in the same workspace keeps the record of the first run. The graphics
% defaults are pinned again here when the export cell of an earlier run has released them.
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

    % high-contrast, colour-blind-safe palette (Okabe-Ito); the rising edge keeps the colour it
    % has in the figures of the appendix, one colour per branch for the polarization panels
    colR0  = [0.9290 0.6940 0.1250];
    vermil = [0.835 0.369 0.000];
    purple = [0.800 0.475 0.655];
    colBD  = {purple, vermil};
    nBins   = 14;
    alphaHi = 0.25;

    % SOC reported in percent. The last step of the GITT sequence is dropped from the polarization
    % panels: it is the constant-current return to the cutoff after the first
    % long rest, far longer than a pulse. The ohmic resistance keeps the rising edge of that step,
    % which is a current transition like any other.
    keep_dis = 1:(numel(P.SOC_RC_double_dis_joint) - 1);
    soc_dis  = 100*P.SOC_RC_double_dis_joint(keep_dis);

    % One entry per panel, top to bottom. The ohmic resistance is linear and in milliohm.
    X     = {100*P.SOC_R0_dis_pulses, soc_dis, soc_dis};
    Y     = { {1e3*P.R0_dis_pulses}, ...
              {P.R1_double_dis_joint(keep_dis),   P.R2_double_dis_joint(keep_dis)}, ...
              {P.tau1_double_dis_joint(keep_dis), P.tau2_double_dis_joint(keep_dis)} };
    cols  = {{colR0}, colBD, colBD};
    stys  = {{'<-'}, {'o', '^'}, {'o', '^'}};
    msz   = [6 5 5];
    isLog = [false true true];
    % Limits chosen so that no identified value is clipped or drawn on the frame. The resistance
    % axis runs past the upper bound of R_log, so a fit that reaches that bound plots as a point
    % inside the axes. The time-constant axis reaches down to the lower bound of tau_window, so
    % that no short time constant is clipped.
    qYlim = {[30 65], [1e-2 2e1], [1e0 1e4]};
    qYlab = {'R_0 [m\Omega]', 'R_i [\Omega]', '\tau_i [s]'};
    qName = {'(a) Ohmic resistance R_0, rising edge', '(b) Polarization resistances R_1, R_2', ...
             '(c) Time constants \tau_1, \tau_2'};
    qLab  = {{}, {'R_1', 'R_2'}, {'\tau_1', '\tau_2'}};
    nQ    = numel(qName);

    % The vertical budget in pixels, from the bottom: the room for the label and the tick labels
    % of the lowest map, the maps, the gaps between them (each holds the title of the map
    % below), and the room above the top map.
    W = 700;  yB = 62;  hRow = 220;  gap = 56;  top = 46;
    H = yB + nQ*hRow + (nQ - 1)*gap + top;
    xL = 91;  xR = 21;  wMap = 434;  wGap = 14;  wHis = W - xL - xR - wMap - wGap;
    nx = @(v) v / W;  ny = @(v) v / H;
    rowY = yB + (nQ - 1:-1:0)*(hRow + gap);          % top map first
    axMap = gobjects(1, nQ);

    % Units are set to pixels at the call, so that the size set below is read in pixels whatever
    % the default units of figures are.
    fig = figure('Color','w');
    set(gcf, 'Units','pixels', 'Position', [100 100 W H]);

    for j = 1:nQ
        yl = qYlim{j};

        set(groot, 'CurrentFigure', fig);
        axM = axes(fig, 'Position', [nx(xL) ny(rowY(j)) nx(wMap) ny(hRow)]);
        axMap(j) = axM;
        hold(axM, 'on'); grid(axM, 'on'); box(axM, 'on');
        for k = 1:numel(Y{j})
            plot(axM, X{j}, Y{j}{k}, stys{j}{k}, 'Color', cols{j}{k}, 'MarkerSize', msz(j), 'LineWidth', 1.5);
        end
        if isLog(j), set(axM, 'YScale', 'log'); end
        xlim(axM, [0 100]); ylim(axM, yl);
        ylabel(axM, qYlab{j}, 'Interpreter', 'tex');
        if j == nQ, xlabel(axM, 'SOC [%]', 'Interpreter', 'tex'); else, set(axM, 'XTickLabel', []); end
        title(axM, qName{j}, 'FontWeight', 'normal', 'Interpreter', 'tex');
        if ~isempty(qLab{j}), branch_labels(axM, Y{j}, yl, qLab{j}, 2); end

        % The strip beside the map holds the histogram and the kernel density of the values the
        % map plots, in log10 of the value on a logarithmic axis, so that its linear axis matches
        % the map.
        if isLog(j), tf = @log10; else, tf = @(v) v; end
        axH = axes(fig, 'Position', [nx(xL + wMap + wGap) ny(rowY(j)) nx(wHis) ny(hRow)]);
        hold(axH, 'on'); grid(axH, 'on'); box(axH, 'on');
        edges = linspace(tf(yl(1)), tf(yl(2)), nBins + 1);
        gv    = linspace(tf(yl(1)), tf(yl(2)), 300).';
        for k = 1:numel(Y{j})
            v = Y{j}{k}(:);
            v = v(v >= yl(1) & v <= yl(2) & v > 0);
            if isempty(v), continue; end
            lv = tf(v);
            histogram(axH, lv, 'BinEdges', edges, 'Normalization', 'pdf', ...
                      'Orientation', 'horizontal', 'FaceColor', cols{j}{k}, ...
                      'FaceAlpha', alphaHi, 'EdgeColor', 'none');
            if numel(lv) > 2
                plot(axH, ksdensity(lv, gv), gv, '-', 'Color', cols{j}{k}, 'LineWidth', 1.6);
            end
        end
        ylim(axH, tf(yl));
        set(axH, 'YTickLabel', [], 'XTick', [], 'FontSize', 14);
        if j == nQ, xlabel(axH, 'Density', 'Interpreter', 'tex'); end
    end
    linkaxes(axMap, 'x');                            % one SOC axis for the maps
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% export
% The root defaults that the draw cell changed are put back, and then those of the session; they
% are put back as well when the export fails.
try
    if ~isfolder(cfg.figures_dir)
        mkdir(cfg.figures_dir);
    end
    exportgraphics(fig, fullfile(cfg.figures_dir, 'r0_rc_combined_cell1.pdf'), 'ContentType', 'vector');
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
