function run = load_gitt_run(cfg, channel, direction)
%LOAD_GITT_RUN One GITT run of a channel, its Segments aligned with the GITT OCV grid.
%   RUN = LOAD_GITT_RUN(CFG, CHANNEL, DIRECTION)
%
%   CFG        struct with the fields data_dir, the absolute path of the folder of the
%              processed files, and results_dir, the absolute path of the results folder
%   CHANNEL    number of an Arbin channel of the study, scalar 1 or 2
%   DIRECTION  'ch' for the test charge_GITT or 'dis' for the test discharge_GITT
%   RUN        struct with the fields
%     time       column vector, s; the test time of the samples of the GITT test
%     I          column vector, A; the current, positive in discharge
%     v          column vector, V; the terminal voltage
%     pulse_seg  n x 2, one row [first, last] per Pulse
%     relax_seg  n x 2, row i the Relaxation that follows Pulse i
%     SOC_grid   SOC_samples_<DIRECTION> of the OCV file, fraction
%     OCV_grid   OCV_samples_<DIRECTION> of the OCV file, V
%     Q          Q_value_<DIRECTION> of the OCV file, Ah

    switch direction
        case 'ch',  test = 'charge_GITT';
        case 'dis', test = 'discharge_GITT';
        otherwise
            error('DIRECTION must be ''ch'' or ''dis''.');
    end
    direction = char(direction);

    ocvFile = result_file(cfg, channel, 'OCV');
    if ~isfile(ocvFile)
        error('load_gitt_run:missingOcv', ...
              ['The GITT OCV file %s of Channel %d does not exist. Create it with the ocv ' ...
               'Phase for this Channel, or restore the results folder.'], ocvFile, channel);
    end
    O = load(ocvFile, ['SOC_samples_' direction], ['OCV_samples_' direction], ...
             ['Q_value_' direction]);
    SOC_full = O.(['SOC_samples_' direction]);

    S = load_test(cfg, channel, test);
    [pulse_seg, relax_seg] = gitt_segments(S.I);
    relax_seg(1, :) = [];

    % One GITT step per OCV interval, so the aligned segment arrays have a row for each interval
    % of the OCV sample grid. The callers index one against the other.
    if size(pulse_seg, 1) ~= numel(SOC_full) - 1
        error('load_gitt_run:segmentGridMismatch', ...
              ['%s: %d aligned GITT steps against %d OCV samples; expected ' ...
               '%d steps. The segment arrays and the OCV sample grid index ' ...
               'each other, so they cannot disagree.'], ...
              direction, size(pulse_seg, 1), numel(SOC_full), numel(SOC_full) - 1);
    end

    run = struct( ...
        'time',      S.time, ...
        'I',         S.I, ...
        'v',         S.v, ...
        'pulse_seg', pulse_seg, ...
        'relax_seg', relax_seg, ...
        'SOC_grid',  SOC_full, ...
        'OCV_grid',  O.(['OCV_samples_' direction]), ...
        'Q',         O.(['Q_value_' direction]));
end
