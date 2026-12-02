function ax2 = add_zoom(ax1, x, y, xr, in_rel, tanX, halfWin, span)
%ADD_ZOOM Rectangle on the main axes, inset with the zoomed trace, and tangents.
%
%   AX2 = ADD_ZOOM(AX1, X, Y, XR, IN_REL, TANX, HALFWIN, SPAN)
%
%   AX1       main axes
%   X, Y      the trace, in the data units of AX1; X in hours, Y in volts
%   XR        [x1 x2], the zoomed range in the units of X
%   IN_REL    [left bottom width height] of the inset as fractions of AX1.Position
%   TANX      abscissae of the tangents, in the units of X
%   HALFWIN   half-width of the local linear fit behind each slope, units of X
%   SPAN      length of each tangent as a fraction of the zoomed range
%   AX2       new inset axes with the zoomed range

x1 = xr(1);  x2 = xr(2);
m  = (x >= x1) & (x <= x2);

yl  = [min(y(m)) max(y(m))];
pad = 0.08*max(eps, diff(yl));
ylz = yl + [-pad pad];

rectangle(ax1, 'Position',[x1 ylz(1) (x2-x1) (ylz(2)-ylz(1))], ...
          'EdgeColor','k', 'LineWidth',1.5);

ap     = ax1.Position;
in_abs = [ap(1)+in_rel(1)*ap(3), ap(2)+in_rel(2)*ap(4), ...
          in_rel(3)*ap(3),       in_rel(4)*ap(4)];

ax2 = axes('Units','normalized', 'Position',in_abs);
hold(ax2,'on'); box(ax2,'on'); grid(ax2,'on');
plot(ax2, x, y, 'LineWidth',2.0);
xlim(ax2, [x1 x2]);
ylim(ax2, ylz);
set(ax2, 'FontSize',12);

% tangents, drawn after the limits so that they do not rescale the inset
dx = 0.5*span*(x2 - x1);
for t = 1:numel(tanX)
    add_tangent(ax2, x, y, tanX(t), halfWin, dx);
end
end
