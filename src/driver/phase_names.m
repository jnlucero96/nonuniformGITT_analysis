function names = phase_names()
%PHASE_NAMES The Phases of the pipeline, in the order they run.
%
%   NAMES = PHASE_NAMES()
%
%   NAMES  row cell array of char: captest, ocv, identify, assemble, plots

names = {'captest', 'ocv', 'identify', 'assemble', 'plots'};
end
