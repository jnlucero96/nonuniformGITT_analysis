% Settings of the identification run. Each setting is one assignment with one comment line above it.
cfg = struct();

%% run
% Arbin channels to process: Channel 1 is Cell 2 of the study and Channel 2 is Cell 1 [channel numbers].
cfg.channels = [1 2];
% Phases to recompute from their inputs, any of 'captest' 'ocv' 'identify' 'assemble'; empty reuses the stored results [phase names].
cfg.recompute = {};
% Shows each figure after its PDF is written when true; when false the plots Phase closes it [logical].
cfg.show_figures = false;
% Runs the identification over GITT steps on a parallel pool when true [logical].
cfg.use_parallel = true;
% Upper limit on parallel pool workers; Inf takes the pool size [workers].
cfg.max_workers = Inf;

%% identification
% Particles of the particle swarm per GITT step [particles].
cfg.swarm_size = 600;
% Iteration limit of the particle swarm per GITT step [iterations].
cfg.max_iterations = 300;
% Base of the random seeds; the seed of a GITT step is seed_base plus the index of the step [integer].
cfg.seed_base = 20260914;
% Weighting of the cost over a segment: 'time' weights by elapsed time, 'sample' weights every logged sample equally [name].
cfg.cost_weight = 'time';

%% folders
% Folder holding the processed test files Channel_<channel>_<discharge|charge>_<C50|GITT>.mat, each with the variables time, I, v, SOC and Q [path, relative to the package root].
cfg.data_dir = 'data/processed';
% Folder holding the stored results and the cache of identified stages [path, relative to the package root].
cfg.results_dir = 'results';
% Folder receiving the figure PDFs [path, relative to the package root].
cfg.figures_dir = 'figures';

%% experiment
% Nominal capacity of the cells [Ah].
cfg.nominal_capacity_Ah = 3.0;
% Fractions of the signal energy to retain when the sampling criterion reads the required bandwidth [fraction of total energy].
cfg.alpha = 0.3:0.005:1.00;

%% figures
% Each figure below is built and written to figures_dir as <name>.pdf when true and skipped when false [logical].
% C/50 discharge voltage against time and SOC, with zoomed insets.
cfg.figures.c50_time_soc = true;
% Frequency analysis of the C/50 curve and the sampling step that retains a given energy fraction.
cfg.figures.freq_anal = true;
% pOCV and GITT OCV of Cell 1 with the GITT sampling grid and a uniform grid.
cfg.figures.ocv_experim_cell1 = true;
% Current and voltage against time during the GITT sequence.
cfg.figures.gitt_time_profiles = true;
% The OCV sampling criterion applied to the C/50 discharge of Cell 1, from the pOCV to the non-uniform GITT OCV.
cfg.figures.method_overview_cell1_no_h = true;
% Ohmic resistance, polarization resistances and time constants of Cell 1 against SOC, each with the distribution of its values.
cfg.figures.r0_rc_combined_cell1 = true;
% Measured and simulated voltage of selected GITT steps of Cell 1.
cfg.figures.time_sim_res_cell1 = true;
% Differences: OCV hysteresis of Cell 1, its ohmic resistance, polarization resistances and time constants in both directions, and the sampling grid of Cell 1 on the GITT OCV of Cell 2.
cfg.figures.appendix_differences_r0 = true;
