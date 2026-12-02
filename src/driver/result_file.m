function f = result_file(cfg, channel, kind)
%RESULT_FILE The path of one stored result file of a channel.
%
%   F = RESULT_FILE(CFG, CHANNEL, KIND)
%
%   CFG      struct with the field results_dir, the absolute path of the results folder
%   CHANNEL  number of an Arbin channel of the study, scalar 1 or 2
%   KIND     one of
%     'pseudoOCV'    pseudo-OCV curves of the C/50 discharge and charge tests
%     'OCV'          GITT OCV samples and capacities
%     'parameters'   the identified ECM parameters
%   F        path of the stored result file

switch kind
    case {'pseudoOCV', 'OCV'}
        stem = kind;
    case 'parameters'
        stem = 'ECM_parameters_PSO_def';
    otherwise
        error('result_file:unknownKind', ...
            '%s is not a kind of result file. Use pseudoOCV, OCV or parameters.', ...
            char(string(kind)));
end
if ~(isnumeric(channel) && isscalar(channel) && any(channel == [1 2]))
    error('result_file:channel', 'The channel must be 1 or 2. Pass 1 or 2 as the channel.');
end
f = fullfile(cfg.results_dir, 'params', sprintf('new_data_Arbin_Channel_%d_%s.mat', channel, stem));
end
