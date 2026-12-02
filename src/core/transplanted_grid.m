function T = transplanted_grid(soc_from, soc_onto, ocv_onto, run)
%TRANSPLANTED_GRID One test's SOC positions laid on another cell's GITT OCV, and what they miss.
%   T = TRANSPLANTED_GRID(SOC_FROM, SOC_ONTO, OCV_ONTO, RUN)
%
%   SOC_FROM  SOC samples of one test, fractions, in any order
%   SOC_ONTO  vector, fraction, in run order; the SOC of the GITT OCV of the
%             cell the positions are laid on
%   OCV_ONTO  vector, volts, in run order; the GITT OCV of that cell
%   RUN       consecutive indices into SOC_ONTO
%   T         struct with fields
%     soc       the positions, a column in descending order
%     ocv       the voltage at each position on (SOC_ONTO, OCV_ONTO)
%     run_ocv   OCV_ONTO(RUN), as a column
%     err       at each sample of the run, the straight lines through
%               (soc, ocv) minus the measured OCV [V]
%     i_max     the index into RUN of the largest abs(err)
%     err_mV    err(i_max) in millivolts, with its sign
%     err_soc   SOC_ONTO(RUN(i_max))

    if ~(isvector(soc_onto) && isvector(ocv_onto) && numel(soc_onto) == numel(ocv_onto) && ...
         numel(soc_onto) >= 2)
        error('transplanted_grid:size', ...
              'SOC_ONTO and OCV_ONTO must be vectors of one length, with at least two samples.');
    end
    if ~(isnumeric(run) && numel(run) >= 2 && all(run == fix(run)) && all(diff(run(:)) == 1) && ...
         run(1) >= 1 && run(end) <= numel(soc_onto))
        error('transplanted_grid:run', ...
              'RUN must be at least two consecutive indices between 1 and %d.', numel(soc_onto));
    end

    run     = reshape(run, 1, []);
    run_soc = reshape(soc_onto(run), [], 1);
    run_ocv = reshape(ocv_onto(run), [], 1);
    lo = min(run_soc);
    hi = max(run_soc);

    f   = soc_from(:);
    soc = flipud(unique([f(f >= lo & f <= hi); lo; hi]));
    ocv = interp1(soc_onto(:), ocv_onto(:), soc, 'linear');

    err = interp1(soc, ocv, run_soc, 'linear') - run_ocv;
    [~, i_max] = max(abs(err));

    T = struct('soc', soc, 'ocv', ocv, 'run_ocv', run_ocv, ...
               'err', err, 'i_max', i_max, 'err_mV', 1e3*err(i_max), ...
               'err_soc', run_soc(i_max));
end
