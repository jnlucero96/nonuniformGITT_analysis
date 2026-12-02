function f = test_file(cfg, channel, test)
%TEST_FILE The path of the processed file of one test of a channel.
%
%   F = TEST_FILE(CFG, CHANNEL, TEST)
%
%   CFG      struct with the field data_dir, the absolute path of the folder of the processed files
%   CHANNEL  number of an Arbin channel of the study, scalar
%   TEST     char or string, one of discharge_C50, discharge_GITT, charge_C50, charge_GITT
%   F        path of the processed file

if ~(isnumeric(channel) && isscalar(channel) && any(channel == [1 2]))
    error('test_file:channel', 'The channel must be 1 or 2. Pass 1 or 2 as the channel.');
end
names = test_names();
isText = (ischar(test) && isrow(test)) || (isstring(test) && isscalar(test));
if ~isText || ~ismember(char(test), names)
    error('test_file:unknownTest', ...
        'The test must be one of %s. Pass one of those names as the test.', strjoin(names, ', '));
end
f = fullfile(cfg.data_dir, sprintf('Channel_%d_%s.mat', channel, char(test)));
end
