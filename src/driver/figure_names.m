function names = figure_names()
%FIGURE_NAMES The figures of the package, in the order of config.m.
%
%   NAMES = FIGURE_NAMES()
%
%   NAMES  row cell array of char; each name is a field of cfg.figures and the name of the PDF
%          written to cfg.figures_dir

names = {'c50_time_soc', 'freq_anal', 'ocv_experim_cell1', 'gitt_time_profiles', ...
    'method_overview_cell1_no_h', 'r0_rc_combined_cell1', 'time_sim_res_cell1', ...
    'appendix_differences_r0'};
end
