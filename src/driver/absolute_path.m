function p = absolute_path(p, base)
%ABSOLUTE_PATH A path made absolute against BASE.
%
%   P = ABSOLUTE_PATH(P, BASE)
%
%   P     path, absolute or relative to BASE; returned absolute
%   BASE  folder path that a relative P is read from, or empty

p = char(p);
if isempty(base)
    base = pwd;
end
isAbsolute = startsWith(p, filesep) || ~isempty(regexp(p, '^[A-Za-z]:[\\/]', 'once'));
if ~isAbsolute
    p = fullfile(char(base), p);
end
while numel(p) > 1 && any(p(end) == '/\') && ~endsWith(p, ':\') && ~endsWith(p, ':/')
    p(end) = [];
end
end
