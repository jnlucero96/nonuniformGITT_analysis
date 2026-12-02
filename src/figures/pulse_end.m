function n = pulse_end(s)
%PULSE_END Index of the last sample of a replayed GITT step at which current flows.
%
%   N = PULSE_END(S)
%
%   S  struct, one element, with the field
%        I  measured current [A] (positive on discharge), column over the samples
%   N  index of the last sample at which current flows, which ends the pulse

n = find(abs(s.I) > 1e-6, 1, 'last');
if isempty(n), n = 1; end
end
