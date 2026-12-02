function [pulse_seg, relax_seg] = gitt_segments(I)
%GITT_SEGMENTS Pulses and Relaxations of one GITT test, found from its current.
%   [PULSE_SEG, RELAX_SEG] = GITT_SEGMENTS(I)
%
%   I          real numeric column vector, A; the current of one GITT test, cut
%              so that it starts on the last sample before its first Relaxation
%              and ends on the last sample of its last Relaxation
%   PULSE_SEG  one row [first, last] per Pulse, a maximal stretch of samples
%              with a non-zero current
%   RELAX_SEG  one row [first, last] per Relaxation, a maximal stretch of
%              samples with a current of zero; one row more than PULSE_SEG
%
%   In a row, last is the index of the last sample of the stretch and first is
%   the index of the sample before its first sample.

    if ~(isnumeric(I) && isreal(I) && iscolumn(I) && ~isempty(I) && all(isfinite(I)))
        error('gitt_segments:badInput', ...
              'I must be a non-empty, finite, real, numeric column vector.');
    end

    % A test starts on the last sample before its first rest, so that rest begins
    % right after the first sample.
    firstRest = find(I == 0, 1);
    if ~isempty(firstRest) && firstRest ~= 2
        error('gitt_segments:leadIn', ...
              ['The first rest of I begins at sample %d, not at sample 2. A GITT test ' ...
               'must start on the last sample before its first rest.'], firstRest);
    end
    if I(end) ~= 0
        error('gitt_segments:endsInPulse', ...
              ['The last sample of I carries a current of %g A. A GITT test must end ' ...
               'on the last sample of a rest.'], I(end));
    end

    pulse_seg = stretches(I ~= 0);
    pulse_seg(1, :) = [];     % the first stretch holds the first sample, which is no Pulse
    relax_seg = stretches(I == 0);
end

function seg = stretches(mask)
% Rows [first, last] of the maximal stretches of true entries of a column mask, with
% last the index of the last entry of a stretch and first the index of the entry before
% its first.
    edges = diff([false; mask; false]);
    seg = [find(edges == 1) - 1, find(edges == -1) - 1];
end
