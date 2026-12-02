function S = production_settings()
%PRODUCTION_SETTINGS The identification settings the shipped results were computed with.
%
%   S = PRODUCTION_SETTINGS()
%
%   S  struct with the fields
%        swarm_size      particles of the particle swarm per GITT step
%        max_iterations  iteration limit of the particle swarm per GITT step
%        seed_base       base of the random seeds
%        cost_weight     'time' (weights by elapsed time) or 'sample' (weights every sample equally)

S = struct('swarm_size', 600, 'max_iterations', 300, 'seed_base', 20260914, ...
    'cost_weight', 'time');
end
