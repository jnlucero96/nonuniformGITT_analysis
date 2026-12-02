function [R, tau] = ecm_decode(x, order, tau_window, R_log)
%ECM_DECODE Map particleswarm's unit-cube coordinates to physical ECM branches.
%   [R, TAU] = ECM_DECODE(X, ORDER, TAU_WINDOW, R_LOG)
%
%   Inputs
%     X           1 x 2*ORDER or 2*ORDER x 1 (one point), or P x 2*ORDER (a
%                 swarm), coordinates on the unit cube; interleaved [x_R1, s_1,
%                 x_R2, s_2, ...]: the odd slots hold the resistance
%                 coordinates and the even slots the branch-shape coordinates
%     ORDER       the number of RC branches
%     TAU_WINDOW  struct with field order
%     R_LOG       [L U], log10 bounds on R
%
%   Outputs
%     R    ORDER x 1, ohms (P x ORDER for a swarm)
%     TAU  ORDER x 1, seconds, ascending (P x ORDER for a swarm)

    if numel(x) == 2*order
        batch = false;
        x = reshape(x, 1, 2*order);      % 1 x 2*order, so one path covers both
    elseif size(x, 2) == 2*order
        batch = true;                     % P x 2*order, a whole swarm
    else
        error('ecm_decode:sizeMismatch', ...
              'Order %d needs %d coordinates; got %d.', order, 2*order, numel(x));
    end
    if tau_window.order ~= order
        error('ecm_decode:windowOrder', ...
              ['tau_window is order %d but ecm_decode was called at order ' ...
               '%d. A window built for a different order has different ' ...
               'separation headroom and would silently rescale every tau.'], ...
              tau_window.order, order);
    end

    xR = x(:, 1:2:2*order);               % P x order
    s  = x(:, 2:2:2*order);               % P x order

    L = R_log(1);
    U = R_log(2);
    R = 10 .^ (xR * (U - L) + L);

    tau = tau_coords('forward', s, tau_window);

    if ~batch
        % A single point returns ORDER x 1. tau_coords already returns that
        % shape; R is reshaped to match it.
        R = reshape(R, order, 1);
    end
end
