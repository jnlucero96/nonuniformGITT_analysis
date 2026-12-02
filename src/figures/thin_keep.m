function keep = thin_keep(x, y, tol)
%THIN_KEEP The samples to draw so that the drawn polyline stays within a bound of the data.
%
%   KEEP = THIN_KEEP(X, Y, TOL)
%
%   X, Y  the samples; X is the coordinate the axes draws linearly, log10(t) on a logarithmic axis
%   TOL   bound on the miss of a sample by the polyline through the kept samples
%   KEEP  logical over the samples (X, Y), the samples to draw

x = x(:); y = y(:); n = numel(x);
keep = false(n, 1); keep(1:50:n) = true; keep([1 n]) = true;
for pass = 1:60
    miss = abs(interp1(x(keep), y(keep), x) - y) > tol;
    if ~any(miss)
        return
    end
    keep(miss) = true;
end
error('thin_keep:notReached', 'thinning did not reach %g in %d passes', tol, pass);
end
