%% settings
if ~exist('cfg', 'var') || isempty(cfg)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(root);
    addpath(genpath(fullfile(root, 'src')));
    cfg = load_config(root);
end
if ~exist('channel', 'var') || isempty(channel)
    channel = 2;
end

%% check inputs
% Phase ocv gives the GITT OCV of one Channel: the terminal voltage at the end of each Relaxation
% of the GITT test, against the SOC that the processed file holds at that sample, in charge and
% in discharge, with the capacity that each test measures.
assert_writable_results(cfg);
in = struct();
in.charge_GITT = test_file(cfg, channel, 'charge_GITT');
in.discharge_GITT = test_file(cfg, channel, 'discharge_GITT');
inputFiles = struct2cell(in);
missing = inputFiles(~cellfun(@isfile, inputFiles));
if ~isempty(missing)
    error('phase_ocv:inputsMissing', ...
        ['The processed file %s of Channel %d does not exist. Restore the processed test files ' ...
         'in %s, the folder that data_dir names in config.m.'], missing{1}, channel, cfg.data_dir);
end

%% GITT OCV in charge
% The Relaxations are the stretches of zero current of the test, one row [first, last] of sample
% indices each. The terminal voltage at the last sample of a Relaxation is an OCV sample, and the
% SOC of the file at that sample is its SOC; both are stored as row vectors. Q_value_ch is the
% capacity that the test measures [Ah].
chargeTest = load_test(cfg, channel, 'charge_GITT');
[~, relax_seg] = gitt_segments(chargeTest.I);
SOC_samples_ch = chargeTest.SOC(relax_seg(:,2))';
OCV_samples_ch = chargeTest.v(relax_seg(:,2))';
Q_value_ch = chargeTest.Q;

%% GITT OCV in discharge
dischargeTest = load_test(cfg, channel, 'discharge_GITT');
[~, relax_seg] = gitt_segments(dischargeTest.I);
SOC_samples_dis = dischargeTest.SOC(relax_seg(:,2))';
OCV_samples_dis = dischargeTest.v(relax_seg(:,2))';
Q_value_dis = dischargeTest.Q;

%% save curves
assert_writable_results(cfg);
ocvFile = result_file(cfg, channel, 'OCV');
if ~isfolder(fileparts(ocvFile))
    mkdir(fileparts(ocvFile));
end
save(ocvFile, ...
    'SOC_samples_ch','OCV_samples_ch','Q_value_ch',...
    'SOC_samples_dis','OCV_samples_dis','Q_value_dis');
