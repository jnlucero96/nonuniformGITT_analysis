function w = trapz_weights(dtv)
%TRAPZ_WEIGHTS Trapezoid quadrature weights for a non-uniform sample grid.
%   W = TRAPZ_WEIGHTS(DTV)
%
%   DTV  the N-1 intervals of the grid, s
%   W    N x 1, normalised

    dtv = dtv(:);
    if isempty(dtv)
        error('trapz_weights:emptyIntervals', ...
              ['DTV is empty, so the grid has fewer than two samples and ' ...
               'there is no interval to integrate over. A single-sample ' ...
               'segment cannot carry a time-weighted cost.']);
    end
    if any(~isfinite(dtv)) || any(dtv <= 0)
        error('trapz_weights:nonPositiveInterval', ...
              ['DTV must be finite and strictly positive; got min %g. ' ...
               'Timestamps must be strictly increasing -- a repeated or ' ...
               'out-of-order sample would give a zero or negative weight and ' ...
               'silently drop or negate part of the segment.'], min(dtv));
    end

    n = numel(dtv) + 1;
    w = zeros(n, 1);
    w(1)       = dtv(1) / 2;
    w(2:n-1)   = (dtv(1:end-1) + dtv(2:end)) / 2;
    w(n)       = dtv(end) / 2;

    w = w / sum(dtv);      % the raw weights sum to sum(dtv); after the division sum(w) == 1
end
