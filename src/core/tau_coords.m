function out = tau_coords(mode, varargin)
%TAU_COORDS Ordered, separated time constants from coordinates on the unit cube.
%   W   = TAU_COORDS('window', TAU_MIN, TAU_MAX, ORDER)
%   TAU = TAU_COORDS('forward', S, W)
%
%   MODE     'window' or 'forward'
%   TAU_MIN  scalar, seconds, lower bound of the window
%   TAU_MAX  scalar, seconds, upper bound of the window
%   ORDER    scalar, integer, the number of branches
%   S        ORDER elements (one point) or P x ORDER (a swarm), coordinates on the unit cube
%   W        struct with fields tau_min, tau_max, order, phi_min, phi_max, delta_min;
%            phi_min, phi_max and delta_min on the ln(tau) scale
%   TAU      ORDER x 1 (one point) or P x ORDER (a swarm), seconds; branch 1 is the
%            fastest and branch ORDER the slowest

    switch mode
        case 'window'
            out = local_window(varargin{:});
        case 'forward'
            out = local_forward(varargin{:});
        otherwise
            error('tau_coords:mode', ...
                  'Unknown mode ''%s''. Expected ''window'' or ''forward''.', mode);
    end
end

function w = local_window(tau_min, tau_max, order)
    if ~isscalar(tau_min) || ~isscalar(tau_max) || ~isscalar(order) || ...
       ~(tau_min > 0) || ~(tau_max > tau_min) || order < 1 || order ~= fix(order)
        error('tau_coords:badWindow', ...
              ['Need 0 < tau_min < tau_max and integer order >= 1; got ' ...
               'tau_min = %g, tau_max = %g, order = %g.'], ...
              tau_min, tau_max, order);
    end

    w = struct( ...
        'tau_min',   tau_min, ...
        'tau_max',   tau_max, ...
        'order',     order, ...
        'phi_min',   log(tau_min), ...
        'phi_max',   log(tau_max), ...
        'delta_min', log(4));

    % Feasibility: the range must hold order-1 separations and still leave the
    % anchor somewhere to sit.
    need = (order - 1) * w.delta_min;
    if (w.phi_max - w.phi_min) < need
        error('tau_coords:insufficientRange', ...
              ['tau window [%g, %g] spans %.3f decades but order %d needs ' ...
               '%.3f for %d separations of at least %gx. Widen the window ' ...
               'or reduce the order.'], ...
              tau_min, tau_max, (w.phi_max - w.phi_min)/log(10), order, ...
              need/log(10), order - 1, exp(w.delta_min));
    end
end

function tau = local_forward(s, w)
%LOCAL_FORWARD One point, or a whole swarm.
%   s    ORDER elements (one point) or P x ORDER (a swarm)
%   tau  ORDER x 1 (one point) or P x ORDER (a swarm)
    m = w.order;

    if numel(s) == m
        batch = false;
        s = reshape(s, 1, m);            % 1 x m, so the batch code covers it
    elseif size(s, 2) == m
        batch = true;
    else
        error('tau_coords:sizeMismatch', ...
              ['Window is order %d, so s must have %d elements or be ' ...
               'P x %d; got %s.'], m, m, m, mat2str(size(s)));
    end

    P      = size(s, 1);
    phi    = zeros(P, m);
    hi1    = w.phi_max - (m - 1) * w.delta_min;      % phi_max^(1)
    phi(:,1) = w.phi_min + (hi1 - w.phi_min) * s(:,1);
    for k = 2:m
        cap      = w.phi_max - (m - k) * w.delta_min;  % phi_max^(k)
        d_k      = w.delta_min + (cap - phi(:,k-1) - w.delta_min) .* s(:,k);
        phi(:,k) = phi(:,k-1) + d_k;
    end

    tau = exp(phi);
    if ~batch
        tau = reshape(tau, m, 1);
    end
end
