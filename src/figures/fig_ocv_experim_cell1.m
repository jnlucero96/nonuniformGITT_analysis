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
% Inputs: the pseudo-OCV curve of the C/50 test and the GITT OCV samples of Cell 1, in
% discharge. SOC_vec is the SOC of the pseudo-OCV curve [fraction]; SOC_samples is the SOC of
% the GITT OCV samples [fraction]; the voltages are in V.
try
    cell1Channel = 2;
    in = struct();
    in.pseudoOCV = result_file(cfg, cell1Channel, 'pseudoOCV');
    in.OCV = result_file(cfg, cell1Channel, 'OCV');
    inputFiles = struct2cell(in);
    missing = inputFiles(~cellfun(@isfile, inputFiles));
    if ~isempty(missing)
        error('fig_ocv_experim_cell1:inputsMissing', ...
            ['The input file %s of Channel %d does not exist. Create it with the captest and ocv ' ...
             'Phases for this Channel, or restore the results folder.'], missing{1}, cell1Channel);
    end
    P = load(in.pseudoOCV);
    O = load(in.OCV);
    % SOC reported in percent
    D.soc_p_dis = 100*P.SOC_vec_dis_C50;  D.v_p_dis = P.pseudo_ocv_dis_C50;
    D.soc_g_dis = 100*O.SOC_samples_dis;  D.v_g_dis = O.OCV_samples_dis;
    % The GITT OCV as the uniform coarse grid of coarse_grid_runs would have sampled it: the
    % samples it keeps, and one run of fine samples at each end of the SOC range.
    [runs, kept] = coarse_grid_runs(O.SOC_samples_dis, O.OCV_samples_dis);
    assert(numel(runs) == 2 && runs(1).from_soc > runs(2).from_soc, 'fig_ocv_experim_cell1:fineRuns', ...
           'expected two runs of fine samples, the upper one first; found %d', numel(runs));
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% Top row    : lower zoom | full SOC range | upper zoom
% Bottom row : lower zoom on the coarse grid | (same) | upper zoom on the coarse grid
% The bottom row draws, over the zoomed regions, the GITT OCV as it was measured and the
% same curve as the uniform coarse grid of coarse_grid_runs would have sampled it: it keeps one
% sample per stride of each run of fine samples, counted from the plateau. Both curves are
% straight between their samples.
% The inset of the full range enlarges a window of the plateau in the middle of the SOC range,
% where the voltage axis of the full range is too long to show the gap between the curves.
% Every graphics object of the cell is made in fig: the calls before the first drawnow act on the
% figure just made, and the inset axes and the annotation lines after it name fig as their parent.
% The cell changes root defaults: new figures are invisible, and new axes start at the font
% size set below. The figure is drawn invisible whatever cfg.show_figures says, so that the window
% of a display smaller than the figure cannot clamp it before its layout is measured and the PDF
% is written. The export cell puts both defaults back, and so does the catch block of this cell
% when a statement of it fails. A second run of this cell in the same workspace keeps the root
% defaults that the first run recorded. The graphics defaults are pinned again here when the
% export cell of an earlier run has released them.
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
    colDis = '#dd5400';    % the GITT OCV (discharge)
    colPse = [0 0 0];      % the pseudo-OCV curve
    col2   = '#009e73';    % the GITT OCV on the coarse grid: a green apart from the orange of the GITT OCV
    lw     = 1.6;
    ms     = 3;
    mkr    = 'o';
    % named vw: view is a MATLAB built-in. The full range takes both rows. fineRun names
    % no run in the top row; in the bottom row it names the run of fine samples
    % that the view compares with its coarse-grid version.
    vw(1).name = '0-4% SOC';                      vw(1).xl = [0 4];     vw(1).yl = [2.00 3.35];
    vw(2).name = 'full range';                    vw(2).xl = [0 100];   vw(2).yl = [1.95 3.70];
    vw(3).name = '98-100% SOC';                   vw(3).xl = [98 100];  vw(3).yl = [3.30 3.65];
    vw(4).name = '0-4% SOC';                      vw(4).xl = [0 4];     vw(4).yl = [2.30 3.20];
    vw(5).name = '98-100% SOC';                   vw(5).xl = [98 100];  vw(5).yl = [3.30 3.65];
    tile = [1 3 5 7 11];
    span = {[1 2], [2 2], [1 2], [1 2], [1 2]};
    fineRun = [0 0 0 2 1];
    nv      = numel(vw);
    letters = {'a','b','c','d','e'};
    % ins.xl and ins.yl are the window that the inset of the full range enlarges, in percent SOC
    % and in volts. Its edges fall between two samples of the GITT OCV, clear of either, so that
    % no sample lies on the rectangle that marks the window or on the frame of the inset. pos
    % places the plot box of the inset, in fractions of that of the full range: under the plateau,
    % the grid of the panel between its tick labels as exported (the tiles are a little wider
    % there than on screen). stride thins the pseudo-OCV curve that the inset draws, and nothing
    % else: a dash pattern follows the length of the path, and the whole curve inside the window
    % has so many samples that its dashes lie on one another and print as a solid band. The bar
    % of the inset is still taken from the whole curve.
    ins.xl     = [38 59];
    ins.yl     = [3.26 3.31];
    ins.pos    = [0.378 0.125 0.57 0.48];
    ins.stride = 5000;
    fig = figure('Color','w');
    set(gcf, "Position", [100 300 1400 620]);
    tiledlayout(2, 6, 'TileSpacing','compact', 'Padding','compact');
    ax  = gobjects(1, nv);
    for v = 1:nv
        ax(v) = nexttile(tile(v), span{v}); hold on; grid on; box on;
        if fineRun(v) == 0
            p1 = plot(D.soc_p_dis, D.v_p_dis, '--', 'Color',colPse, 'LineWidth',lw);
        end
        p2 = plot(D.soc_g_dis, D.v_g_dis, '-',  'Color',colDis, 'LineWidth',lw, ...
    'Marker',mkr,'MarkerSize',ms,'MarkerFaceColor','w');
        if fineRun(v) > 0
            p3 = plot(D.soc_g_dis(kept), D.v_g_dis(kept), '-', 'Color',col2, 'LineWidth',lw, ...
    'Marker','s','MarkerSize',ms+3,'MarkerFaceColor',col2);
            % the omitted sample where the curves are furthest apart: a bar
            % from the measured sample to the straight line of the coarse-grid curve
            r  = runs(fineRun(v));
            xm = D.soc_g_dis(r.i_max);
            ym = [D.v_g_dis(r.i_max), ...
                  interp1(O.SOC_samples_dis(r.keep), O.OCV_samples_dis(r.keep), O.SOC_samples_dis(r.i_max))];
            plot([xm xm], ym, 'k-', 'LineWidth',2.5);
            % its label stands on the side of the bar where neither curve runs
            if r.err_mV > 0
                text(xm - 0.02*diff(vw(v).xl), max(ym) + 0.03*diff(vw(v).yl), sprintf('%.1f mV', abs(r.err_mV)), ...
                    'FontSize',14, 'HorizontalAlignment','right', 'VerticalAlignment','bottom', 'Interpreter','none');
            else
                text(xm + 0.02*diff(vw(v).xl), min(ym) - 0.03*diff(vw(v).yl), sprintf('%.1f mV', abs(r.err_mV)), ...
                    'FontSize',14, 'HorizontalAlignment','left', 'VerticalAlignment','top', 'Interpreter','none');
            end
        end
        xlim(vw(v).xl);
        ylim(vw(v).yl);
        title(['(' letters{v} ') ' vw(v).name], ...
    'FontWeight','normal','Interpreter','none');
    if ismember(v, [1 4]), ylabel('Voltage [V]'); end
        xlabel('SOC [%]');
    end
    hLeg = [p1 p2 p3];
    for v = [1 3]
        rectangle(ax(2), 'Position', [vw(v).xl(1) vw(v).yl(1) diff(vw(v).xl) diff(vw(v).yl)], ...
            'EdgeColor','k', 'LineWidth',1.2);
    end
    rectangle(ax(2), 'Position', [ins.xl(1) ins.yl(1) diff(ins.xl) diff(ins.yl)], ...
        'EdgeColor','k', 'LineWidth',1.2);
    lgd = legend(hLeg, {'pOCV (C/50)', 'GITT OCV', 'GITT OCV at a 2% SOC interval'}, ...
    'Orientation','horizontal','NumColumns',3);
    lgd.Layout.Tile = 'south';
    lgd.FontSize = 18.9;
    % The dashed lines from each zoom to its rectangle are annotations, which live in the figure.
    % They are placed in figure coordinates, so they are drawn last, once the layout has settled.
    drawnow;
    dash = {'Color',[0.2 0.2 0.2], 'LineStyle','--', 'LineWidth',1.0};
    pA = ax(1).Position;  pC = ax(3).Position;
    [xr, yt] = axis_norm(ax(2), vw(1).xl(1), vw(1).yl(2));
    [~,  yb] = axis_norm(ax(2), vw(1).xl(1), vw(1).yl(1));
    annotation(fig, 'line', [pA(1)+pA(3) xr], [pA(2)+pA(4) yt], dash{:});
    annotation(fig, 'line', [pA(1)+pA(3) xr], [pA(2)       yb], dash{:});
    [xr, yt] = axis_norm(ax(2), vw(3).xl(2), vw(3).yl(2));
    [~,  yb] = axis_norm(ax(2), vw(3).xl(2), vw(3).yl(1));
    annotation(fig, 'line', [pC(1) xr], [pC(2)+pC(4) yt], dash{:});
    annotation(fig, 'line', [pC(1) xr], [pC(2)       yb], dash{:});
    % The inset is an axes of the figure: it stands on the plot box of the full range, which has
    % settled by now. It draws the curves of that panel as every view of the top row draws
    % them, except that the pseudo-OCV curve is thinned by ins.stride, and its font size is set
    % here, because the layout does not scale it.
    pB   = ax(2).Position;
    axIn = axes(fig, 'Position',[pB(1)+ins.pos(1)*pB(3), pB(2)+ins.pos(2)*pB(4), ins.pos(3)*pB(3), ins.pos(4)*pB(4)], ...
                'Color','w');
    hold(axIn,'on'); grid(axIn,'on'); box(axIn,'on');
    plot(axIn, D.soc_p_dis(1:ins.stride:end), D.v_p_dis(1:ins.stride:end), '--', 'Color',colPse, 'LineWidth',lw);
    plot(axIn, D.soc_g_dis, D.v_g_dis, '-',  'Color',colDis, 'LineWidth',lw, ...
    'Marker',mkr,'MarkerSize',ms,'MarkerFaceColor','w');
    % the distance between the curves, taken where the GITT OCV has a sample:
    % a bar from the sample nearest to the middle of the SOC range to the
    % pseudo-OCV curve at the SOC of that sample, read between the samples of
    % the C/50 test that bracket it. The SOC is a fraction in the interpolation,
    % as in the bars of the bottom row. Its label stands left of the bar, between
    % the curves.
    [~, iGap] = min(abs(D.soc_g_dis - 50));
    xGap = D.soc_g_dis(iGap);
    yGap = [D.v_g_dis(iGap), ...
            interp1(P.SOC_vec_dis_C50, P.pseudo_ocv_dis_C50, O.SOC_samples_dis(iGap))];
    plot(axIn, [xGap xGap], yGap, 'k-', 'LineWidth',2.5);
    hGap = text(axIn, xGap - 0.035*diff(ins.xl), mean(yGap), sprintf('%.1f mV', 1e3*abs(diff(yGap))), ...
        'FontSize',13, 'HorizontalAlignment','right', 'VerticalAlignment','middle', 'Interpreter','none');
    xlim(axIn, ins.xl);
    ylim(axIn, ins.yl);
    set(axIn, 'FontSize',13, 'XTick',40:5:55, 'YTick',3.27:0.01:3.30);
    ytickformat(axIn, '%.2f');
    drawnow;
    % The inset, with its tick labels, hides no sample of the full range, and the label of the bar
    % hides no sample of the inset. Both extents follow the fonts of the machine, so a failure is
    % a warning and the script goes on and writes the figure.
    nUnder = samples_under_box(ax(2), axIn);
    if nUnder > 0
        warning('fig_ocv_experim_cell1:insetOverCurve', ...
            'the inset of the full range covers %d samples of its two curves', nUnder);
    end
    nUnder = samples_under_box(axIn, hGap);
    if nUnder > 0
        warning('fig_ocv_experim_cell1:gapLabelOverCurve', ...
            'the label of the bar of the inset covers %d samples of its two curves', nUnder);
    end
    % from the lower corners of the window to the upper corners of the inset
    pI = axIn.Position;
    [xwl, ywb] = axis_norm(ax(2), ins.xl(1), ins.yl(1));
    [xwr, ~  ] = axis_norm(ax(2), ins.xl(2), ins.yl(1));
    annotation(fig, 'line', [xwl pI(1)],       [ywb pI(2)+pI(4)], dash{:});
    annotation(fig, 'line', [xwr pI(1)+pI(3)], [ywb pI(2)+pI(4)], dash{:});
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
    exportgraphics(fig, fullfile(cfg.figures_dir, 'ocv_experim_cell1.pdf'), 'Resolution', 300);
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
