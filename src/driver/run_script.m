function v = run_script(scriptPath, cfg, channel, outName)
%RUN_SCRIPT Runs a script in a fresh workspace that holds cfg and channel.
%
%   V = RUN_SCRIPT(SCRIPTPATH, CFG, CHANNEL, OUTNAME)
%   RUN_SCRIPT(SCRIPTPATH, CFG, CHANNEL)
%
%   SCRIPTPATH  path of the script file
%   CFG         struct, held in the workspace as cfg
%   CHANNEL     number of an Arbin channel, or [], held in the workspace as channel
%   OUTNAME     name of the variable of the workspace that V returns
%   V           the variable OUTNAME from that workspace

if nargin < 4
    outName = '';
end
scriptPath = char(scriptPath);
if ~isfile(scriptPath)
    error('run_script:noScript', ...
        'There is no script file %s. Pass the path of an existing .m file.', scriptPath);
end
outName = char(outName);
if ~isempty(outName) && ~isvarname(outName)
    error('run_script:badOutName', ...
        '%s is not a variable name. Pass the name of a variable the script creates.', outName);
end

[~, scriptName] = fileparts(scriptPath);
startDir = pwd;
restoreDir = onCleanup(@() cd(startDir)); %#ok<NASGU>
try
    v = execute(cfg, channel, scriptPath, outName);
catch err
    id = err.identifier;
    if isempty(id)
        id = 'run_script:scriptFailed';
    end
    wrapped = MException(id, '%s: %s', scriptName, err.message);
    wrapped = addCause(wrapped, err);
    throw(wrapped);
end
end

function v = execute(cfg, channel, scriptPath, outName) %#ok<INUSD>
% Runs the script in a workspace that holds cfg and channel and reads the output variable.
quoted = strrep(scriptPath, '''', '''''');
if isempty(channel)
    keep = 'cfg';
else
    keep = 'cfg channel';
end
if isempty(outName)
    fetch = 'v = [];';
else
    fetch = sprintf(['if ~exist(''%s'', ''var''), ' ...
        'error(''run_script:noOutput'', ''The script did not create the variable %s. ' ...
        'Pass the name of a variable the script creates.''); end; v = %s;'], outName, outName, outName);
end
eval(sprintf('clearvars -except %s; run(''%s''); %s', keep, quoted, fetch));
end
