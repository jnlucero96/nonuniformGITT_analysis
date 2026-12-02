function [n, box] = samples_under_box(ax, cover, lines)
%SAMPLES_UNDER_BOX How many plotted samples of an axes lie under something drawn over it.
%
%   N = SAMPLES_UNDER_BOX(AX, COVER)
%   N = SAMPLES_UNDER_BOX(AX, COVER, LINES)
%   [N, BOX] = SAMPLES_UNDER_BOX(...)
%
%   AX     axes
%   COVER  the rectangle of the figure that something else occupies: an inset, a legend, a label;
%          one of
%            a 1 x 4 vector  [left bottom width height], in the units and the frame of
%                            AX.Position (the figure, in normalized units, for an axes created
%                            with the defaults)
%            an axes         its plot box grown by its TightInset
%            a legend        its Position
%            a text          its Extent, taken in the axes that holds the text
%   LINES  Line objects of AX
%   N      count of the samples of the Line objects of AX drawn inside COVER; a sample is one
%          (XData, YData) pair
%   BOX    the rectangle COVER was reduced to, in the units of AX.Position

    if nargin < 3
        lines = findobj(ax.Children, 'flat', 'Type', 'line');
    end
    if strcmp(ax.XDir, 'reverse') || strcmp(ax.YDir, 'reverse')
        error('samples_under_box:reversed', 'An axis of AX runs in reverse.');
    end
    box = cover_box(ax, cover);

    pos = ax.Position;
    b   = [(box(1) - pos(1))/pos(3), (box(2) - pos(2))/pos(4), box(3)/pos(3), box(4)/pos(4)];
    fx  = scale_of(ax.XScale);
    fy  = scale_of(ax.YScale);
    xl  = fx(ax.XLim);
    yl  = fy(ax.YLim);

    n   = 0;
    for h = reshape(lines, 1, [])
        xd = double(h.XData(:));
        yd = double(h.YData(:));
        x  = (fx(xd) - xl(1))/diff(xl);       % place in the plot box, 0 to 1
        y  = (fy(yd) - yl(1))/diff(yl);
        in = x >= 0 & x <= 1 & y >= 0 & y <= 1 & ...
             x >= b(1) & x <= b(1) + b(3) & y >= b(2) & y <= b(2) + b(4);
        n = n + nnz(in);
    end
end

function box = cover_box(ax, c)
%COVER_BOX The rectangle of the figure that a cover occupies, in the units of AX.Position.
    if isnumeric(c) && numel(c) == 4
        box = reshape(double(c), 1, 4);
    elseif isscalar(c) && isgraphics(c, 'axes')
        same_units(ax, c);
        ti  = c.TightInset;
        box = c.Position + [-ti(1), -ti(2), ti(1) + ti(3), ti(2) + ti(4)];
    elseif isscalar(c) && isgraphics(c, 'legend')
        same_units(ax, c);
        box = c.Position;
    elseif isscalar(c) && isgraphics(c, 'text')
        u = c.Units;
        c.Units = 'normalized';               % of the plot box of the axes that holds it
        e = c.Extent;
        c.Units = u;
        p   = c.Parent.Position;
        box = [p(1) + e(1)*p(3), p(2) + e(2)*p(4), e(3)*p(3), e(4)*p(4)];
    else
        error('samples_under_box:cover', ...
              'COVER must be a 1 x 4 box, an axes, a legend or a text.');
    end
end

function same_units(ax, c)
    if ~strcmp(ax.Units, c.Units)
        error('samples_under_box:units', ...
              'AX is placed in %s and the cover in %s.', ax.Units, c.Units);
    end
end

function f = scale_of(scale)
%SCALE_OF The coordinate an axis draws linearly.
    if strcmp(scale, 'log')
        f = @(v) log10(max(v, 0)./(v > 0));
    else
        f = @(v) v;
    end
end
