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
% Phase captest gives the pseudo-OCV curves of one Channel: the terminal voltage against the SOC
% in the tests discharge_C50 and charge_C50, as the processed files of those tests hold them.
assert_writable_results(cfg);
in = struct();
in.discharge_C50 = test_file(cfg, channel, 'discharge_C50');
in.charge_C50 = test_file(cfg, channel, 'charge_C50');
inputFiles = struct2cell(in);
missing = inputFiles(~cellfun(@isfile, inputFiles));
if ~isempty(missing)
    error('phase_captest:inputsMissing', ...
        ['The processed file %s of Channel %d does not exist. Restore the processed test files ' ...
         'in %s, the folder that data_dir names in config.m.'], missing{1}, channel, cfg.data_dir);
end

%% load tests
% v is the terminal voltage [V] and SOC the state of charge [fraction] at each sample of a test;
% the SOC falls from full to empty in discharge and rises in charge.
dischargeTest = load_test(cfg, channel, 'discharge_C50');
chargeTest = load_test(cfg, channel, 'charge_C50');

%% pseudo-OCV curves
SOC_vec_dis_C50 = dischargeTest.SOC;
pseudo_ocv_dis_C50 = dischargeTest.v;
SOC_vec_ch_C50 = chargeTest.SOC;
pseudo_ocv_ch_C50 = chargeTest.v;

%% save curves
assert_writable_results(cfg);
curvesFile = result_file(cfg, channel, 'pseudoOCV');
if ~isfolder(fileparts(curvesFile))
    mkdir(fileparts(curvesFile));
end
save(curvesFile, 'SOC_vec_dis_C50', 'pseudo_ocv_dis_C50', 'SOC_vec_ch_C50', 'pseudo_ocv_ch_C50');
