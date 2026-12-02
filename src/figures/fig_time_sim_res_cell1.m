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
% Inputs: the processed file of the discharge GITT test, the GITT OCV and the parameters file of
% Cell 1, and the stage cache entry of the second-order fit over the discharge GITT steps
% (double_dis_joint). replay_gitt_step reads the processed file.
% The figure draws the fit's own simulation of each GITT step: native timestamps, zero initial
% overpotential, the parameters of the parameters file (replay_gitt_step). The RMSE it prints is
% the time-weighted RMSE the stage cache entry holds (published_rmse). The replay must give that
% RMSE bit for bit at every step of the sequence, so that a panel never draws one simulation and
% prints the RMSE of another.
try
    cell1Channel = 2;
    in = struct();
    in.OCV = result_file(cfg, cell1Channel, 'OCV');
    in.parameters = result_file(cfg, cell1Channel, 'parameters');
    in.stageEntry = fullfile(cfg.cache_dir, sprintf('%d_full_double_dis_joint.mat', cell1Channel));
    inputFiles = struct2cell(in);
    missing = inputFiles(~cellfun(@isfile, inputFiles));
    if ~isempty(missing)
        error('fig_time_sim_res_cell1:inputsMissing', ...
            ['The input file %s of Channel %d does not exist. Create it with the ocv, identify ' ...
             'and assemble Phases for this Channel, or restore the results folder.'], ...
            missing{1}, cell1Channel);
    end
    prm  = published_rmse(cell1Channel, 'dis', cfg);
    Sall = replay_gitt_step(cfg, cell1Channel, 'dis', 1:numel(prm));
    bad  = find([Sall.rmse_time] ~= reshape(prm, 1, []), 1);
    if ~isempty(bad)
        error('fig_time_sim_res_cell1:rmseStepMismatch', ...
              ['replay_gitt_step gives %.17g V for discharge step %d and the ' ...
               'stage cache holds %.17g V. They must be equal bit for bit.'], ...
              Sall(bad).rmse_time, bad, prm(bad));
    end
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% In (a) and (c) the relaxed voltage runs through the panel at the height of the inset, so the
% inset stands above the traces and the RMSE label below them; in (b) the relaxed voltage runs
% along the top, so the inset stands under it, with the label between them.
% Where the inset stands above the traces, the upper limit rises by yStep of the vertical range
% at a time until no sample of either trace lies under the inset, its tick labels and its axis
% label included (samples_under_box). The tick labels follow the fonts of the machine, so an
% inset that still covers a sample raises a warning and the script goes on and writes the figure.
% Every graphics object of the cell is made in fig: the calls before the first drawnow act on the
% figure just made, and the inset axes after it name fig as their parent.
% The cell changes root defaults: new figures are invisible, and new axes start at the font
% size set below. The figure is drawn invisible whatever cfg.show_figures says, so that the window
% of a display smaller than the figure cannot clamp it before its layout is measured and the PDF
% is written. The export cell puts both defaults back, and so does the catch block of this cell
% when a statement of it fails.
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
    set(0, 'DefaultAxesFontSize', 18);

    % The GITT steps to display, all of the discharge sequence: one near each end of the SOC
    % range and one near its middle. Step indices are 1-based in run order, as replay_gitt_step
    % numbers them.
    steps = [67 31 2];

    tailPulse = 100;                    % s of relaxation kept in the pulse zoom
    marginV   = 0.05;                   % fraction of span added to the voltage zoom
    % Where the inset and the RMSE label stand in each panel, relative to the panel.
    insetAbove = [true false true];
    insetPos   = {[0.42 0.50 0.54 0.38], [0.42 0.23 0.54 0.38], [0.42 0.50 0.54 0.38]};
    rmsePos    = {[0.97 0.10], [0.97 0.80], [0.97 0.10]};   % right-aligned, normalized

    % The step by which the upper limit of a panel rises, as a fraction of its range.
    yStep = 0.04;

    % palette: colours of Okabe-Ito (colour-blind safe)
    black    = [0.000 0.000 0.000];
    vermil   = [0.835 0.369 0.000];

    colReal = black;                    % measured
    colSim  = vermil;

    letters = 'a':'z';

    S = Sall(steps);

    % Units are set to pixels at the call, so that the size set below is read in pixels whatever
    % the default units of figures are.
    fig = figure('Color','w');
    set(gcf, 'Units','pixels', 'Position', [100 500 1400 340]);
    tiledlayout(1, 24, 'TileSpacing','compact', 'Padding','compact');

    axTop = gobjects(1, numel(steps));
    hTr   = gobjects(numel(steps), 2);  % the traces of each panel
    hL    = gobjects(1, 2);             % the traces the legend names

    for c = 1:numel(steps)
        s  = S(c);
        tv = s.t;                                    % seconds from pulse onset
        tm = tv/60;                                  % minutes from pulse onset

        axTop(c) = nexttile([1 8]); hold on; grid on; box on
        h1 = plot(tm, s.v,     '-',  'Color',colReal, 'LineWidth',1.8);
        h2 = plot(tm, s.v_sim, '--', 'Color',colSim,  'LineWidth',1.8);
        hTr(c, :) = [h1 h2];

        xlim([0, tm(end)]);
        ylim(voltage_range(s, true(size(tv)), marginV));
        xlabel('Time from pulse onset [min]');
        if c == 1, ylabel('Voltage [V]'); end
        title(sprintf('(%c) SOC = %.1f%%', letters(c), 100*s.soc0), ...
              'FontWeight','normal', 'Interpreter','tex');

        text(rmsePos{c}(1), rmsePos{c}(2), sprintf('RMSE = %.2f mV', 1e3*s.rmse_time), 'Units','normalized', ...
             'HorizontalAlignment','right', 'FontSize',14);

        if c == 1, hL(1:2) = [h1 h2]; end
    end

    lgd = legend(hL, {'measured voltage','simulated voltage'}, ...
                 'Orientation','horizontal', 'NumColumns',2, 'FontSize',14);
    lgd.Layout.Tile = 'north';

    drawnow;    % let the layout settle before placing the insets

    for c = 1:numel(steps)
        s  = S(c);
        tv = s.t;
        nP = pulse_end(s);
        xl = [0, tv(nP) + tailPulse];
        m  = tv >= xl(1) & tv <= xl(2);

        ap = axTop(c).Position;
        fp = insetPos{c};
        axIn = axes(fig, 'Position',[ap(1)+fp(1)*ap(3), ap(2)+fp(2)*ap(4), fp(3)*ap(3), fp(4)*ap(4)], ...
                    'Color','w');
        hold(axIn,'on'); grid(axIn,'on'); box(axIn,'on');

        plot(axIn, tv, s.v,     '-',  'Color',colReal, 'LineWidth',1.5);
        plot(axIn, tv, s.v_sim, '--', 'Color',colSim,  'LineWidth',1.5);

        xlim(axIn, xl);
        ylim(axIn, voltage_range(s, m, marginV));
        set(axIn, 'FontSize',12);
        xlabel(axIn, 'Time [s]', 'FontSize',12);

        drawnow;
        if insetAbove(c)
            yl = ylim(axTop(c));
            dy = yStep*diff(yl);
            for pass = 1:60
                if samples_under_box(axTop(c), axIn, hTr(c, :)) == 0, break, end
                yl(2) = yl(2) + dy;
                ylim(axTop(c), yl);
                drawnow;
            end
        end
        nUnder = samples_under_box(axTop(c), axIn, hTr(c, :));
        if nUnder > 0
            warning('fig_time_sim_res_cell1:insetOverTrace', ...
                    'panel (%c): the inset covers %d samples of the traces', letters(c), nUnder);
        end
    end
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% export
% The figure is written with vector content: the figure holds enough vertices that the automatic
% content type can embed a raster image instead. MATLAB's note that vector content can take long
% to create is switched off for this one call and switched back afterwards. The root defaults
% that the draw cell changed are put back, and then those of the session; they are put back as
% well when the export fails.
try
    if ~isfolder(cfg.figures_dir)
        mkdir(cfg.figures_dir);
    end
    vectorNote = warning('off', 'MATLAB:print:ContentTypeImageSuggested');
    exportgraphics(fig, fullfile(cfg.figures_dir, 'time_sim_res_cell1.pdf'), ...
        'Resolution', 300, 'ContentType', 'vector');
    warning(vectorNote);
    if cfg.show_figures
        fig.Visible = 'on';
    end
catch err
    if exist('vectorNote', 'var'), warning(vectorNote); end
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end
if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
if exist('plot_state', 'var'), delete(plot_state); end
