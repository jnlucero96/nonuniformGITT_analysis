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
% Input: the processed file of the C/50 discharge test. The pseudo-OCV curve and its time are the
% whole test: pseudo_ocv_dis_C50 is the terminal voltage [V] and time_dis_C50 the test time [s].
try
    cell1Channel = 2;
    T = load_test(cfg, cell1Channel, 'discharge_C50');
    pseudo_ocv_dis_C50 = T.v;
    time_dis_C50 = T.time;
catch err
    if exist('restoreDefaults', 'var'), delete(restoreDefaults); end
    if exist('plot_state', 'var'), delete(plot_state); end
    rethrow(err);
end

%% draw
% soc_step_from_energy receives the whole constant-current profile, slices the SOC window itself
% and evaluates the C-rate from the current and the nominal capacity, so the window is passed in
% percent and one call is made per value of alpha.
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

    t_prof = time_dis_C50;
    v_prof = pseudo_ocv_dis_C50;
    % The profile current is a constant, the set current of the C/50 test of a cell of the
    % capacity the protocol assumes. The C-rate of the profile is this current over the nominal
    % capacity, so the steps come out as fractions of the nominal capacity. The constant current,
    % the reference line below with its label, and the alpha that the fprintf of each panel prints
    % for that line assume that capacity and do not follow cfg.nominal_capacity_Ah.
    i_prof = 0.06*ones(size(t_prof));
    Q_nom = cfg.nominal_capacity_Ah;         % Ah, nominal capacity

    alpha = cfg.alpha;                       % retained fraction of the signal energy

    win(1).name = '0-4% SOC';            win(1).lim = [0   4];    % in percent
    win(2).name = '98-100% SOC';         win(2).lim = [98 100];
    letters = {'a','b'};
    % horizontal reference: {value, label, label vertical alignment}. One line per SOC window, at
    % the SOC interval the protocol adopts there.
    win(1).lines = { 0.5, '0.5%', 'top' };
    win(2).lines = { 0.5, '0.5%', 'top' };
    colDis = '#1171be';

    fig = figure('Color','w');
    set(gcf, 'Position', [100 500 700 420]);
    tl = tiledlayout(1, 2, 'TileSpacing','compact', 'Padding','compact');

    for w = 1:2
        % one call per alpha: the function takes a scalar target fraction
        dSOC = arrayfun(@(a) soc_step_from_energy(t_prof, v_prof, i_prof, ...
                                                  win(w).lim, a, Q_nom), alpha);

        nexttile; hold on; grid on; box on
        plot(alpha*100, dSOC*100, '-', 'Color',colDis, 'LineWidth',2.5);
        for j = 1:size(win(w).lines, 1)
            yline(win(w).lines{j,1}, 'k--', win(w).lines{j,2}, 'LineWidth',2, ...
                'LabelHorizontalAlignment','left', ...
                'LabelVerticalAlignment',win(w).lines{j,3}, 'FontSize',14);
        end
        xlabel('Retained energy \alpha [%]');
        if w == 1, ylabel('Required SOC interval \DeltaSOC_\alpha [%]', 'Interpreter','tex'); end
        title(['(' letters{w} ') ' win(w).name], 'FontWeight','normal', 'Interpreter','none');

        for j = 1:size(win(w).lines, 1)
            step = win(w).lines{j,1};
            [d_uniq, ia] = unique(dSOC*100, 'stable');
            a_at_step = interp1(d_uniq, alpha(ia)*100, step, 'linear');
            fprintf('%s: a %.1f%% step corresponds to alpha = %.1f%%\n', ...
                win(w).name, step, a_at_step);
        end
    end

    linkaxes(findall(tl,'Type','axes'), 'y');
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
    exportgraphics(fig, fullfile(cfg.figures_dir, 'freq_anal.pdf'), 'Resolution', 300);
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
