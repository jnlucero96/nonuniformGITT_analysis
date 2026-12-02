function S = stage_table()
%STAGE_TABLE The PSO stages and the R0 stages, as data.
%   S = STAGE_TABLE()
%
%   S  table, one row per stage, the same set of stages for each direction
%      (charge 'ch', discharge 'dis')
%
%   Columns
%     variant          char
%     order            double; RC branches this stage's PSO call fits, order 0
%                       for an R0 stage
%     direction        'ch' | 'dis'
%     window           'pulse' | 'relax' | 'joint'
%     id_type          double; cost selector, the model order of the cost
%                       simulation
%     soc_init_offset  'head' = (1:end-1), 'tail' = (2:end)
%     lb, ub           bounds on the UNIT BOX, interleaved
%                       [x_R1 s_1 x_R2 s_2 ...]: zeros and ones; numel(lb) is
%                       2*order
%     tau_window       [tau_min tau_max], seconds; empty on the order-0 R0 rows
%     R_log            [L U], log10 bounds on R; empty on the order-0 R0 rows
%     vrc0_rule        'zeros', 'v1_from_data' or 'n/a'; initial condition for
%                       the POST-FIT simulation
%     ocv_interp       interp1 method for the SOC -> OCV interpolation:
%                      'pchip' for single_ch_joint and single_dis_joint;
%                      'linear' for every other row
%     cost_inputs      'direct', 'relax_rebaselined' or 'n/a'; what the PSO
%                       OBJECTIVE is fed
%     consumed         logical; true if the stage's output reaches the
%                       assembled parameter set

    % particleswarm searches the UNIT BOX. The physical bounds are carried by
    % the decode windows below: R = 10^(x*(U-L)+L) over R_log, and tau through
    % TAU_COORDS over tau_window. The upper bound of R_log is not lowered,
    % because identified R values in the shipped parameters files sit on it.
    lbS = zeros(1, 2);   ubS = ones(1, 2);
    lbD = zeros(1, 4);   ubD = ones(1, 4);
    lbT = zeros(1, 6);   ubT = ones(1, 6);

    % One tau window at every order. tau_max lies well beyond the length of a
    % relaxation, past which a time constant is an unobservable straight-line
    % drift.
    tauW = [1, 1e5];
    Rlog = [-4, 1];

    %        variant suffix   order window    id_type offset   lb   ub   vrc0_rule       consumed  ocv_interp  cost_inputs  tau_window  R_log
    spec = { ...
        'single_%s_pulse',    1, 'pulse', 1, 'head',  lbS, ubS, 'v1_from_data', true,  'linear', 'direct', tauW, Rlog
        'single_%s_relax',    1, 'relax', 1, 'tail',  lbS, ubS, 'v1_from_data', true,  'linear', 'relax_rebaselined', tauW, Rlog
        'single_%s_joint',    1, 'joint', 1, 'head',  lbS, ubS, 'v1_from_data', false, 'pchip', 'direct', tauW, Rlog
        'double_%s_joint',    2, 'joint', 2, 'head',  lbD, ubD, 'zeros',        true,  'linear', 'direct', tauW, Rlog
        'triple_%s_joint',    3, 'joint', 3, 'head',  lbT, ubT, 'zeros',        false, 'linear', 'direct', tauW, Rlog
        };

    r0spec = { ...
        'R0_%s_pulses', 'pulse', 'head'
        'R0_%s_relax',  'relax', 'tail'
        };

    rows = {};
    for d = {'ch', 'dis'}
        dir = d{1};
        for k = 1:size(spec, 1)
            rows(end+1, :) = { sprintf(spec{k,1}, dir), spec{k,2}, dir, spec{k,3}, ...
                               spec{k,4}, spec{k,5}, spec{k,6}, spec{k,7}, spec{k,8}, ...
                               spec{k,9}, spec{k,10}, spec{k,11}, spec{k,12}, ...
                               spec{k,13} }; %#ok<AGROW>
        end
        for k = 1:size(r0spec, 1)
            % R0 is the instantaneous jump abs(dv)/abs(dI) at a segment's first
            % sample and is never optimized, so a PSO walk has nothing to do
            % here: lb and ub are [], and IDENTIFY_ECM_STAGE refuses the row on
            % its order.
            % ocv_interp is 'linear': these rows never reach an
            % OCV interpolation, so the value is inert, and 'linear' avoids
            % giving the column a second sentinel meaning.
            % cost_inputs is 'n/a', matching vrc0_rule -- R0 is never
            % optimized, so there is no objective to feed.
            % tau_window and R_log are [] here for the same reason lb and ub
            % are: an R0 row is never decoded, so it has no coordinate box and
            % no window to decode one through.
            rows(end+1, :) = { sprintf(r0spec{k,1}, dir), 0, dir, r0spec{k,2}, ...
                               0, r0spec{k,3}, [], [], 'n/a', true, ...
                               'linear', 'n/a', [], [] }; %#ok<AGROW>
        end
    end

    % cell2table delivers the column types listed above: order and id_type are
    % double, and consumed is logical, because every cell within each of those
    % columns holds a scalar of the same class. The other columns hold
    % variable-length char or numeric-array payloads (lb/ub and the vrc0_rule
    % strings differ in length between rows) and stay cell.
    S = cell2table(rows, 'VariableNames', ...
        {'variant','order','direction','window','id_type', ...
         'soc_init_offset','lb','ub','vrc0_rule','consumed', ...
         'ocv_interp','cost_inputs','tau_window','R_log'});
end
