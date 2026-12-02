function cfg = load_config(packageRoot, overrides)
%LOAD_CONFIG The resolved configuration of a package.
%
%   CFG = LOAD_CONFIG(PACKAGEROOT)
%   CFG = LOAD_CONFIG(PACKAGEROOT, OVERRIDES)
%
%   PACKAGEROOT  path of the folder that holds config.m
%   OVERRIDES    struct with fields named as settings of config.m; each field replaces the
%                setting of the same name for this call. main.m and the Phase and figure
%                scripts call the first form, so a run reads its settings from config.m only.
%                A test uses the second form to change a setting without editing config.m.
%   CFG          struct, the resolved configuration

if nargin < 2 || isempty(overrides)
    overrides = struct();
end
root = absolute_path(packageRoot, '');
configFile = fullfile(root, 'config.m');
if ~isfile(configFile)
    error('load_config:noConfig', ...
        'The package root %s holds no config.m. Pass the folder that holds config.m.', root);
end
userCfg = evaluate_config(configFile);
names = fieldnames(overrides);
for k = 1:numel(names)
    userCfg.(names{k}) = overrides.(names{k});
end
cfg = resolve_config(userCfg, root);
end

function cfg = evaluate_config(configFile)
% The struct that the script configFile defines.
cfg = [];
run(configFile);
if ~isstruct(cfg)
    error('load_config:noCfg', ...
        '%s does not define the struct cfg. Start config.m with cfg = struct();.', configFile);
end
end
