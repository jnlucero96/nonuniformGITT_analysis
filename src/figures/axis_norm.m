function [xn, yn] = axis_norm(ax, x, y)
%AXIS_NORM Convert axes data coordinates to figure-normalized coordinates.
%
%   [XN, YN] = AXIS_NORM(AX, X, Y)
%
%   AX      axes
%   X, Y    scalars or arrays of matching size, in the data units of AX
%   XN, YN  normalized-to-figure coordinates

    axpos = ax.Position;
    xl = xlim(ax);
    yl = ylim(ax);
    xn = axpos(1) + (x - xl(1)) / (xl(2) - xl(1)) * axpos(3);
    yn = axpos(2) + (y - yl(1)) / (yl(2) - yl(1)) * axpos(4);
end
