function S = load_test(cfg, channel, test)
%LOAD_TEST The signals and the capacity of one processed test of a channel.
%
%   S = LOAD_TEST(CFG, CHANNEL, TEST)
%
%   CFG      struct with the field data_dir, the absolute path of the folder of the processed files
%   CHANNEL  number of an Arbin channel of the study, scalar
%   TEST     char or string, one of discharge_C50, discharge_GITT, charge_C50, charge_GITT
%   S        struct with the fields (time, I, v and SOC have one length)
%     time   real numeric column vector, s; the test time of the samples
%     I      real numeric column vector, A; the current, positive in discharge
%     v      real numeric column vector, V; the terminal voltage
%     SOC    real numeric column vector, fraction; the state of charge
%     Q      real numeric scalar, Ah; the capacity that the test measures

f = test_file(cfg, channel, test);
if ~isfile(f)
    error('load_test:missingFile', ...
        ['The processed file %s does not exist. Put the processed test files in %s, the ' ...
         'folder that data_dir names in config.m.'], f, cfg.data_dir);
end

names = {'time', 'I', 'v', 'SOC', 'Q'};
missing = names(~ismember(names, who('-file', f)));
if ~isempty(missing)
    error('load_test:missingVariable', ...
        'The file %s has no variable %s. A processed test holds the variables %s.', ...
        f, missing{1}, strjoin(names, ', '));
end
S = orderfields(load(f, names{:}), names);

for name = {'time', 'I', 'v', 'SOC'}
    x = S.(name{1});
    if ~(isnumeric(x) && isreal(x) && iscolumn(x))
        error('load_test:shape', ...
            'The variable %s of the file %s must be a real numeric column, but %s.', ...
            name{1}, f, describe(x));
    end
end
for name = {'I', 'v', 'SOC'}
    if numel(S.(name{1})) ~= numel(S.time)
        error('load_test:shape', ...
            'The variable %s of the file %s has %d samples, but the variable time has %d.', ...
            name{1}, f, numel(S.(name{1})), numel(S.time));
    end
end
if ~(isnumeric(S.Q) && isreal(S.Q) && isscalar(S.Q))
    error('load_test:shape', ...
        'The variable Q of the file %s must be a real numeric scalar, but %s.', f, describe(S.Q));
end
for name = names
    bad = find(~isfinite(S.(name{1})), 1);
    if ~isempty(bad)
        error('load_test:nonfinite', ...
            'The variable %s of the file %s is not finite at index %d.', name{1}, f, bad);
    end
end
end

function text = describe(x)
% The class and the size of x, as the end of a message.
text = sprintf('its class is %s and its size is %s', class(x), mat2str(size(x)));
end
