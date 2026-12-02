function fig = appendix_differences_figure(cfg)
%APPENDIX_DIFFERENCES_FIGURE The figure appendix_differences_r0: what changes, in stacked panels.
%
%   FIG = APPENDIX_DIFFERENCES_FIGURE(CFG)
%
%   CFG  struct with the field CFG.RESULTS_DIR, the absolute path of the results folder
%   FIG  handle of the figure appendix_differences_r0, with a fixed size in pixels

    fsLeg = 14;                        % the only font allowed to be smaller than the root default
    lw    = 1.5;

    % Okabe-Ito palette of the polarization panels (c) and (d)
    blue   = [0.000 0.447 0.698];
    vermil = [0.835 0.369 0.000];
    green  = [0.000 0.620 0.451];
    purple = [0.800 0.475 0.655];
    colBD  = {blue, green, purple, vermil};
    mkBD   = {'o', '^', 'o', '^'};
    namesR   = {'R_1, GITT ch.',    'R_2, GITT ch.',    'R_1, GITT disch.',    'R_2, GITT disch.'};
    namesTau = {'\tau_1, GITT ch.', '\tau_2, GITT ch.', '\tau_1, GITT disch.', '\tau_2, GITT disch.'};
    colDis = '#dd5400';                % the discharge GITT OCV of the OCV figure
    grey   = [0.5 0.5 0.5];
    % Ohmic resistance: the colour names the direction and the marker names the edge of the
    % current step, the rising edge being the start of a pulse
    colsR0  = [0.9290 0.6940 0.1250; 0.4940 0.1840 0.5560;
               0.3370 0.7060 0.9140; 0.0000 0.4470 0.6980];
    stysR0  = {'<-', '^-', '<-', '^-'};
    namesR0 = {'GITT disch., rising edge', 'GITT disch., falling edge', ...
               'GITT ch., rising edge',    'GITT ch., falling edge'};

    O1 = load(result_file(cfg, 2, 'OCV'));                            % Cell 1
    G1 = load(result_file(cfg, 2, 'parameters'));
    O2 = load(result_file(cfg, 1, 'OCV'));                            % Cell 2

    H = ocv_hysteresis(O1.SOC_samples_ch, O1.OCV_samples_ch, ...
                       O1.SOC_samples_dis, O1.OCV_samples_dis);

    % The ohmic resistance of the falling edges leaves out the last one: it is the end of the
    % constant-voltage hold and not of a pulse.
    socR0 = {100*G1.SOC_R0_dis_pulses, 100*G1.SOC_R0_dis_relax(1:end-1), ...
             100*G1.SOC_R0_ch_pulses,  100*G1.SOC_R0_ch_relax(1:end-1)};
    valR0 = {1e3*G1.R0_dis_pulses, 1e3*G1.R0_dis_relax(1:end-1), ...
             1e3*G1.R0_ch_pulses,  1e3*G1.R0_ch_relax(1:end-1)};

    keep_ch  = 1:(numel(G1.SOC_RC_double_ch_joint)  - 1);             % the final step dropped
    keep_dis = 1:(numel(G1.SOC_RC_double_dis_joint) - 1);
    soc_ch  = 100*G1.SOC_RC_double_ch_joint(keep_ch);
    soc_dis = 100*G1.SOC_RC_double_dis_joint(keep_dis);
    brSoc   = {soc_ch, soc_ch, soc_dis, soc_dis};
    res = { G1.R1_double_ch_joint(keep_ch),     G1.R2_double_ch_joint(keep_ch), ...
            G1.R1_double_dis_joint(keep_dis),   G1.R2_double_dis_joint(keep_dis) };
    tau = { G1.tau1_double_ch_joint(keep_ch),   G1.tau2_double_ch_joint(keep_ch), ...
            G1.tau1_double_dis_joint(keep_dis), G1.tau2_double_dis_joint(keep_dis) };

    runs  = coarse_grid_runs(O2.SOC_samples_dis, O2.OCV_samples_dis);
    T     = transplanted_grid(O1.SOC_samples_dis, O2.SOC_samples_dis, O2.OCV_samples_dis, runs(1).idx);
    shown = 1:(runs(1).idx(end) + 1);

    % 'Units','pixels' is set explicitly: under inch units the pixel values
    % below would be read as inches. Panels of equal height.
    fig = figure('Color','w', 'Visible','off');
    set(fig, 'Units','pixels', 'Position', [100 100 700 1400]);
    tiledlayout(fig, 20, 1, 'TileSpacing','compact', 'Padding','compact');

    axA = nexttile(1, [4 1]); hold on; grid on; box on
    yline(axA, 0, '-', 'Color', grey, 'LineWidth', 1);
    plot(axA, 100*H.soc, H.mV, '-o', 'Color', [0 0 0], 'LineWidth', lw, ...
         'MarkerSize', 3, 'MarkerFaceColor', 'w');
    xlim(axA, [0 100]);
    xlabel(axA, 'SOC [%]', 'Interpreter','tex'); ylabel(axA, 'chg - dchg OCV [mV]', 'Interpreter','tex');
    title(axA, '(a) GITT OCV hysteresis', 'FontWeight','normal', 'Interpreter','tex');

    % Linear, in milliohm: with no inset to enlarge a band, a logarithmic axis would spend its
    % lower decades on nothing.
    axR0 = nexttile(5, [4 1]); hold on; grid on; box on
    hR0 = gobjects(1, 4);
    for k = 1:4
        hR0(k) = plot(axR0, socR0{k}, valR0{k}, stysR0{k}, 'Color', colsR0(k,:), ...
                      'MarkerSize', 6, 'LineWidth', lw);
    end
    xlim(axR0, [0 100]); ylim(axR0, [30 105]);
    xlabel(axR0, 'SOC [%]', 'Interpreter','tex'); ylabel(axR0, 'R_0 [m\Omega]', 'Interpreter','tex');
    title(axR0, '(b) Ohmic resistance R_0', 'FontWeight','normal', 'Interpreter','tex');
    legend(axR0, hR0, namesR0, 'NumColumns', 2, 'FontSize', fsLeg, 'Location', 'north', 'Box', 'on', ...
           'Interpreter','tex');

    axB = nexttile(9, [4 1]); hold on; grid on; box on
    hB = gobjects(1, 4);
    for k = 1:4
        hB(k) = plot(axB, brSoc{k}, res{k}, mkBD{k}, 'Color', colBD{k}, ...
                     'MarkerSize', 5, 'LineWidth', lw);
    end
    set(axB, 'YScale','log');
    xlim(axB, [0 100]); ylim(axB, [1e-2 2e1]);
    xlabel(axB, 'SOC [%]', 'Interpreter','tex'); ylabel(axB, 'R_i [\Omega]', 'Interpreter','tex');
    title(axB, '(c) polarization resistances R_1, R_2', 'FontWeight','normal', 'Interpreter','tex');
    % A branch is one name in both directions; the labels stand clear of the series.
    branch_tags(axB, 14, [0.019 0.75], {'R_1','R_2'});
    legend(axB, hB, namesR, 'FontSize', fsLeg, 'NumColumns', 2, 'Location', 'north', 'Box', 'on', ...
           'Interpreter','tex');

    axC = nexttile(13, [4 1]); hold on; grid on; box on
    hC = gobjects(1, 4);
    for k = 1:4
        hC(k) = plot(axC, brSoc{k}, tau{k}, mkBD{k}, 'Color', colBD{k}, ...
                     'MarkerSize', 5, 'LineWidth', lw);
    end
    set(axC, 'YScale','log');
    xlim(axC, [0 100]); ylim(axC, [1e0 1e4]);
    xlabel(axC, 'SOC [%]', 'Interpreter','tex'); ylabel(axC, '\tau_i [s]', 'Interpreter','tex');
    title(axC, '(d) time constants \tau_1, \tau_2', 'FontWeight','normal', 'Interpreter','tex');
    branch_tags(axC, 14, [8 1000], {'\tau_1','\tau_2'});
    % Its place is set below, once the layout has settled.
    lgdC = legend(axC, hC, namesTau, 'FontSize', fsLeg, 'NumColumns', 2, 'Location', 'north', 'Box', 'on', ...
                  'Interpreter','tex');

    axD = nexttile(17, [4 1]); hold on; grid on; box on
    hD = gobjects(1, 2);
    hD(1) = plot(axD, 100*O2.SOC_samples_dis(shown), O2.OCV_samples_dis(shown), '-o', ...
                 'Color', colDis, 'LineWidth', lw, 'MarkerSize', 4, 'MarkerFaceColor', 'w');
    hD(2) = plot(axD, 100*T.soc, T.ocv, '--s', 'Color', [0 0 0], 'LineWidth', 1.2, 'MarkerSize', 7);
    yBar  = [T.run_ocv(T.i_max), T.run_ocv(T.i_max) + T.err(T.i_max)];
    plot(axD, 100*T.err_soc*[1 1], yBar, '-', 'Color', blue, 'LineWidth', 2.5, 'Tag', 'miss_bar');
    text(axD, 100*T.err_soc - 0.03, max(yBar) + 0.004, sprintf('%.1f mV', T.err_mV), ...
         'HorizontalAlignment','right', 'VerticalAlignment','bottom', 'Color', blue, ...
         'FontSize', fsLeg, 'Interpreter','tex', 'Tag', 'miss_label');
    xlim(axD, [97.5 100]); ylim(axD, [3.32 3.62]);
    xlabel(axD, 'SOC [%]', 'Interpreter','tex'); ylabel(axD, 'OCV [V]', 'Interpreter','tex');
    title(axD, '(e) top of the discharge GITT OCV', 'FontWeight','normal', 'Interpreter','tex');
    legend(axD, hD, {'Cell 2, 0.2 % SOC interval', 'Cell 1''s SOC positions on that curve'}, ...
           'FontSize', fsLeg, 'Location', 'northwest', 'Box', 'on', 'Interpreter','tex', 'Tag', 'legend_e');
    set(axD, 'Tag', 'panel_e');

    drawnow;    % let the layout settle before reading the tile position

    % The legend of (d) is centred between the band of the larger time constants above and the
    % band of the smaller ones below, over the SOC range the legend spans.
    cp = axC.Position;
    lgdC.Position(2) = cp(2) + 0.64*cp(4) - 0.5*lgdC.Position(4);
end

function branch_tags(ax, x, y, labels)
%BRANCH_TAGS Name each branch at a place given by the caller.
%
%   BRANCH_TAGS(AX, X, Y, LABELS)
%
%   AX      axes
%   X       abscissa of the labels
%   Y       Y(b): ordinate of the label of branch b
%   LABELS  LABELS{b}: TeX string naming branch b

    for b = 1:numel(labels)
        text(ax, x, y(b), labels{b}, 'Interpreter','tex', 'FontSize',16, ...
             'FontWeight','bold', 'VerticalAlignment','middle');
    end
end
