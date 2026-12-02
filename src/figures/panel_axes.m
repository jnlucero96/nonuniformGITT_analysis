function ax = panel_axes(fig, pos, fsTick, varargin)
%PANEL_AXES An axes of the method overview figure at an exact print position.
%
%   AX = PANEL_AXES(FIG, POS, FSTICK)
%   AX = PANEL_AXES(FIG, POS, FSTICK, NAME, VALUE, ...)
%
%   FIG          figure
%   POS          [left bottom width height], in points
%   FSTICK       font size of the tick labels, pt: [x y] for the rulers, or one value for both
%   NAME, VALUE  name-value pairs
%   AX           axes created in FIG

ax = axes(fig, 'Units', 'points', 'Position', pos, 'FontSize', fsTick(end), ...
          'FontName', 'Helvetica', 'TickLabelInterpreter', 'latex', ...
          'TickDir', 'out', 'Box', 'off', ...
          'XGrid', 'off', 'YGrid', 'off', 'XMinorTick', 'off', 'YMinorTick', 'off', ...
          'LineWidth', 0.5, 'Color', 'none', 'NextPlot', 'add', varargin{:});
set(ax, 'XMinorTick', 'off', 'YMinorTick', 'off', 'TickLength', [2.5 2.5]/max(pos(3:4)));
ax.XAxis.FontSize = fsTick(1);
ax.YAxis.FontSize = fsTick(end);
end
