function [res, hit] = stage_cache(key, thunk, cfg)
%STAGE_CACHE Read a cached stage result, or compute and store one.
%   [RES, HIT] = STAGE_CACHE(KEY, THUNK, CFG)
%
%   KEY    struct with fields channel, ocv_grid, variant
%   THUNK  function handle, evaluated as THUNK(); returns RES
%   CFG    struct with fields
%            cache_dir       path, the folder of the stage cache
%            swarm_size      particles
%            max_iterations  iterations
%            seed_base       integer
%            ocv_grid        'full'
%            profile         'production'
%            cost_weight     name; 'time' weights by elapsed time, 'sample'
%                            weights every logged sample equally
%   RES    struct with field provenance, a struct with the fields swarm_size,
%          max_iterations, seed_base, ocv_grid, profile, cost_weight
%   HIT    logical; true when the result came from the cache

    if ~isfolder(cfg.cache_dir); mkdir(cfg.cache_dir); end
    f = fullfile(cfg.cache_dir, ...
                 sprintf('%d_%s_%s.mat', key.channel, key.ocv_grid, key.variant));

    % cost_weight is watched because 'sample' and 'time' are different
    % objectives with different optima: an entry fit under one and served to a
    % run asking for the other is a silently wrong result. An entry without a
    % cost_weight field reads as differing and raises, because nothing in the
    % entry says which objective it was fit to.
    %
    % max_workers and use_parallel are deliberately NOT watched. The step loop
    % is independent and individually seeded, so neither can change a number.
    watched = {'swarm_size', 'max_iterations', 'seed_base', 'ocv_grid', ...
               'profile', 'cost_weight'};

    if isfile(f)
        try
            listed = whos('-file', f);
            assert(any(strcmp({listed.name}, 'res')), 'stage_cache:noRes', ...
                   'The file holds no variable res.');
            S = load(f, 'res');
        catch err
            error('stage_cache:unreadableEntry', ...
                  'Cache entry %s cannot be loaded (%s). It is cut short, damaged or not readable: move the file aside, then run again.', ...
                  f, err.message);
        end
        if isfield(S.res, 'provenance')
            p = S.res.provenance;
        else
            p = struct();   % nothing to compare against; every watched field "differs"
        end
        differs = {};
        for k = 1:numel(watched)
            w = watched{k};
            if ~isfield(p, w) || ~isequal(p.(w), cfg.(w))
                differs{end+1} = w; %#ok<AGROW>
            end
        end
        if isempty(differs)
            res = S.res;
            hit = true;
            return
        end
        error('stage_cache:provenanceMismatch', ...
              ['Cached %s does not match the current configuration (%s differ). ' ...
               'Not recomputing and not trusting it. Inspect %s, then either ' ...
               'change the settings that config.m sets to match it, or move the file aside.'], ...
              key.variant, strjoin(differs, ', '), f);
    end

    res = thunk();
    save(f, 'res', '-v7.3');          % raw result to disk before any post-processing
    hit = false;
end
