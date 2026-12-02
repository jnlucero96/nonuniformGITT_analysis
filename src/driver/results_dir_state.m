function state = results_dir_state(dirPath)
%RESULTS_DIR_STATE Whether a results folder is the shipped one, a working one or a new one.
%
%   STATE = RESULTS_DIR_STATE(DIRPATH)
%
%   DIRPATH  folder path
%   STATE    'shipped', 'working', 'new' or 'unmarked'

dirPath = canonical_path(dirPath);
if is_shipped_results(dirPath)
    state = 'shipped';
elseif ~isfolder(dirPath)
    state = 'new';
elseif isfile(fullfile(dirPath, '.working_results'))
    state = 'working';
else
    entries = dir(dirPath);
    names = {entries.name};
    names = names(~ismember(names, {'.', '..', '.DS_Store'}));
    if isempty(names)
        state = 'new';
    else
        state = 'unmarked';
    end
end
end
