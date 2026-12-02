function copied = prepare_results_dir(cfg)
%PREPARE_RESULTS_DIR Fills a new working results folder from the shipped results.
%
%   COPIED = PREPARE_RESULTS_DIR(CFG)
%
%   CFG     struct with the fields results_dir, package_root, recompute and channels
%   COPIED  true when files were copied

copied = false;
assert_marked_results(cfg);
if ~strcmp(results_dir_state(cfg.results_dir), 'new')
    return
end
source = fullfile(cfg.package_root, 'results');
if ~is_shipped_results(source)
    error('prepare_results_dir:noShippedFolder', ...
        ['The folder %s holds no .shipped_results marker, so there are no stored results to ' ...
         'copy. Restore the results folder of the package, or fill results_dir with stored results ' ...
         'and an empty file named .working_results.'], source);
end
assert_writable_results(cfg);
target = canonical_path(cfg.results_dir);       % the location; load_config stores it so
partial = [target '.partial'];               % absent: ASSERT_MARKED_RESULTS stops on it
skipCache = any(strcmp(cfg.recompute, 'identify'));
entries = dir(source);
make_folder(partial);
for k = 1:numel(entries)
    name = entries(k).name;
    if any(strcmp(name, {'.', '..', '.shipped_results', '.DS_Store'}))
        continue
    end
    if entries(k).isdir && strcmp(name, 'cache') && skipCache
        copy_other_entries(fullfile(source, name), fullfile(partial, name), cfg.channels, ...
            partial, target);
        continue
    end
    [ok, msg] = copyfile(fullfile(source, name), fullfile(partial, name));
    if ~ok
        copy_failed(sprintf('Copying %s into %s failed: %s.', fullfile(source, name), partial, msg), ...
            partial, target);
    end
end
fileattrib(partial, '+w', 'u', 's');
marker = fullfile(partial, '.working_results');
fid = fopen(marker, 'w');
if fid < 0
    copy_failed(sprintf('Writing the marker file %s failed.', marker), partial, target);
end
fclose(fid);

if ~isfolder(target)
    [ok, msg] = movefile(partial, target);
    if ~ok
        copy_failed(sprintf('Renaming %s to %s failed: %s.', partial, target, msg), partial, target);
    end
else
    moved = dir(partial);
    names = setdiff({moved.name}, {'.', '..', '.working_results'});
    names{end + 1} = '.working_results';
    for k = 1:numel(names)
        [ok, msg] = movefile(fullfile(partial, names{k}), fullfile(target, names{k}));
        if ~ok
            error('prepare_results_dir:copyFailed', ...
                ['Moving %s into %s failed: %s. %s holds the entries moved before the failure ' ...
                 'and no marker .working_results, and %s the rest. Empty %s, remove %s, then ' ...
                 'run again.'], fullfile(partial, names{k}), target, msg, target, partial, target, partial);
        end
    end
    [ok, msg] = rmdir(partial);
    if ~ok
        warning('prepare_results_dir:partialLeft', ...
            'The copy is complete in %s, and removing the empty folder %s failed: %s. Remove %s.', ...
            target, partial, msg, partial);
    end
end
copied = true;
end

function copy_other_entries(from, to, channels, partial, target)
% Copies entries of the stage cache folder from into the folder to.
make_folder(to);
skip = arrayfun(@(n) sprintf('%d_full_', n), channels, 'UniformOutput', false);
files = dir(from);
files = files(~[files.isdir]);
for k = 1:numel(files)
    name = files(k).name;
    if strcmp(name, '.DS_Store') || (endsWith(name, '.mat') && any(startsWith(name, skip)))
        continue
    end
    [ok, msg] = copyfile(fullfile(from, name), fullfile(to, name));
    if ~ok
        copy_failed(sprintf('Copying %s into %s failed: %s.', fullfile(from, name), to, msg), ...
            partial, target);
    end
end
end

function make_folder(p)
% Creates the folder p and any missing parent.
[ok, msg] = mkdir(p);
if ~ok
    error('prepare_results_dir:copyFailed', ...
        'Creating the folder %s failed: %s. Set results_dir in config.m to a folder you can write.', p, msg);
end
end

function copy_failed(what, partial, target)
% Stops the copy before any of it reaches target.
error('prepare_results_dir:copyFailed', ...
    ['%s The partial copy %s stays for inspection, and %s is as it was. Free disk space or fix ' ...
     'the permissions of the folders, remove %s, then run again.'], what, partial, target, partial);
end
