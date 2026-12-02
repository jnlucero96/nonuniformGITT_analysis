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
% Inputs: the processed file of the C/50 discharge test and the GITT OCV of Cell 1. T.v is the
% terminal voltage [V]; T.time is the test time [s].
try
    cell1Channel = 2;
    in = struct();
    in.OCV = result_file(cfg, cell1Channel, 'OCV');
    inputFiles = struct2cell(in);
    missing = inputFiles(~cellfun(@isfile, inputFiles));
    if ~isempty(missing)
        error('fig_method_overview_cell1_no_h:inputsMissing', ...
            ['The input file %s of Channel %d does not exist. Create it with the ocv Phase ' ...
             'for this Channel, or restore the results folder.'], missing{1}, cell1Channel);
    end
    T = load_test(cfg, cell1Channel, 'discharge_C50');
    O = load(in.OCV);
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% The figure is drawn at the printed width of one column, so every size below is a print size,
% and its boxes stand one under the other. Every axes, text, line and patch of the cell
% names fig or one of its axes as its parent. The cell changes one root default: new figures are
% invisible. The figure is drawn invisible whatever cfg.show_figures says, so that the window of a
% display smaller than the figure cannot clamp it. The export cell puts the default back, and so
% does the catch block of this cell when a statement of it fails. A second run of this cell in
% the same workspace keeps the record of the first run. The graphics defaults are pinned again here
% when the export cell of an earlier run has released them.
if ~exist('plot_state', 'var') || ~isvalid(plot_state)
    plot_state = plot_defaults();
end
if ~exist('restoreDefaults', 'var') || ~isvalid(restoreDefaults)
    defaultsBefore = get(groot, 'DefaultFigureVisible');
    restoreDefaults = onCleanup(@() set(groot, 'DefaultFigureVisible', defaultsBefore));
