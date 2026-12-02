function c = run_lock(lockDir, owner)
%RUN_LOCK Takes an exclusive lock for one pipeline run.
%
%   C = RUN_LOCK(LOCKDIR, OWNER)
%
%   LOCKDIR  char or string, the path of the folder that holds the lock folder pipeline_run.lock
%   OWNER    text that names the caller
%   C        onCleanup object that releases the lock when it is destroyed
%
%       guard = run_lock(lock_dir_for(cfg), 'main');   %#ok<NASGU>

if ~(ischar(lockDir) || isstring(lockDir)) || isempty(char(lockDir))
    error('run_lock:badArgs', 'lockDir must be a non-empty path. Pass the folder from lock_dir_for.');
end
lockDir = char(lockDir);
if ~isfolder(lockDir)
    error('run_lock:badArgs', ...
        'The lock folder %s does not exist. Create it first, as lock_dir_for does.', lockDir);
end
lock = fullfile(lockDir, 'pipeline_run.lock');
me = local_pid();

if local_try_create(lock)
    local_write_record(lock, me, owner);
    c = onCleanup(@() local_release(lock, me));
    return
end

% The folder existed, so another caller holds it, or it is stale.
rec = local_read(lock);

if ~isnan(rec.pid) && rec.pid == me
    % The same process holds the lock: the cleanup object does nothing.
    c = onCleanup(@() []);
    return
end

if ~isnan(rec.pid) && local_alive(rec.pid)
    error('run_lock:busy', ...
        ['Another run holds the lock %s:\n  %s\n' ...
         'This run does not start, because two runs on one results folder overwrite each ' ...
         'other''s files. Wait for the other run to end, or remove that folder if the other run is gone.'], ...
        lock, strrep(strtrim(rec.text), newline, ' | '));
end

if isnan(rec.pid)
    warning('run_lock:staleLock', ...
        ['Removing the unreadable lock at %s: %s. A lock whose record names no running ' ...
         'process cannot be honoured, because it would block every later run.'], lock, rec.why);
else
    warning('run_lock:staleLock', ...
        ['Removing the stale lock at %s: its record names pid %d, which is not running. A run ' ...
         'that ended without releasing its lock leaves such a folder behind.'], lock, rec.pid);
end
local_remove(lock);

% One more attempt. A second failure means a live process took the lock in between.
if ~local_try_create(lock)
    rec2 = local_read(lock);
    error('run_lock:busy', ...
        ['%s was created again while this run was removing a stale lock:\n  %s\n' ...
         'Another run holds the lock, so this run does not start. Wait for the other run to end.'], ...
        lock, strrep(strtrim(rec2.text), newline, ' | '));
end
local_write_record(lock, me, owner);
c = onCleanup(@() local_release(lock, me));
end

function tf = local_try_create(lock)
% True when this call created the folder lock.
w = warning('off', 'MATLAB:MKDIR:DirectoryExists');
restore = onCleanup(@() warning(w)); %#ok<NASGU>
[ok, ~, msgid] = mkdir(lock);
tf = ok && isempty(msgid);
end

function local_write_record(lock, me, owner)
% Writes holder.txt with pid, host, owner and start time (UTC).
f = fullfile(lock, 'holder.txt');
fid = fopen(f, 'w');
if fid < 0
    local_remove(lock);
    error('run_lock:cannotWrite', ...
        'The lock at %s was taken, but %s cannot be written, so the lock was released. Make the folder writable.', ...
        lock, f);
end
fprintf(fid, 'pid=%d\nhost=%s\nowner=%s\nstarted=%s\n', me, local_host(), char(owner), ...
    char(datetime('now', 'TimeZone', 'UTC', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z''')));
fclose(fid);
end

function local_release(lock, me)
% Removes the lock when the record names this process.
if ~isfolder(lock)
    return
end
rec = local_read(lock);
if ~isnan(rec.pid) && rec.pid == me
    local_remove(lock);
    local_remove_empty_parent(lock);
end
end

function local_remove_empty_parent(lock)
% Removes tempdir/lfp_<hexadecimal digits>, the folder that holds lock, when it is empty.
parent = fileparts(lock);
[above, name] = fileparts(parent);
if ~isempty(regexp(name, '^lfp_[0-9A-F]{16}$', 'once')) && strcmp(above, fileparts(fullfile(tempdir, 'x')))
    [~, ~] = rmdir(parent);
end
end

function local_remove(lock)
% Removes the lock folder with its record.
w = warning('off', 'MATLAB:RMDIR:RemovedFromPath');
restore = onCleanup(@() warning(w)); %#ok<NASGU>
if isfolder(lock)
    rmdir(lock, 's');
end
end

function rec = local_read(lock)
% The holder record as a struct with the fields pid, text and why.
rec = struct('pid', NaN, 'text', '', 'why', '');
f = fullfile(lock, 'holder.txt');
for attempt = 1:5
    if isfile(f)
        try
            rec.text = fileread(f);
        catch
            rec.text = '';
        end
        t = regexp(rec.text, 'pid=(\d+)', 'tokens', 'once');
        if ~isempty(t)
            rec.pid = str2double(t{1});
            return
        end
        rec.why = sprintf('%s has no pid line', f);
    else
        rec.why = sprintf('%s is absent', f);
    end
    if attempt < 5
        pause(0.05);
    end
end
end

function p = local_pid()
% The process id of this MATLAB session.
p = double(feature('getpid'));
end

function h = local_host()
% The host name from the hostname command, or 'unknown'.
[st, out] = system('hostname');
h = strtrim(out);
if st ~= 0 || isempty(h)
    h = getenv('HOSTNAME');
    if isempty(h)
        h = 'unknown';
    end
end
end

function tf = local_alive(pid)
% True when a process with this pid exists.
[st, ~] = system(sprintf('ps -p %d -o pid= > /dev/null 2>&1', round(pid)));
tf = (st == 0);
end
