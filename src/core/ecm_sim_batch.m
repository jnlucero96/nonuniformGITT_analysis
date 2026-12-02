function v = ecm_sim_batch(I, OCV, R0, R, tau, dt, vrc0)
%ECM_SIM_BATCH Exact zero-order-hold terminal voltage for a whole swarm at once.
%   V = ECM_SIM_BATCH(I, OCV, R0, R, TAU, DT, VRC0)
%
%   Inputs
%     I           N x 1, A (I > 0 on discharge)
%     OCV         N x 1, V
%     R0          N x 1 or scalar
%     R, tau      P x order, constant per particle; R in ohms, tau in seconds
%     dt          (N-1) x 1, s, the intervals of the segment
%     vrc0        order x 1, the initial branch overpotentials, shared by
%                 every particle
%
%   Output
%     v           N x P, V

    N     = numel(I);
    P     = size(R, 1);
    order = size(R, 2);

    if ~isequal(size(tau), size(R))
        error('ecm_sim_batch:sizeMismatch', ...
              'R is %s but tau is %s; both must be P x order.', ...
              mat2str(size(R)), mat2str(size(tau)));
    end
    if numel(vrc0) ~= order
        error('ecm_sim_batch:sizeMismatch', ...
              'R has %d branches but vrc0 has %d elements.', order, numel(vrc0));
    end
    if any(tau(:) <= 0) || any(~isfinite(tau(:)))
        error('ecm_sim_batch:nonPositiveTau', ...
              ['tau must be finite and strictly positive; got min = %g. A ' ...
               'non-positive tau turns exp(-dt/tau) into a growing ' ...
               'exponential, so this raises rather than returning a ' ...
               'plausible-looking divergence.'], min(tau(:)));
    end

    dtv = dt(:);
    if numel(dtv) ~= N-1
        error('ecm_sim_batch:dtLength', ...
              'dt must have %d elements (one per interval); got %d.', N-1, numel(dtv));
    end

    if isscalar(R0); R0 = R0 * ones(N, 1); end

    % The distinct intervals. ia maps each interval back to its column of the
    % decay table, so the recursion indexes the table.
    [ud, ~, ia] = unique(dtv);

    % Accumulated as P x N: one timestep is then a contiguous column.
    vP = repmat((OCV - R0 .* I).', P, 1);

    for b = 1:order
        A  = exp(-ud.' ./ tau(:,b));        % P x nUnique
        B  = R(:,b) .* (1 - A);             % P x nUnique, the input gain
        vb = vrc0(b) * ones(P, 1);
        % Sample 1 carries the initial condition, as ECM_SIM's
        % vrc(1,b) = vrc0(b) does before its own loop starts at k = 2.
        vP(:,1) = vP(:,1) - vb;
        for k = 2:N
            j  = ia(k-1);
            vb = A(:,j) .* vb + B(:,j) * I(k-1);
            vP(:,k) = vP(:,k) - vb;
        end
    end

    v = vP.';
end
