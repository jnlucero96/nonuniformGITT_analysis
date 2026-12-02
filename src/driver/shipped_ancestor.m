function a = shipped_ancestor(dirPath)
%SHIPPED_ANCESTOR The shipped results folder that contains a folder.
%
%   A = SHIPPED_ANCESTOR(DIRPATH)
%
%   DIRPATH  folder path
%   A        path of the first strict ancestor of DIRPATH that holds the marker file
%            .shipped_results

p = char(dirPath);
[prefix, parts] = split_path(p);
a = walk(prefix, resolve_text({}, parts));
location = canonical_path(p);
if isempty(a)
    [locationPrefix, locationParts] = split_path(location);
    a = walk(locationPrefix, resolve_text({}, locationParts));
end
end

function a = walk(prefix, stack)
% The first strict ancestor of the folder [prefix stack] that holds the shipped marker.
a = '';
for k = numel(stack) - 1:-1:0
    candidate = [prefix strjoin(stack(1:k), filesep)];
    if isempty(candidate)
        break
    end
    if is_shipped_results(candidate)
        a = candidate;
        return
    end
end
end

function [prefix, parts] = split_path(p)
% The root of p (a file separator, a drive letter or '') and its components.
if startsWith(p, filesep)
    prefix = filesep;
    rest = p(2:end);
elseif ~isempty(regexp(p, '^[A-Za-z]:[\\/]', 'once'))
    prefix = p(1:3);
    rest = p(4:end);
else
    prefix = '';
    rest = p;
end
parts = strsplit(rest, unique({filesep, '/'}));
end

function stack = resolve_text(stack, parts)
% The components of parts applied to stack as text.
for k = 1:numel(parts)
    switch parts{k}
        case {'', '.'}
        case '..'
            if ~isempty(stack)
                stack(end) = [];
            end
        otherwise
            stack{end + 1} = parts{k}; %#ok<AGROW>
    end
end
end
