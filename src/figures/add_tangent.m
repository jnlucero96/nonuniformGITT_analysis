function add_tangent(ax, x, y, x0, halfWin, dx)
%ADD_TANGENT Indicative tangent to a measured curve at x0, with the point of contact marked.
%
%   ADD_TANGENT(AX, X, Y, X0, HALFWIN, DX)
%
%   AX       axes
%   X, Y     the curve; X in hours, Y in volts
%   X0       abscissa of the point of contact, in the units of X
%   HALFWIN  half-width of the window of the local linear fit, in the units of X
%   DX       half-length of the segment, in the units of X

k = abs(x - x0) <= halfWin;
if sum(k) < 2, return; end

y0    = interp1(x, y, x0);
p     = polyfit(x(k), y(k), 1);
slope = p(1);                            % V per unit of x

xs = x0 + [-dx dx];
ys = y0 + slope*(xs - x0);

plot(ax, xs, ys, '--', 'Color','k', 'LineWidth',1.5);
plot(ax, x0, y0, 'rx', 'LineWidth',2, 'MarkerSize',10);

text(ax, x0, y0, sprintf('  %.3g V/h', slope), 'FontSize',12, ...
     'VerticalAlignment','bottom', 'HorizontalAlignment','left');
end
