function yl = voltage_range(s, mask, margin)
%VOLTAGE_RANGE Vertical limits that hold the measured and the simulated voltage of a GITT step.
%
%   YL = VOLTAGE_RANGE(S, MASK, MARGIN)
%
%   S       struct, one element, with the fields
%             v      measured voltage [V], column over the samples
%             v_sim  simulated terminal voltage [V], column over the samples
%   MASK    logical over the samples of S
%   MARGIN  fraction of the span
%   YL      [low high] in V: the range of S.v and S.v_sim over the samples that MASK selects,
%           widened at each end by MARGIN

v = [s.v; s.v_sim];
m = [mask(:); mask(:)];
lo = min(v(m)); hi = max(v(m));
if hi == lo, hi = lo + 1e-3; end
yl = [lo, hi] + margin*(hi - lo)*[-1, 1];
end
