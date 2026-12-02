function [location, dangling] = canonical_path(p)
%CANONICAL_PATH The location a path names, as one absolute path.
%
%   LOCATION = CANONICAL_PATH(P)
%   [LOCATION, DANGLING] = CANONICAL_PATH(P)
%
%   P         path
%   LOCATION  absolute path
%   DANGLING  path of the first component of P that names a dangling entry

p = char(p);
if startsWith(p, filesep)
    current = filesep;
    rest = p(2:end);
elseif ~isempty(regexp(p, '^[A-Za-z]:[\\/]', 'once'))
    current = p(1:3);
    rest = p(4:end);
else
    current = pwd;
    rest = p;
end
parts = strsplit(rest, unique({filesep, '/'}));
missing = {};
dangling = '';
for k = 1:numel(parts)
    c = parts{k};
    switch c
        case {'', '.'}
        case '..'
            if ~isempty(missing)
                missing(end) = [];
            else
                current = fileparts(real_path(current));
            end
        otherwise
            if isempty(missing) && isfolder(fullfile(current, c))
                current = fullfile(current, c);
            else
                if isempty(missing) && isempty(dangling) && ~isfile(fullfile(current, c)) ...
                        && names_entry(current, c)
                    dangling = fullfile(real_path(current), c);
                end
                missing{end + 1} = c; %#ok<AGROW>
            end
    end
end
location = fullfile(real_path(current), missing{:});
end

function tf = names_entry(folder, name)
% True when NAME names an entry of FOLDER.
tf = any(strcmp({dir(folder).name}, name));
if ~tf && ~contains(name, '**')
    try
        found = dir(fullfile(folder, name));
    catch
        found = struct('name', {});
    end
    tf = any(strcmpi({found.name}, name));
end
end

function r = real_path(d)
% The path the operating system gives the existing folder d.
old = pwd;
back = onCleanup(@() cd(old));
try
    cd(d);
    r = pwd;
catch
    r = d;
end
clear back
end
