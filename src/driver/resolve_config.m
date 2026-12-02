function cfg = resolve_config(userCfg, packageRoot)
%RESOLVE_CONFIG The configuration struct that the rest of the package reads.
%
%   CFG = RESOLVE_CONFIG(USERCFG, PACKAGEROOT)
%
%   USERCFG      struct, the settings of config.m
%   PACKAGEROOT  path of the folder that holds config.m
%   CFG          struct, the settings of USERCFG with the fields
%     data_dir                  an absolute path
%     results_dir, figures_dir  the location each one names, an absolute path
%     cache_dir                 the folder of the stage cache
%     package_root              the absolute package root
%     channels                  a row of channel numbers
%     recompute                 a 1-by-n cell array of Phase names
%     ocv_grid                  'full', the OCV grid of the identification
%     profile                   'production', the label the stage cache stores with each entry
%     overrides                 a 1-by-n cell array with the names of the settings whose value
%                               differs from the production settings
%     swarm_size                whole number
%     max_iterations            whole number
%     seed_base                 whole number
%     max_workers               whole number, or Inf
%     use_parallel              true or false
%     show_figures              true or false
%     figures.<name>            true or false, for each figure
%     alpha                     vector of fractions
%     nominal_capacity_Ah       number

required = {'show_figures', 'channels', 'recompute', 'swarm_size', 'max_iterations', ...
    'seed_base', 'use_parallel', 'max_workers', 'cost_weight', 'data_dir', 'results_dir', ...
    'figures_dir', 'nominal_capacity_Ah', 'alpha', 'figures'};
