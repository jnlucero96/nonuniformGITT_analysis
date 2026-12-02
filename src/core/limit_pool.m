function limit_pool(max_workers)
%LIMIT_POOL Ensure the parallel pool has at most MAX_WORKERS workers.
%   LIMIT_POOL(MAX_WORKERS)
%
%   MAX_WORKERS  workers; Inf leaves the pool alone

    if isinf(max_workers)
        return
    end

    p = gcp('nocreate');
    if isempty(p)
        parpool(max_workers);
    elseif p.NumWorkers > max_workers
        fprintf(['  limit_pool: replacing the %d-worker pool with %d ' ...
                 '(max_workers).\n'], p.NumWorkers, max_workers);
        delete(p);
        parpool(max_workers);
    end
end
