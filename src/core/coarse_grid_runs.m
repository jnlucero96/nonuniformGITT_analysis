function [R, kept] = coarse_grid_runs(soc, ocv)
%COARSE_GRID_RUNS What a uniform coarse grid would keep of a graded GITT sequence, and miss.
%   [R, KEPT] = COARSE_GRID_RUNS(SOC, OCV)
%
%   SOC   vector, fraction; the SOC of the OCV samples of one GITT sequence, in
%         run order
%   OCV   vector, volts; the OCV samples of that sequence, in run order
%   R     struct array with one element per run, in run order:
%     idx        the samples of the run, as indices into SOC (row)
%     keep       those the coarse grid keeps (row)
%     i_max      the omitted sample where abs(err) is largest, err being, at
%                each omitted sample, the linear interpolant through the kept
%                samples minus the measured OCV [V]
%     from_soc   the SOC of the first sample of the run
%     err_mV     err at i_max, in millivolts, with its sign
%   KEPT  a row of indices into SOC: every sample outside the runs, and R.keep

    if ~(isvector(soc) && isvector(ocv) && numel(soc) == numel(ocv) && numel(soc) >= 2)
        error('coarse_grid_runs:size', ...
              'SOC and OCV must be vectors of one length, with at least two samples.');
    end
    soc = soc(:);
    ocv = ocv(:);
    n   = numel(soc);

    stride = 4;                               % fine intervals per coarse one
    fine   = abs(diff(soc)) < 0.01;           % one entry per step

    e     = diff([false; fine; false]);
    first = find(e == 1);                     % first and last SAMPLE of each run
    last  = find(e == -1);

    R = struct('idx', {}, 'keep', {}, 'i_max', {}, 'from_soc', {}, 'err_mV', {});
    dropped = false(1, n);
    for r = 1:numel(first)
        idx = first(r):last(r);
        if idx(1) == 1                        % the run opens the sequence:
            keep = idx(end:-stride:1);        % its plateau side is its last sample
        else
            keep = idx(1:stride:end);
        end
        keep = unique([keep, idx(1), idx(end)]);
        drop = setdiff(idx, keep);
        err  = interp1(soc(keep), ocv(keep), soc(drop), 'linear') - ocv(drop);
        [~, im] = max(abs(err));
        R(r) = struct('idx', idx, 'keep', keep, 'i_max', drop(im), ...
            'from_soc', soc(idx(1)), 'err_mV', 1e3*err(im));
        dropped(drop) = true;
    end
    kept = find(~dropped);
end
