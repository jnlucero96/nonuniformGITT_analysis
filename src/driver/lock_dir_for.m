function d = lock_dir_for(cfg)
%LOCK_DIR_FOR The folder that holds the run lock of a results folder.
%
%   D = LOCK_DIR_FOR(CFG)
%
%   CFG  struct with the field results_dir, the absolute path of the results folder
%   D    path of the folder that holds the run lock

key = hash_text(canonical_path(cfg.results_dir));
d = fullfile(tempdir, ['lfp_' key]);
if ~isfolder(d)
    [ok, msg] = mkdir(d);
    if ~ok
        error('lock_dir_for:cannotCreate', ...
            'The lock folder %s cannot be created: %s. Make the temporary folder of this machine writable.', d, msg);
    end
end
end

function key = hash_text(s)
% Polynomial hashes of the UTF-8 bytes of s, printed as fixed-width hex digits.
bytes = double(unicode2native(s, 'UTF-8'));
h1 = 5381;
h2 = 52711;
for b = bytes(:)'
    h1 = mod(h1 * 33 + b, 2^32);
    h2 = mod(h2 * 131 + b + 7, 2^32);
end
key = sprintf('%08X%08X', h1, h2);
end
