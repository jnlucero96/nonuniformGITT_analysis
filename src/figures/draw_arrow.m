function draw_arrow(ax, x, y, col, lw)
%DRAW_ARROW A polyline with a filled head at its end, in the axes AX.
%
%   DRAW_ARROW(AX, X, Y, COL, LW)
%
%   AX    axes
%   X, Y  points of the polyline, in the data units of AX (points, for the overlay axes)
%   COL   colour
%   LW    line width

L = 3.2; hw = 1.6;                               % head length and half-width [pt]
d = [x(end) - x(end-1), y(end) - y(end-1)]; d = d/norm(d);
tip = [x(end), y(end)]; base = tip - L*d; nrm = [-d(2), d(1)];
plot(ax, [x(1:end-1), base(1)], [y(1:end-1), base(2)], '-', 'Color', col, 'LineWidth', lw);
patch(ax, [tip(1), base(1) + hw*nrm(1), base(1) - hw*nrm(1)], ...
          [tip(2), base(2) + hw*nrm(2), base(2) - hw*nrm(2)], col, 'EdgeColor', 'none');
end