end
try
    set(groot, 'DefaultFigureVisible', 'off');

    lims        = {[0 4], [98 100]};  % SOC windows [%]
    stepAdopted = 0.005;              % adopted SOC step in both SOC windows [-]
    Q_nom       = cfg.nominal_capacity_Ah;   % Ah, nominal: the C-rate c and the steps are a priori
    nBins       = 12;                 % frequency samples drawn in (d)
    tolV        = 1e-3;               % thinning bound for voltages [V]

    fsTitle = 8.75;                   % print pt
    lwData = 0.9; lwAnno = 0.6; lwFrame = 0.75; msMark = 3.5;   % print pt
    lwMark = 1.5;                     % print pt, the edge of a marker

    % The sizes asked for LaTeX text. This release exports LaTeX text at a size that steps with
    % the size asked for and differs from one string to the next, so the tick labels of each ruler
    % and each label that is not shared are asked for separately, at the size that exports at the
    % printed size of the figure. Plain text (the titles) exports at the size asked for.
    fsLab    = 8.2;                   % labels of mixed text, and the notes of (e) to (g)
    fsLabN   = 7.0;                   % the label $n$ alone
    fsLabC   = 7.5;                   % the label $C[n]$
    fsLabHz  = 7.5;                   % the label $f$ (Hz)
    fsNoteE0 = 7.6;                   % the note $e[0] = 0$
    fsNoteFa = 9.0;                   % the note $f_\alpha$
    % The ticks of each axes, [x y]
    tk = struct('a', [7.75 8], 'b', [7.75 8], 'cL', [7 7], 'cR', [7.5 8], ...
                'd', [7 8], 'e', [7 7], 'g', [7.75 8]);

    blue   = [0.000 0.447 0.698];     % measured quantity
    orange = [0.902 0.624 0.000];     % the lower SOC window
    green  = [0.000 0.620 0.451];     % the upper SOC window
    dgrey  = [0.300 0.300 0.300];     % annotations
    mgrey  = [0.500 0.500 0.500];     % frames
    colW   = {orange, green};
    tint   = @(c) 1 - 0.25*(1 - c);   % the colour tinted on white, opaque

    t_c50 = T.time;
    v_c50 = T.v;
    i_c50 = 0.06*ones(size(t_c50));                  % the set current of the C/50 test; with Q_nom the amplitude sets c

    % alpha is the exact inverse of the criterion's forward map: f_alpha is
    % linear in the cumulative energy between frequency samples, so reading the
    % same cumulative curve at the f_alpha of the adopted step returns alpha.
    alphaW = zeros(1, 2); dS = zeros(1, 2); C = cell(1, 2);
    for w = 1:2
        [~, I0]   = soc_step_from_energy(t_c50, v_c50, i_c50, lims{w}, 0.5, Q_nom);
        fTarget   = I0.c/(3600*2*stepAdopted);
        alphaW(w) = interp1(I0.f, I0.Ecum/I0.Ecum(end), fTarget);
        [dS(w), C{w}] = soc_step_from_energy(t_c50, v_c50, i_c50, lims{w}, alphaW(w), Q_nom);
    end
    assert(all(abs(dS - stepAdopted) <= 1e-12*stepAdopted), 'fig_method_overview_cell1_no_h:step', ...
           'the retained fractions do not return the adopted SOC step: %s', mat2str(dS, 17));
    assert(abs(C{1}.f_alpha - C{2}.f_alpha) <= 1e-12*C{1}.f_alpha, 'fig_method_overview_cell1_no_h:falpha', ...
           'a fixed SOC step must give one f_alpha in both SOC windows');
    U = C{1};                                        % the grid, SOC and voltage are shared
    keepA = thin_keep(U.tu, U.vu, tolV);

    % One box for each panel, an arrow from each box to the next, and around the boxes of each
    % step of the sampling criterion a frame with the name of the step in a shaded strip at its
    % left. Panel (f) holds lines of text and no axes, so its box is lower than the others.
    W = 252; H = 577; mX = 1.5;
    mG = 2; wS = 13;                                 % frame margin and width of the strip
    x0 = mX + mG + wS; wF = W - mX - mG - x0;        % left edge and width of each box
    hF = 50;
    stepOf    = [1 1 2 2 3 4 4];                     % the step that each panel shows
    stepNames = {'Step (I)', 'Step (II)', 'Step (III)', 'Step (IV)'};
    nP   = numel(stepOf);                            % (a) to (g)
    gaps = 6*ones(1, nP - 1); gaps(diff(stepOf) ~= 0) = 12;  % within a step, between steps
    % The panels with axes share the height that is left by the margin above and below the
    % frames, the frame margins, panel (f) and the gaps.
    hRow = (H - 2 - 2*mG - hF - sum(gaps))/6;
    hBox = [hRow hRow hRow hRow hRow hF hRow];       % (a) to (g)
    yTop = H - 1 - mG - [0, cumsum(hBox(1:end-1) + gaps)];
    boxes = [x0*ones(nP, 1), (yTop - hBox).', wF*ones(nP, 1), hBox.'];
    titles = {'(a) pOCV', '(b) pOCV vs. SOC', '(c) Zero-mean windows', ...
              '(d) Bin energies', '(e) Energy fraction', '(f) SOC interval', ...
              '(g) Non-uniform GITT OCV'};
    % Room inside a box for the tick labels and the axis labels at the left, under the axes, and
    % above them for the title; the tick labels and axis labels of an axes lie inside its box.
    padL = 34.5; padB = 28.5; padT = 15; padR = 7.5;
    inner = @(p) [boxes(p,1) + padL, boxes(p,2) + padB, boxes(p,3) - padL - padR, boxes(p,4) - padB - padT];
    % WindowStyle normal at the call: a docked figure ignores Position. The menu bar lets the
    % 'Padding' option of the export cell take effect.
    fig = figure('Color', 'w', 'WindowStyle', 'normal', 'MenuBar', 'figure', 'Units', 'points', ...
                 'Position', [40 40 W H]);
    ov  = axes(fig, 'Units', 'points', 'Position', [0 0 W H], 'XLim', [0 W], ...
               'YLim', [0 H], 'Visible', 'off', 'NextPlot', 'add');
    for s = 1:numel(stepNames)                       % drawn first, under the boxes
        k = find(stepOf == s);
        yHi = boxes(k(1), 2) + boxes(k(1), 4) + mG; yLo = boxes(k(end), 2) - mG;
        patch(ov, mX + [0 mG+wS mG+wS 0], [yLo yLo yHi yHi], [0.91 0.91 0.91], 'EdgeColor', 'none');
        rectangle(ov, 'Position', [mX, yLo, W - 2*mX, yHi - yLo], 'EdgeColor', dgrey, ...
                  'LineWidth', lwFrame);
        text(ov, mX + (mG + wS)/2, (yLo + yHi)/2, stepNames{s}, 'Rotation', 90, ...
             'FontName', 'Helvetica', 'FontWeight', 'bold', 'FontSize', fsTitle, ...
             'Color', dgrey, 'Interpreter', 'none', 'HorizontalAlignment', 'center', ...
             'VerticalAlignment', 'middle');
    end
    for p = 1:nP
        rectangle(ov, 'Position', boxes(p, :), 'EdgeColor', mgrey, 'LineWidth', lwFrame);
        text(ov, boxes(p, 1) + 3, boxes(p, 2) + boxes(p, 4) - 2, titles{p}, ...
             'FontName', 'Helvetica', 'FontWeight', 'bold', 'FontSize', fsTitle, ...
             'Interpreter', 'none', 'VerticalAlignment', 'top');
    end
    for p = 1:nP - 1
        xA = boxes(p, 1) + boxes(p, 3)/2;
        draw_arrow(ov, [xA, xA], [boxes(p, 2), boxes(p+1, 2) + boxes(p+1, 4)], dgrey, lwAnno);
    end

    % (a) pseudo-OCV against time
    ax = panel_axes(fig, inner(1), tk.a);
    plot(ax, (U.tu(keepA) - U.tu(1))/3600, U.vu(keepA), '-', 'Color', blue, 'LineWidth', lwData);
    set(ax, 'XLim', [0 55], 'XTick', [0 25 50], 'YLim', [2 3.7], 'YTick', [2 2.8 3.6]);
    xlabel(ax, '$t$ (h)', 'Interpreter', 'latex', 'FontSize', fsLab);
    ylabel(ax, '$v$ (V)', 'Interpreter', 'latex', 'FontSize', fsLab);

    % (b) pseudo-OCV against SOC, the SOC windows shaded
    ax = panel_axes(fig, inner(2), tk.b);
    for w = 1:2
        patch(ax, lims{w}([1 2 2 1]), [2 2 3.7 3.7], tint(colW{w}), 'EdgeColor', 'none');
    end
    plot(ax, 100*U.soc(keepA), U.vu(keepA), '-', 'Color', blue, 'LineWidth', lwData);
    set(ax, 'XLim', [0 100], 'XTick', [0 50 100], 'YLim', [2 3.7], 'YTick', [2 2.8 3.6]);
    xlabel(ax, 'SOC (\%)', 'Interpreter', 'latex', 'FontSize', fsLab);
    ylabel(ax, '$v$ (V)', 'Interpreter', 'latex', 'FontSize', fsLab);
    % The SOC range of each shaded window stands beside it and under the plateau, where no curve
    % passes, in the colour of its band. The bands are too narrow to hold their own labels, and the
    % ticks do not name them. The ranges are built from lims, the ranges the bands are drawn from.
    value_text(ax, 'data', [lims{1}(2) + 2.5, 2.42], sprintf('%d--%d\\,\\%% SOC', lims{1}), ...
               fsLab, orange);
    value_text(ax, 'data', [lims{2}(1) - 2.5, 2.42], sprintf('%d--%d\\,\\%% SOC', lims{2}), ...
               fsLab, green, 'HorizontalAlignment', 'right');

    % (c) zero-mean voltage in each SOC window: axes side by side in one box, the gap between
    % them holding the tick labels of the right-hand one
    pc = inner(3); gc = 18; wc = (pc(3) - gc)/2;
    yLimC = {[-0.95 0.25], [-0.08 0.3]}; yTickC = {[-0.8 -0.4 0], [0 0.2]}; tkC = {tk.cL, tk.cR};
    for w = 1:2
        ax = panel_axes(fig, [pc(1) + (w - 1)*(wc + gc), pc(2), wc, pc(4)], tkC{w});
        Cw = C{w};
        kw = thin_keep(Cw.tu(Cw.in_window), Cw.x, tolV);
        yline(ax, 0, '--', 'Color', dgrey, 'LineWidth', lwAnno);
        plot(ax, 100*Cw.soc_window(kw), Cw.x(kw), '-', 'Color', colW{w}, 'LineWidth', lwData);
        set(ax, 'XLim', lims{w}, 'XTick', lims{w}, 'YLim', yLimC{w}, 'YTick', yTickC{w});
        xlabel(ax, 'SOC (\%)', 'Interpreter', 'latex', 'FontSize', fsLab);
        if w == 1
            ylabel(ax, '$v - \bar v$ (V)', 'Interpreter', 'latex', 'FontSize', fsLab);
        end
    end

    % (d) energy fraction of each frequency sample. Each stem is a vertical Line from zero to the
    % energy fraction of its frequency sample, the stems of one window in one NaN-separated Line,
    % with a marker at the top of each.
    ax = panel_axes(fig, inner(4), tk.d);
    n = (0:nBins).';
    for w = 1:2
        fr = C{w}.e(1:nBins+1)/sum(C{w}.e);
        xs = n + (2*w - 3)*0.18;                     % the SOC windows side by side
        X = [xs, xs, nan(size(xs))].'; Y = [zeros(size(xs)), fr, nan(size(xs))].';
        plot(ax, X(:), Y(:), '-', 'Color', colW{w}, 'LineWidth', lwData);
        plot(ax, xs, fr, 'o', 'Color', colW{w}, 'MarkerFaceColor', colW{w}, ...
             'MarkerSize', msMark, 'LineWidth', lwMark, 'LineStyle', 'none');
    end
    text(ax, -0.13, 0.04, '$e[0] = 0$', 'Interpreter', 'latex', 'FontSize', fsNoteE0, ...
         'Color', dgrey, 'Rotation', 90);
    set(ax, 'XLim', [-1 nBins + 0.6], 'XTick', [0 nBins/2 nBins], 'YLim', [0 0.55], 'YTick', [0 0.25 0.5]);
    xlabel(ax, '$n$', 'Interpreter', 'latex', 'FontSize', fsLabN);
    ylabel(ax, '$e[n]/E_{[l,u]}$', 'Interpreter', 'latex', 'FontSize', fsLab);

    % (e) accumulated energy fraction against frequency, with the one f_alpha of both windows
    ax = panel_axes(fig, inner(5), tk.e, 'XScale', 'log');
    for w = 1:2
        sel = 2:find(C{w}.f <= 0.1, 1, 'last');
        plot(ax, C{w}.f(sel), C{w}.Ecum(sel)/C{w}.Ecum(end), '-', 'Color', colW{w}, 'LineWidth', lwData);
    end
    fA = C{1}.f_alpha;
    xline(ax, fA, '--', 'Color', dgrey, 'LineWidth', lwAnno);
    plot(ax, fA, alphaW(1), 'o', 'Color', dgrey, 'MarkerFaceColor', dgrey, 'MarkerSize', msMark, ...
         'LineWidth', lwMark, 'LineStyle', 'none');
    plot(ax, fA, alphaW(2), 's', 'Color', dgrey, 'MarkerFaceColor', dgrey, 'MarkerSize', msMark, ...
         'LineWidth', lwMark, 'LineStyle', 'none');
    set(ax, 'XLim', [1e-4 1e-1], 'XTick', [1e-4 1e-3 1e-2], 'YLim', [0.35 1], 'YTick', [0.4 0.7 1]);
    xlabel(ax, '$f$ (Hz)', 'Interpreter', 'latex', 'FontSize', fsLabHz);
    ylabel(ax, '$C[n]$', 'Interpreter', 'latex', 'FontSize', fsLabC);
    xn = (log10(fA) + 4)/3;                          % normalized abscissa of f_alpha
    text(ax, xn + 0.02, 0.06, '$f_\alpha$', 'Units', 'normalized', 'Interpreter', 'latex', ...
         'FontSize', fsNoteFa, 'Color', dgrey, 'VerticalAlignment', 'bottom');
    value_text(ax, 'normalized', [0.97 0.40], sprintf('$\\alpha = %.1f\\,\\%%$', 100*alphaW(1)), ...
               fsLab, orange, 'HorizontalAlignment', 'right');
    value_text(ax, 'normalized', [0.97 0.14], sprintf('$\\alpha = %.1f\\,\\%%$', 100*alphaW(2)), ...
               fsLab, green, 'HorizontalAlignment', 'right');

    % (f) from f_alpha to the SOC interval. Lines, each centred in the box, in the order of the
    % calculation: the C-rate and the sampling frequency that the retained bandwidth asks for side
    % by side, and under them the SOC interval they give. SOC is set upright.
    bf = boxes(6, :); xc = bf(1) + bf(3)/2;
    gapF = 24;                                       % pt between the expressions of the first line
    tC = value_text(ov, 'data', [0, bf(2) + 29.5], sprintf('$c = %.4f$ h$^{-1}$', C{1}.c), ...
                    fsLab, [0 0 0]);
    tF = value_text(ov, 'data', [0, bf(2) + 29.5], ...
                    sprintf('$f_{\\mathrm{desired}} = 2 f_\\alpha = %.2f$ mHz', 1e3*C{1}.f_desired), ...
                    fsLab, [0 0 0]);
    wC = tC.Extent(3); wFr = tF.Extent(3);           % their widths as drawn, in points
    xC = xc - (wC + gapF + wFr)/2;
    tC.Position(1) = xC; tF.Position(1) = xC + wC + gapF;
    value_text(ov, 'data', [xc, bf(2) + 12.5], ...
               sprintf('$\\Delta \\mathrm{SOC}_\\alpha = c/(3600\\,f_{\\mathrm{desired}}) = %.2f\\,\\%%$', 100*dS(1)), ...
               fsLab, [0 0 0], 'HorizontalAlignment', 'center');

    % (g) the graded GITT grid: the samples of the GITT OCV on the pseudo-OCV curve, the fine
    % steps in the colour of their SOC window and the coarse ones in blue
    ax = panel_axes(fig, inner(7), tk.g);
    for w = 1:2
        patch(ax, lims{w}([1 2 2 1]), [2 2 3.7 3.7], tint(colW{w}), 'EdgeColor', 'none');
    end
    plot(ax, 100*U.soc(keepA), U.vu(keepA), '-', 'Color', tint(blue), 'LineWidth', lwAnno);
    [socS, ord] = sort(100*O.SOC_samples_dis(:));
    ocvS = O.OCV_samples_dis(:); ocvS = ocvS(ord);
    stepS = diff(socS);
    fine = stepS < 1;
    isFine = [fine; false] | [false; fine];
    lowF = isFine & socS < 50; highF = isFine & socS >= 50;
    plot(ax, socS(~isFine), ocvS(~isFine), 'o', 'Color', blue, 'MarkerFaceColor', 'w', ...
         'MarkerSize', msMark, 'LineWidth', lwMark, 'LineStyle', 'none');
    plot(ax, socS(lowF), ocvS(lowF), 'o', 'Color', orange, 'MarkerFaceColor', orange, ...
         'MarkerSize', msMark, 'LineWidth', lwMark, 'LineStyle', 'none');
    plot(ax, socS(highF), ocvS(highF), 'o', 'Color', green, 'MarkerFaceColor', green, ...
         'MarkerSize', msMark, 'LineWidth', lwMark, 'LineStyle', 'none');
    value_text(ax, 'normalized', [0.10 0.30], '0.5\,\% intervals', fsLab, orange);
    value_text(ax, 'normalized', [0.965 0.30], '0.5\,\% intervals', fsLab, green, ...
               'HorizontalAlignment', 'right');
    value_text(ax, 'normalized', [0.45 0.40], '2\,\% intervals', fsLab, blue);
    set(ax, 'XLim', [0 100], 'XTick', [0 50 100], 'YLim', [2 3.7], 'YTick', [2 2.8 3.6]);
    xlabel(ax, 'SOC (\%)', 'Interpreter', 'latex', 'FontSize', fsLab);
    ylabel(ax, 'OCV (V)', 'Interpreter', 'latex', 'FontSize', fsLab);
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% export
% The root default that the draw cell changed is put back, and then those of the session; they are
% put back as well when the export fails. The export asks for the padding of the figure, so that
% the page is the canvas, one column wide.
try
    if ~isfolder(cfg.figures_dir)
        mkdir(cfg.figures_dir);
    end
    % In R2026b Update 1 'Padding' takes effect for this figure, which has a menu bar, only
    % after a first export, so one PDF is written to a temporary file and deleted before the
    % PDF of the figure is written.
    warmUp = [tempname '.pdf'];
    exportgraphics(fig, warmUp, 'ContentType', 'vector', 'Padding', 'figure');
    delete(warmUp);
    exportgraphics(fig, fullfile(cfg.figures_dir, 'method_overview_cell1_no_h.pdf'), ...
                   'ContentType', 'vector', 'Padding', 'figure');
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
