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
% Input: the processed file of the discharge GITT test, and the index pairs of its pulses and
% rests, which gitt_segments finds from its current. I is the current [A], positive in
% discharge; v is the terminal voltage [V]; time is the test time [s]. A segment is a row
% [first, last] of indices into the signals.
try
    cell1Channel = 2;
    T = load_test(cfg, cell1Channel, 'discharge_GITT');
    time = T.time;
    I = T.I;
    v = T.v;
    [dis_pulse_seg_GITT, dis_relax_seg_GITT] = gitt_segments(I);
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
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
    set(0,'DefaultAxesFontSize',16);

    % The window starts at the second sample of the file, the first sample of the GITT sequence.
    m_win = (1:numel(time)).' >= 2;
    x_all = time/3600;
    t0    = x_all(find(m_win,1));
    x_vec = x_all(m_win) - t0;
    y_vec = v(m_win);
    i_vec = I(m_win);

    % The end of the rest before a pulse, the pulse, and the whole rest after it. The pulse, the
    % rest before it and the rest after it are found from the window: the first pulse whose rising
    % edge lies in it. The label of the ohmic step stands to the left of the rising edge and needs
    % the room before the pulse.
    x1 = 73.20;  x2 = 77.175;         % h, relative to t0; x2 lies just past the end of the rest, room for its cross

    t_on  = time(dis_pulse_seg_GITT(:,1))/3600 - t0;
    t_off = time(dis_pulse_seg_GITT(:,2))/3600 - t0;
    kp    = find(t_on >= x1 & t_on <= x2, 1);       % the pulse the window shows
    tA    = t_on(kp);                 % its rising edge
    tB    = t_off(kp);                % its falling edge
    tL    = tB + 600/3600;            % the fine logging ends a set time into the rest

    t_relax = time(dis_relax_seg_GITT(:,2))/3600 - t0;
    k_in    = find(t_relax >= x1 & t_relax <= x2);
    kStar   = dis_relax_seg_GITT(k_in(end), 2);     % end of the rest after the pulse
    kBar    = dis_pulse_seg_GITT(kp, 1);            % last sample before the rising edge, which ends the rest before the pulse
    mz = (x_vec >= x1) & (x_vec <= time(kStar)/3600 - t0);   % the samples shown end with that rest: the next pulse is logged at the fine interval

    fig = figure;
    hfig = tiledlayout(2,1);
    hfig.TileSpacing = 'compact';
    hfig.Padding     = 'compact';
    % Units and interpreters are set on the figure and on each text and axes.
    set(gcf,'Units','pixels','Position',[100 300 700 673]);
    tickOpts = {'TickLabelInterpreter','tex'};
    txt      = {'Interpreter','tex'};

    axA = nexttile; set(axA,tickOpts{:}); hold(axA,'on'); box(axA,'on'); grid(axA,'on');
    plot(axA, x_vec, i_vec, 'LineWidth',1.2);
    ylabel(axA,'Current [A]',txt{:});
    xlabel(axA,'Time [h]',txt{:});
    axis(axA,[-10 230 -1.25 0.75]);
    % The floor is dropped below zero to give the inset room.
    % The ticks are pinned to the values the current takes.
    yticks(axA,[0 0.3 0.6]);

    axB = nexttile; set(axB,tickOpts{:}); hold(axB,'on'); box(axB,'on'); grid(axB,'on');
    plot(axB, x_vec, y_vec, 'LineWidth',2.0);
    ylabel(axB,'Voltage [V]',txt{:});
    xlabel(axB,'Time [h]',txt{:});
    axis(axB,[-10 230 1.9 3.7]);

    % Panel labels, outside the axes and with no background, so that a label hides no sample.
    labelOpts = {'Units','normalized', 'FontWeight','bold', 'FontSize',18, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', txt{:}};
    text(axA, 0, 1.01, '(a)', labelOpts{:});
    text(axB, 0, 1.01, '(b)', labelOpts{:});

    % In the MATLAB release of the package a nexttile call after an axes call deletes the earlier
    % tiles, so the insets come last. They share their left edge and their width, so the same
    % instant lies on one vertical in both.
    in_rel = [0.08 0.22 0.46 0.36];   % inset placement inside a panel, as fractions of the panel
    panels = {axA, axB};
    traces = {i_vec, y_vec};
    insets = gobjects(1,2);
    drawnow;
    for p = 1:2
        axP = panels{p};
        d   = traces{p};
        yl  = [min(d(mz)) max(d(mz))];
        pad = 0.08*max(eps, diff(yl));
        ylz = yl + [-pad pad];
        if p == 1, ylz = [-0.08 0.72]; end           % zero and the pulse, with room for the labels
        rectangle(axP,'Position',[x1 ylz(1) (x2-x1) diff(ylz)], ...
            'EdgeColor','k','LineWidth',1.5);
        pP  = axP.Position;
        pin = [pP(1)+in_rel(1)*pP(3), pP(2)+in_rel(2)*pP(4), ...
               in_rel(3)*pP(3),       in_rel(4)*pP(4)];
        if p == 1, pin(2) = pP(2)+0.15*pP(4); end    % lower in (a), under the trace, where the floor of the axis is empty
        axI = axes(fig, 'Units','normalized','Position',pin,tickOpts{:});
        hold(axI,'on'); box(axI,'on'); grid(axI,'on');
        if p == 1
            % the span logged at the fine interval, drawn first so that it lies under the trace
            patch(axI, [tA tL tL tA], [ylz(1) ylz(1) ylz(2) ylz(2)], [0.86 0.86 0.86], 'EdgeColor','none');
        elseif p == 2
            % one pulse-and-relaxation segment, from the rising edge to the end
            % of the rest, in a tint that is not the grey of the band of (a)
            tE = time(kStar)/3600 - t0;
            patch(axI, [tA tE tE tA], [ylz(1) ylz(1) ylz(2) ylz(2)], [1.00 0.93 0.80], 'EdgeColor','none');
        end
        plot(axI, x_vec(mz), d(mz), 'LineWidth',2.0);
        xlim(axI,[x1 x2]); ylim(axI, ylz);
        xlabel(axI,'Time [h]',txt{:});
        set(axI,'FontSize',12);
        insets(p) = axI;
        % connectors from the rectangle's bottom corners to the inset's top corners
        pI = axI.Position;
        [xn,yn] = axis_norm(axP, x1, ylz(1));
        annotation(fig, 'line',[xn pI(1)],[yn pI(2)+pI(4)],'Color','k','LineWidth',1.2);
        [xn,yn] = axis_norm(axP, x2, ylz(1));
        annotation(fig, 'line',[xn pI(1)+pI(3)],[yn pI(2)+pI(4)],'Color','k','LineWidth',1.2);
    end

    % The label of the rising edge stands left of the edge, that of the falling edge right of it,
    % and the notes of (a) and (b) share their left edge, xNote.
    edgeOpts = {'FontSize',11, 'Rotation',90, 'HorizontalAlignment','center', txt{:}};
    noteOpts = {'FontSize',10, 'Color',[0.25 0.25 0.25], 'VerticalAlignment','middle', txt{:}};
    xNote    = 74.62;                 % h
    text(insets(1), tA - 0.10, 0.36, 'rising edge',  'VerticalAlignment','bottom', edgeOpts{:});
    text(insets(1), tB + 0.10, 0.36, 'falling edge', 'VerticalAlignment','top',    edgeOpts{:});
    text(insets(1), xNote, 0.32, {'shaded: logged every 0.1 s','elsewhere: every 1 s'}, noteOpts{:});

    ylB   = ylim(insets(2));
    hStar = plot(insets(2), time(kStar)/3600 - t0, v(kStar), 'rx','LineWidth',2,'MarkerSize',10);
    % the samples on either side of the rising edge, v[kBar] and v[kBar+1]
    vEdge = reshape(v(kBar + [0 1]), 1, []);
    plot(insets(2), reshape(time(kBar + [0 1]), 1, [])/3600 - t0, vEdge, 'ko', ...
        'MarkerFaceColor','w', 'LineWidth',1.5, 'MarkerSize',6);
    % the label of the step stands below the lower circle and left of both, clear of the trace
    % before the pulse
    text(insets(2), tA - 0.08, min(vEdge), '\Deltav_{ohm}', 'FontSize',11, ...
        'HorizontalAlignment','right', 'VerticalAlignment','top', txt{:});
    text(insets(2), xNote, ylB(1) + 0.40*diff(ylB), {'tinted: one pulse-and-','relaxation segment'}, noteOpts{:});
    legend(hStar,'GITT OCV sample','location','south','Box','off',txt{:});

    % The extent of a text, grown by what the widest line of the inset reaches on either side of
    % its path, holds no sample of a line and meets no stroke between two samples; grown by the
    % radius of a marker as drawn, it holds no marker. A label over the edge of a pulse covers one
    % stroke and no sample.
    % The margins are given in points and converted to the normalized units of the figure. The
    % extents follow the fonts of the machine, so a text that covers one raises a warning and the
    % script goes on; the count of texts does not follow them, so a wrong count is an error.
    drawnow;
    textsOfInset = [3 2];                                  % (a), (b)
    insetName    = {'(a)', '(b)'};
    pxPerPt      = get(groot, 'ScreenPixelsPerInch')/72;
    figPx        = fig.Position(3:4);
    grow = @(e, pt) e + pt*pxPerPt*[-1/figPx(1), -1/figPx(2), 2/figPx(1), 2/figPx(2)];
    for p = 1:2
        axI = insets(p);
        tx  = findobj(axI, 'Type', 'text');
        if numel(tx) ~= textsOfInset(p)
            error('fig_gitt_time_profiles:insetTexts', ...
                'the inset of %s holds %d texts, not the %d it is drawn with', ...
                insetName{p}, numel(tx), textsOfInset(p));
        end
        ln    = findobj(axI.Children, 'flat', 'Type', 'line');
        drawn = ln(~strcmp({ln.LineStyle}, 'none'));
        marks = ln(~strcmp({ln.Marker}, 'none'));
        half  = max([0, drawn.LineWidth])/2;
        for k = 1:numel(tx)
            [~, e] = samples_under_box(axI, tx(k), ln);   % the extent, in the frame of the figure
            eS = grow(e, half);
            nSamples = samples_under_box(axI, eS, drawn);
            nStrokes = strokes_under_box(axI, eS, drawn);
            nMarkers = 0;
            for h = reshape(marks, 1, [])
                nMarkers = nMarkers + samples_under_box(axI, grow(e, h.MarkerSize/2 + h.LineWidth/2), h);
            end
            if nSamples + nStrokes + nMarkers > 0
                warning('fig_gitt_time_profiles:labelOverTrace', ...
                    'the text "%s" in the inset of %s covers %d samples, %d strokes and %d markers of the inset', ...
                    strjoin(cellstr(tx(k).String), ' / '), insetName{p}, nSamples, nStrokes, nMarkers);
            end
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
    exportgraphics(fig, fullfile(cfg.figures_dir, 'gitt_time_profiles.pdf'), 'Resolution', 300);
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
