function rmse_time = published_rmse(channel, direction, cfg)
%PUBLISHED_RMSE The per-segment voltage RMSE of the fit the parameters file holds.
%   RMSE_TIME = PUBLISHED_RMSE(CHANNEL, DIRECTION, CFG)
%
%   CHANNEL    number of an Arbin channel of the study, scalar 1 or 2
%   DIRECTION  'ch' or 'dis'
%   CFG        struct with field cache_dir (path, the folder of the stage cache)
%   RMSE_TIME  1 x n, volts; the time-weighted RMSE of every GITT step of the
%              double_<DIRECTION>_joint stage of channel CHANNEL; n includes the
%              last step of the run, as the parameters file's
%              SOC_RC_double_*_joint does

    if nargin < 3 || isempty(cfg)
        error('published_rmse:cfg', ...
              'Pass the configuration as the third argument: published_rmse(channel, direction, cfg).');
    end
    assert(ismember(direction, {'ch', 'dis'}), 'published_rmse:direction', ...
           'DIRECTION must be ''ch'' or ''dis'', not ''%s''.', direction);

    variant = sprintf('double_%s_joint', direction);
    entry   = fullfile(cfg.cache_dir, sprintf('%d_full_%s.mat', channel, variant));
    paramsFile = result_file(cfg, channel, 'parameters');
    if ~isfile(entry)
        error('published_rmse:noEntry', 'No stage cache entry %s.', entry);
    end

    S = load(entry, 'res');
    res = S.res;

    G = load(paramsFile, ['R1_' variant], ['R2_' variant], ['tau1_' variant], ...
                         ['tau2_' variant], ['SOC_RC_' variant]);
    same = isequal(res.R(1,:),   G.(['R1_'   variant])(:).') && ...
           isequal(res.R(2,:),   G.(['R2_'   variant])(:).') && ...
           isequal(res.tau(1,:), G.(['tau1_' variant])(:).') && ...
           isequal(res.tau(2,:), G.(['tau2_' variant])(:).') && ...
           isequal(res.SOC(:).', G.(['SOC_RC_' variant])(:).');
    if ~same
        error('published_rmse:otherFit', ...
              ['%s does not hold the fit in %s (R, tau or SOC differ), so its ' ...
               'RMSE would not belong to the parameters in that file.'], entry, paramsFile);
    end

    rmse_time = res.rmse_time(:).';
end
