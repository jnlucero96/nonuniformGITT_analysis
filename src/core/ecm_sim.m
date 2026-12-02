function v = ecm_sim(I, OCV, R0, R, tau, dt, vrc0)
%ECM_SIM Simulate a Thevenin equivalent-circuit model over one segment.
%   V = ECM_SIM(I, OCV, R0, R, TAU, DT, VRC0)
%
%   Inputs
%     I           N x 1, A (I > 0 on discharge); I(k) held over [t_k, t_k+1)
%     OCV         N x 1, V
%     R0          N x 1 or scalar
%     R, tau      order x 1, constant per branch; R in ohms, tau in seconds
%     dt          scalar (uniform), or (N-1) x 1. Seconds.
%     vrc0        order x 1, initial branch overpotentials
%
%   Output
%     v    N x 1, V

    N     = numel(I);
    order = size(R, 1);

    if size(tau, 1) ~= order
        error('ecm_sim:sizeMismatch', ...
              'R has %d branches but tau has %d.', order, size(tau, 1));
    end
    if numel(vrc0) ~= order
        error('ecm_sim:sizeMismatch', ...
              'R has %d branches but vrc0 has %d elements.', order, numel(vrc0));
    end
    if any(tau(:) <= 0) || any(~isfinite(tau(:)))
        error('ecm_sim:nonPositiveTau', ...
              ['tau must be finite and strictly positive; got min = %g. A ' ...
               'non-positive tau turns exp(-dt/tau) into a growing ' ...
               'exponential, so this raises rather than returning a ' ...
               'plausible-looking divergence.'], min(tau(:)));
    end

    % dt: a scalar expands; a vector has N-1 elements (from diff(t)).
    if isscalar(dt)
        dtv = dt * ones(N-1, 1);
    else
        dtv = dt(:);
        if numel(dtv) ~= N-1
            error('ecm_sim:dtLength', ...
                  'dt must be scalar or %d elements (one per interval); got %d.', ...
                  N-1, numel(dtv));
        end
    end

    if isscalar(R0);      R0  = R0 * ones(N, 1);      end

    vrc = zeros(N, order);
    for b = 1:order
        vrc(1, b) = vrc0(b);
        Rb  = R(b);
        tb  = tau(b);
        for k = 2:N
            a = exp(-dtv(k-1) / tb);
            vrc(k, b) = a * vrc(k-1, b) + Rb * (1 - a) * I(k-1);
        end
    end

    v = OCV - R0 .* I;
    for b = 1:order
        v = v - vrc(:, b);
    end
end