fixed = {'overrides', 'package_root', 'cache_dir', 'ocv_grid', 'profile'};
absent = required(~isfield(userCfg, required));
unknown = setdiff(fieldnames(userCfg)', [required fixed], 'stable');
if ~isempty(unknown)
    msg = sprintf(['The setting %s is not one the package reads. Correct its spelling in ' ...
        'config.m, or remove it.'], strjoin(unknown, ', '));
    if ~isempty(absent)
        msg = sprintf('%s config.m does not set %s, which the package reads.', msg, ...
            strjoin(absent, ', '));
    end
    error('resolve_config:unknownSetting', '%s', msg);
end
if ~isempty(absent)
    error('resolve_config:missingSetting', ...
        'config.m does not set %s. Add each missing setting to config.m.', strjoin(absent, ', '));
end
figs = userCfg.figures;
if ~isstruct(figs) || ~isscalar(figs)
    error('resolve_config:figures', ...
        'figures must be one struct with one logical field per figure. Set it as in the figures group of config.m.');
end
unknown = setdiff(fieldnames(figs)', figure_names(), 'stable');
if ~isempty(unknown)
    error('resolve_config:unknownSetting', ...
        'The figure %s is not a figure of the package, whose figures are %s. Correct its spelling in cfg.figures.', ...
        strjoin(unknown, ', '), strjoin(figure_names(), ', '));
end
absent = setdiff(figure_names(), fieldnames(figs)', 'stable');
if ~isempty(absent)
    error('resolve_config:missingSetting', ...
        'cfg.figures does not set %s. Add each missing figure to cfg.figures as true or false.', ...
        strjoin(absent, ', '));
end
for name = figure_names()
    v = figs.(name{1});
    if ~(islogical(v) && isscalar(v))
        error('resolve_config:figureFlag', ...
            'cfg.figures.%s is %s. Set cfg.figures.%s in config.m to true or false.', ...
            name{1}, show(v), name{1});
    end
end

root = absolute_path(packageRoot, '');
cfg = userCfg;

ch = cfg.channels;
if ~isnumeric(ch) || isempty(ch) || ~all(ismember(ch, [1 2]))
    error('resolve_config:channel', ...
        'channels holds %s, and a channel is 1 or 2. Set channels in config.m to 1, 2 or [1 2].', ...
        show(ch));
end
cfg.channels = unique(ch(:)', 'stable');

weight = cfg.cost_weight;
if ~(ischar(weight) || isstring(weight)) || ~ismember(char(weight), {'sample', 'time'})
    error('resolve_config:costWeight', ...
        'cost_weight is %s, and the choices are ''sample'' and ''time''. Set cost_weight in config.m to one of them.', ...
        show(weight));
end
cfg.cost_weight = char(weight);

phases = phase_names();
r = cfg.recompute;
if isempty(r)
    r = cell(1, 0);
elseif ischar(r)
    r = {r};
elseif isstring(r)
    r = cellstr(r);
end
if ~iscellstr(r) %#ok<ISCLSTR>
    error('resolve_config:unknownPhase', ...
        'recompute must be a cell array of Phase names. Write recompute in config.m as {''ocv'', ''identify'', ''assemble''}, for example, or as {}.');
end
r = unique(r(:)', 'stable');
unknown = r(~ismember(r, phases));
if ~isempty(unknown)
    error('resolve_config:unknownPhase', ...
        'recompute names %s, which is not a Phase. The Phases are %s; correct recompute in config.m.', ...
        strjoin(unknown, ', '), strjoin(phases, ', '));
end
cfg.recompute = r;

check_whole(cfg.swarm_size, 'swarm_size', 2, 2^31 - 1, 'resolve_config:swarmSize', ...
    'particleswarm takes a swarm of 2 particles or more');
check_whole(cfg.max_iterations, 'max_iterations', 1, 2^31 - 1, 'resolve_config:maxIterations', ...
    'the iteration limit of the particle swarm');
check_whole(cfg.seed_base, 'seed_base', 0, 2^31 - 1, 'resolve_config:seedBase', ...
    'seed_base plus the index of a GITT step must stay below 2^32, the limit of rng');
w = cfg.max_workers;
if ~(isnumeric(w) && isscalar(w) && isreal(w) && w >= 1 && (isinf(w) || w == round(w)))
    error('resolve_config:maxWorkers', ...
        'max_workers is %s. Set max_workers in config.m to a whole number of workers from 1 up, or to Inf for the size of the pool.', ...
        show(w));
end
check_logical(cfg.use_parallel, 'use_parallel', 'resolve_config:useParallel');
check_logical(cfg.show_figures, 'show_figures', 'resolve_config:showFigures');
a = cfg.alpha;
if ~(isnumeric(a) && isreal(a) && isvector(a) && all(isfinite(a)) && all(a > 0) ...
        && all(a <= 1) && all(diff(a) > 0))
    error('resolve_config:alpha', ...
        ['alpha is %s. Set alpha in config.m to a vector of energy fractions, each above 0 and ' ...
         'at most 1, in increasing order, such as 0.3:0.005:1.00.'], show(a));
end
q = cfg.nominal_capacity_Ah;
if ~(isnumeric(q) && isscalar(q) && isreal(q) && isfinite(q) && q > 0)
    error('resolve_config:nominalCapacity', ...
        'nominal_capacity_Ah is %s. Set nominal_capacity_Ah in config.m to the nominal capacity of the cells in Ah, a number above 0.', ...
        show(q));
end

for name = {'data_dir', 'results_dir', 'figures_dir'}
    p = cfg.(name{1});
    if ~(ischar(p) || isstring(p)) || strlength(string(p)) == 0
        error('resolve_config:path', ...
            '%s is empty or not text. Set %s in config.m to a folder path.', name{1}, name{1});
    end
    if startsWith(strtrim(char(p)), '~')
        error('resolve_config:homePath', ...
            '%s starts with ~, which the package does not expand to your home folder. Write the full path of the folder in config.m.', ...
            name{1});
    end
    cfg.(name{1}) = absolute_path(p, root);
    % A run writes into results_dir and figures_dir, so their location is resolved;
    % data_dir is only read.
    if ~strcmp(name{1}, 'data_dir')
        [cfg.(name{1}), dangling] = canonical_path(cfg.(name{1}));
        if ~isempty(dangling)
            error('resolve_config:danglingLink', ...
                ['%s names %s, which is neither a folder nor a file: a symbolic link whose ' ...
                 'target does not exist, through which a run would create the target, or an ' ...
                 'entry of a folder that can be listed but not entered. Remove the link, make ' ...
                 'the folder enterable, or set %s in config.m to another folder.'], ...
                name{1}, dangling, name{1});
        end
    end
end

S = production_settings();
names = fieldnames(S)';
differs = false(size(names));
for k = 1:numel(names)
    differs(k) = ~isequal(cfg.(names{k}), S.(names{k}));
end

F = struct();
F.package_root = root;
F.cache_dir = fullfile(cfg.results_dir, 'cache');
F.ocv_grid = 'full';
F.profile = 'production';
F.overrides = names(differs);
meaning = struct('package_root', 'the folder that holds config.m', ...
    'cache_dir', 'fullfile(results_dir, ''cache'')', ...
    'ocv_grid', '''full'', the full OCV grid', ...
    'profile', '''production''', ...
    'overrides', 'the names of the settings whose value differs from production_settings');
for k = 1:numel(fixed)
    f = fixed{k};
    if isfield(userCfg, f) && ~same_value(userCfg.(f), F.(f))
        error('resolve_config:fixedSetting', ...
            ['%s is fixed: the package sets it to %s, and config.m does not set it. ' ...
             'Remove %s from config.m.'], f, meaning.(f), f);
    end
    cfg.(f) = F.(f);
end
end

function check_whole(v, name, lo, hi, id, why)
% Check of v as a whole number from lo to hi.
if ~(isnumeric(v) && isscalar(v) && isreal(v) && isfinite(v) && v == round(v) && v >= lo && v <= hi)
    error(id, '%s is %s. Set %s in config.m to a whole number from %d to %d: %s.', ...
        name, show(v), name, lo, hi, why);
end
end

function check_logical(v, name, id)
% Check of v as true or false.
if ~(islogical(v) && isscalar(v))
    error(id, '%s is %s. Set %s in config.m to true or false.', name, show(v), name);
end
end

function tf = same_value(a, b)
% True when a equals the fixed value b.
if isempty(b)
    tf = isempty(a) && (isnumeric(a) || iscell(a)) && (isnumeric(b) || iscell(b));
else
    tf = isequal(a, b);
end
end

function s = show(v)
% A value as text for a message.
if ischar(v) || isstring(v)
    s = ['''' char(strjoin(string(v), ' ')) ''''];
elseif (isnumeric(v) || islogical(v)) && numel(v) > 6
    s = sprintf('a %s array of %d values from %s to %s', class(v), numel(v), ...
        num2str(min(double(v(:)))), num2str(max(double(v(:)))));
elseif isnumeric(v) || islogical(v)
    if isempty(v), s = '[]'; else, s = mat2str(v); end
else
    s = ['a value of class ' class(v)];
end
end
