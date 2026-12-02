function [dSOC, info] = soc_step_from_energy(t_vec, v_vec, i_vec, socLim, alpha, Q_c)
%SOC_STEP_FROM_ENERGY SOC step that retains a fraction of a profile's energy.
%   [DSOC, INFO] = SOC_STEP_FROM_ENERGY(T_VEC, V_VEC, I_VEC, SOCLIM, ALPHA, Q_C)
%
%   t_vec, v_vec, i_vec : time [s], voltage [V] and current [A] of the profile
%   socLim              : SOC window in percent, [lower upper]
%   alpha               : target energy fraction
%   Q_c                 : capacity [Ah] that defines the C-rate c, and so the
%                         SOC unit of dSOC
%   dSOC                : SOC step as a fraction
%   info (optional)     : struct, the intermediates dSOC is computed from: c,
%                         and on the uniform grid tu, vu, soc (1 at
%                         the first sample and 0 at the last: the cell's SOC for
%                         a full discharge and 1 minus the cell's SOC for a full
%                         charge); in_window, soc_window, x (zero-mean voltage
%                         over the SOC window), f, e, Ecum, f_alpha, f_desired

t  = t_vec(:);
dt = mean(diff(t));                   % sampling interval [s]
tu = (t(1):dt:t(end)).';
vu = interp1(t, v_vec(:), tu);
iu = abs(interp1(t, i_vec(:), tu));
fs = 1/dt;                            % sampling frequency [Hz]
cc  = cumtrapz(tu, iu);               % charge throughput [As]
c   = mean(iu)/Q_c;                   % C-rate of the segment [1/h]
soc = 1 - cc/cc(end);
w = soc >= socLim(1)/100 & soc <= socLim(2)/100;
x = vu(w) - mean(vu(w));
N = numel(x);
V = fft(x);                           % non-normalized DFT
M = floor(N/2);                       % highest one-sided bin index
e = abs(V(1:M+1)).^2;
if mod(N,2) == 0                      % DC and Nyquist have no counterpart
    e(2:end-1) = 2*e(2:end-1);
else                                  % no Nyquist bin for odd N
    e(2:end)   = 2*e(2:end);
end
f    = (0:M).'*fs/N;                  % one-sided frequency grid [Hz]
Ecum = cumsum(e);                     % the factor dt/N cancels in the ratio
Etgt = alpha*Ecum(end);
m    = find(Ecum >= Etgt, 1, 'first');
if m == 1                             % linear interpolation between bins
    f_alpha = f(1);
else
    f_alpha = f(m-1) + (Etgt - Ecum(m-1))/(Ecum(m) - Ecum(m-1))*(f(m) - f(m-1));
end
f_desired = 2*f_alpha;                % Nyquist-Shannon condition
dSOC      = c/(3600*f_desired);       % SOC step corresponding to 1/f_desired, scaled
if nargout > 1                        % intermediates, for plots only
    info = struct('c', c, 'tu', tu, 'vu', vu, ...
                  'soc', soc, 'in_window', w, 'soc_window', soc(w), ...
                  'x', x, 'f', f, 'e', e, 'Ecum', Ecum, ...
                  'f_alpha', f_alpha, 'f_desired', f_desired);
end
end
