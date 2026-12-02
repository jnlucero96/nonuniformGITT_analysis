%% settings
if ~exist('cfg', 'var') || isempty(cfg)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(root);
    addpath(genpath(fullfile(root, 'src')));
    cfg = load_config(root);
end
if ~exist('channel', 'var') || isempty(channel)
    channel = 2;
end

%% check inputs
% Phase assemble builds the definitive parameters file of one Channel from the stage cache entries
% that the identify Phase stores. The file holds the variables of the rows of the stage table that
% are marked as consumed, so those are the inputs.
assert_writable_results(cfg);
stages = stage_table();
variants = stages.variant(stages.consumed)';
entryFiles = cell(1, numel(variants));
for k = 1:numel(variants)
    entryFiles{k} = fullfile(cfg.cache_dir, ...
        sprintf('%d_%s_%s.mat', channel, cfg.ocv_grid, variants{k}));
end
missing = find(~cellfun(@isfile, entryFiles), 1);
if ~isempty(missing)
    error('phase_assemble:inputsMissing', ...
        ['The cache entry %s of Channel %d does not exist. Create it with the identify Phase ' ...
         'for this Channel, or restore the cache folder.'], entryFiles{missing}, channel);
end

%% assemble
assert_writable_results(cfg);
parametersFile = result_file(cfg, channel, 'parameters');
if ~isfolder(fileparts(parametersFile))
    mkdir(fileparts(parametersFile));
end
assemble_params(channel, cfg);
