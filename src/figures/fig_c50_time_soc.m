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
% Input: the processed file of the C/50 discharge test. T.I is the current [A], positive in
% discharge; T.v is the terminal voltage [V]; T.time is the test time [s].
try
    cell1Channel = 2;
    T = load_test(cfg, cell1Channel, 'discharge_C50');
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% The discharge is constant current, so SOC is affine in elapsed time, and the ruler across the
% top is uniform.
% Every graphics object of the cell is made in fig: the calls before the first drawnow act on the
% figure just made, the new axes and the annotation lines after it name fig as their parent, and
% fig is made the current figure before each add_zoom, which makes its inset axes in the current
% figure.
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
    set(0,'DefaultAxesFontSize',16);

    fig = figure;
    hfig = tiledlayout(1,1);
    ax1 = nexttile; hold(ax1,'on'); box(ax1,'on'); grid(ax1,'on');

    x_vec = T.time/3600;
    x_vec = x_vec - x_vec(1);
    y_vec = T.v;
    i_vec = T.I;

    plot(ax1, x_vec, y_vec, 'LineWidth',2.5);
    ylabel(ax1,'Voltage [V]');
    xlabel(ax1,'Time [h]');
    axis(ax1,[0 55 1.9 3.9]);

    hfig.TileSpacing = 'compact';
    hfig.Padding     = 'compact';
    set(gcf,"Position",[100 500 700 280]);

    tanHalfWin  = 0.05;   % h, half-window of the estimate of the local slope
    tanSpan     = 0.45;   % fraction of the zoom window spanned by a tangent

    mainTanX    = 17;     % h, abscissa of the tangent on the main axes
    mainTanHalf = 5;      % h, half-length of that tangent

    % each zoom: {window [h], inset position as fractions of the main axes [left bottom width
    % height], abscissa of its tangent [h], side of its box on which the inset stands}
    zoomList = { {[-0.2  1.5], [0.05 0.14 0.34 0.46], 0.02,  'below'}, ...    % start
                 {[48.0 53.5], [0.50 0.14 0.34 0.46], 52.22, 'left'} };       % end

    drawnow;   % let the tile settle before reading ax1.Position

    for t = 1:numel(mainTanX)
        add_tangent(ax1, x_vec, y_vec, mainTanX(t), tanHalfWin, mainTanHalf);
    end

    insets = gobjects(1, numel(zoomList));
    for z = 1:numel(zoomList)
        set(groot, 'CurrentFigure', fig);        % add_zoom makes its inset axes in the current figure
        insets(z) = add_zoom(ax1, x_vec, y_vec, zoomList{z}{1}, zoomList{z}{2}, zoomList{z}{3}, ...
                             tanHalfWin, tanSpan);
    end
    % add_tangent writes the label of a tangent to the right of its point. In the end inset that
    % side has no room and the label would run past the edge of the inset, so it stands left of
    % its point and below it, shifted further left.
    tEnd = findobj(insets(2), 'Type', 'text');
    set(tEnd, 'HorizontalAlignment','right', 'VerticalAlignment','top');
    tEnd.Position(1) = tEnd.Position(1) - 0.20;      % h, clear of the cross

    % Q and the mean current come from the plotted test itself.
    Qdis = trapz(x_vec, i_vec);            % Ah delivered over the test
    Idis = mean(i_vec);                    % A, constant-current discharge
    socOfTime = @(t) 100*(1 - t*Idis/Qdis);   % t in h; dimensionless ratio

    drawnow;                                % ax1.Position is final only after this
    axTop = axes(fig, 'Units','normalized', 'Position', ax1.Position, ...
                 'XAxisLocation','top', 'YAxisLocation','right', ...
                 'Color','none', 'XDir','reverse', ...
                 'YTick',[], 'Box','off', 'FontSize',16);
    xl = xlim(ax1);
    xlim(axTop, sort(socOfTime(xl)));
    % Explicit ticks: the main axes runs past the end of the data, so the natural
    % limits of the ruler reach slightly negative SOC. The ticks stay in the physical range.
    xticks(axTop, 0:20:100);
    xlabel(axTop, 'SOC [%]');

    % Each line joins a corner of the side of the box that faces the inset to the corner of the
    % facing side of the inset. The box is taken as the axes draws it, clipped to the limits (the
    % start box begins left of the axis), and it spans the limits of its inset, which
    % add_zoom sets from the same window. The lines are annotations, which live in the figure and
    % are placed in figure coordinates, so they are drawn last, once the layout has settled.
    % Mid gray, so that they do not read as the black tangents.
    drawnow;
    dash = {'Color',[0.45 0.45 0.45], 'LineStyle','--', 'LineWidth',1.0};
    xl = xlim(ax1);
    yl = ylim(ax1);
    for z = 1:numel(zoomList)
        xr = zoomList{z}{1};
        yr = ylim(insets(z));
        [xb, yb] = axis_norm(ax1, [max(xr(1), xl(1)), min(xr(2), xl(2))], ...
                                  [max(yr(1), yl(1)), min(yr(2), yl(2))]);
        pI = insets(z).Position;
        switch zoomList{z}{4}
            case 'below'    % the bottom corners of the box to the top corners of the inset
                annotation(fig, 'line', [xb(1) pI(1)],       [yb(1) pI(2)+pI(4)], dash{:});
                annotation(fig, 'line', [xb(2) pI(1)+pI(3)], [yb(1) pI(2)+pI(4)], dash{:});
            case 'left'     % the left corners of the box to the right corners of the inset
                annotation(fig, 'line', [xb(1) pI(1)+pI(3)], [yb(2) pI(2)+pI(4)], dash{:});
                annotation(fig, 'line', [xb(1) pI(1)+pI(3)], [yb(1) pI(2)],       dash{:});
            otherwise
                error('fig_c50_time_soc:zoomSide', 'zoom %d: no rule for an inset that stands ''%s'' of its box', z, zoomList{z}{4});
        end
    end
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
    exportgraphics(fig, fullfile(cfg.figures_dir, 'c50_time_soc.pdf'), 'Resolution', 300);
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
