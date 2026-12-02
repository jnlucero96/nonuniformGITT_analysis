function A = phase_artifacts(cfg, phase, channel)
%PHASE_ARTIFACTS The stored files of one Phase that the plan checks before it reuses the Phase.
%
%   A = PHASE_ARTIFACTS(CFG, PHASE, CHANNEL)
%
%   CFG      struct with the field results_dir, the absolute path of the results folder
%   PHASE    'captest', 'ocv' or 'assemble'
%   CHANNEL  number of an Arbin channel of the study
%   A        struct array with the fields
%              path  the absolute path of a file
%              vars  a cell array with the names of the variables that the file must hold
%            the files of PHASE
%              captest     the pseudo-OCV file
%              ocv         the GITT OCV file
%              assemble    the parameter file

A = struct('path', {}, 'vars', {});
switch phase
    case 'captest'
        A(end + 1) = entry(result_file(cfg, channel, 'pseudoOCV'), ...
            {'SOC_vec_dis_C50', 'pseudo_ocv_dis_C50', 'SOC_vec_ch_C50', 'pseudo_ocv_ch_C50'});
    case 'ocv'
        A(end + 1) = entry(result_file(cfg, channel, 'OCV'), ...
            {'SOC_samples_ch', 'OCV_samples_ch', 'Q_value_ch', ...
             'SOC_samples_dis', 'OCV_samples_dis', 'Q_value_dis'});
    case 'assemble'
        A(end + 1) = entry(result_file(cfg, channel, 'parameters'), {});
    otherwise
        error('phase_artifacts:unknownPhase', ...
            '%s has no artifact list. Pass one of captest, ocv, assemble.', ...
            char(string(phase)));
end
end

function e = entry(path, vars)
% One artifact as a scalar struct; vars is a cell array.
e = struct('path', path, 'vars', {vars});
end
