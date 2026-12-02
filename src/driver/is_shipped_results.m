function tf = is_shipped_results(dirPath)
%IS_SHIPPED_RESULTS True when a folder is the shipped results folder.
%
%   TF = IS_SHIPPED_RESULTS(DIRPATH)
%
%   DIRPATH  folder path
%   TF       true when the folder is the shipped results folder

tf = isfile(fullfile(canonical_path(dirPath), '.shipped_results'));
end
