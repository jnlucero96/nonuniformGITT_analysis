function n = strokes_under_box(ax, cover, lines)
%STROKES_UNDER_BOX How many strokes of the lines of an axes pass under something drawn over it.
%
%   N = STROKES_UNDER_BOX(AX, COVER, LINES)
%
%   AX     axes
%   COVER  1 x 4 box [left bottom width height] in the units and the frame of AX.Position, an
%          axes, a legend or a text
%   LINES  Line objects of AX
%   N      count of the strokes of LINES that pass under COVER; a stroke is the straight piece a
%          line draws between two consecutive samples

    if ~strcmp(ax.XScale, 'linear') || ~strcmp(ax.YScale, 'linear')
        error('strokes_under_box:scale', 'An axis of AX is not linear.');
    end
    [~, box] = samples_under_box(ax, cover, lines);

    % The cover in the plot box, 0 to 1 both ways, as [left bottom right top],
    % and the part of it over the plot box, where strokes are drawn.
    pos = ax.Position;
    b   = [(box(1) - pos(1))/pos(3), (box(2) - pos(2))/pos(4)];
    b   = [b, b(1) + box(3)/pos(3), b(2) + box(4)/pos(4)];
    r   = [max(b(1), 0), max(b(2), 0), min(b(3), 1), min(b(4), 1)];

    n   = 0;
    if r(1) > r(3) || r(2) > r(4)
        return
    end
    xl = ax.XLim;
    yl = ax.YLim;
    for h = reshape(lines, 1, [])
        if strcmp(h.LineStyle, 'none')
            continue
        end
        x = (double(h.XData(:)) - xl(1))/diff(xl);
        y = (double(h.YData(:)) - yl(1))/diff(yl);
        k = find(isfinite(x(1:end-1)) & isfinite(y(1:end-1)) & isfinite(x(2:end)) & isfinite(y(2:end)));
        n = n + nnz(strokes_meet(x(k), y(k), x(k+1), y(k+1), r));
    end
end

function m = strokes_meet(x0, y0, x1, y1, r)
%STROKES_MEET Which strokes from (x0, y0) to (x1, y1) meet the rectangle R, edges included.
%
%   R  [left bottom right top]
    dx = x1 - x0;
    dy = y1 - y0;
    t0 = zeros(size(x0));
    t1 = ones(size(x0));
    m  = true(size(x0));
    p  = {-dx, dx, -dy, dy};
    q  = {x0 - r(1), r(3) - x0, y0 - r(2), r(4) - y0};
    for i = 1:4
        par = p{i} == 0;                     % parallel to this edge of R
        m(par & q{i} < 0) = false;           % and outside it
        t = q{i}./p{i};
        enter = ~par & p{i} < 0;
        leave = ~par & p{i} > 0;
        t0(enter) = max(t0(enter), t(enter));
        t1(leave) = min(t1(leave), t(leave));
    end
    m = m & t0 <= t1;
end
