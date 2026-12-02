# Code & data supporting "Frequency-Domain Design of Battery Characterization Experiments for Modeling Lithium Iron Phosphate Batteries"

This folder identifies a second-order equivalent circuit model (ECM) of two lithium iron phosphate (LFP) cells 
from Arbin test data and draws the eight MATLAB figures of the study. 
It holds the processed experimental data, the code, and the results that the code computes from them. 
The processed experimental data are eight MAT files, one for each of the four parts of the two tests of each cell (see "Processed experimental data"). 
Each file holds the time, current, voltage, state of charge (SOC) and capacity `Q` of its part.

`main.m` runs the pipeline; `config.m` holds every setting a user changes.


## Requirements

- MATLAB R2026b
- The products below. `main` checks them before it does any work and names each missing product with the Phase that needs it. 
The list is the one that `matlab.codetools.requiredFilesAndProducts` reports for the Phase scripts, the figure scripts and the functions they call.

| Product | Needed by | Why |
|---|---|---|
| Statistics and Machine Learning Toolbox | `plots`, when `r0_rc_combined_cell1` is switched on (the default) | `ksdensity`, in that figure |
| Optimization Toolbox | `identify` | `optimoptions` |
| Global Optimization Toolbox | `identify` | `particleswarm` |
| Parallel Computing Toolbox | `identify`, when `use_parallel` is `true` | `parpool` and `gcp`, for the pool that runs the GITT steps |

`captest`, `ocv` and `assemble` need MATLAB only. With `use_parallel = false`, `identify`
runs its GITT steps one after another and needs no Parallel Computing Toolbox.

## Quick start

`main.m` is a script. In MATLAB, open `main.m` in the editor and press Run, or make the
package folder the current folder and type

```matlab
main
```

`main` prints its plan, runs the `plots` Phase on the shipped results, and writes eight PDFs into `figures/`. 

`main` also runs from any other current folder once the package folder is on the path:

```matlab
addpath('/path/to/lfp_paper_identification')
main
```

## Folder layout

```
README.md        this file
main.m           the entry point
config.m         the settings
src/driver/      configuration, plan of the run, toolbox check, lock, results folder, script
                 runner, and the names, paths and loader of the processed experimental data
src/phases/      one script per Phase: phase_captest.m ... phase_plots.m
src/figures/     one script per figure, fig_<name>.m, and the plotting functions they call
src/core/        model simulation, cost, identification, stage table, stage cache, assembly,
                 the pulses and relaxations of a GITT test (gitt_segments), one GITT run with
                 its OCV grid (load_gitt_run), and the analysis functions the figures call:
                 coarse_grid_runs, ocv_hysteresis, transplanted_grid, soc_step_from_energy,
                 replay_gitt_step, published_rmse
data/processed/  the eight processed experimental data files (.mat) that the Phases and the figures read
results/         the shipped results: params/, cache/ and the marker file .shipped_results
figures/         the PDFs that main writes; as shipped, drawn from the shipped results
.gitignore       the folders git leaves out: /data/, /results/, /figures/
```

## The Phases and their order

| Phase | Reads | Writes into `results_dir` | Runs |
|---|---|---|---|
| `captest` | the processed files `discharge_C50` and `charge_C50` | `params/..._pseudoOCV.mat` | once per Channel |
| `ocv` | the processed files `charge_GITT` and `discharge_GITT` | `params/..._OCV.mat` | once per Channel |
| `identify` | the GITT OCV file; time, current and voltage of the processed files `charge_GITT` and `discharge_GITT` | `cache/<N>_full_<stage>.mat`, 14 stage cache entries per Channel | once; loops over `channels` |
| `assemble` | the 10 stage cache entries of the Channel that the parameters file takes | `params/..._ECM_parameters_PSO_def.mat` | once per Channel |
| `plots` | the results and the processed files the figures read (see "Figures and the Phases they read") | the PDFs, into `figures_dir` | once, always |

## Settings in `config.m`

`config.m` is a script of plain assignments that defines the struct `cfg`, with one comment line above each setting. The groups below are those of the file.

**run**

| Setting | Default | What it does | Acts |
|---|---|---|---|
| `channels` | `[1 2]` | the Arbin channels that `captest`, `ocv`, `identify` and `assemble` process, and whose processed files `main` checks in `data_dir` before any Phase; the figures read their own Channels, and for a Channel not in `channels` they read the results that `results_dir` holds | every run (the check of `data_dir`); in a Phase, when that Phase runs |
| `recompute` | `{}` | the Phases to compute again from their inputs | every run |
| `show_figures` | `false` | `true` shows each figure after its PDF is written; figures are built invisible either way | every run |
| `use_parallel` | `true` | runs the GITT steps of `identify` on a parallel pool | recompute only (`identify`) |
| `max_workers` | `Inf` | upper limit on the workers of that pool; `Inf` takes the pool size | recompute only (`identify`) |

**identification**

| Setting | Default | What it does | Acts |
|---|---|---|---|
| `swarm_size` | `600` | particles of the particle swarm per GITT step | recompute only (`identify`) |
| `max_iterations` | `300` | iteration limit of the particle swarm per GITT step | recompute only (`identify`) |
| `seed_base` | `20260914` | the seed of a GITT step is `seed_base` plus the index of the step | recompute only (`identify`) |
| `cost_weight` | `'time'` | `'time'` weights the cost over a segment by elapsed time, `'sample'` weights every logged sample equally | recompute only (`identify`) |

These four defaults are the settings that produced the shipped results (`production_settings`). 
After a run of `identify` with other values, the `plots` Phase prints the values recorded in the stage cache entries and marks the ones that differ.

**folders** (a relative path is read from the package folder). `results_dir` and `figures_dir` are each read as the location they name, the canonical path. 

| Setting | Default | What it does | Acts |
|---|---|---|---|
| `data_dir` | `'data/processed'` | the folder of the processed experimental data, `Channel_<N>_<test>.mat` (see "Processed experimental data"), which the Phases and the figures read | every run |
| `results_dir` | `'results'` | the folder every Phase reads its stored results from and writes them into; the default is the shipped folder, which a run reads and does not write | every run |
| `figures_dir` | `'figures'` | the folder that receives the PDFs; it may not lie inside the shipped results folder | every run |

**experiment**

| Setting | Default | What it does | Acts |
|---|---|---|---|
| `nominal_capacity_Ah` | `3.0` | nominal capacity of the cells [Ah]; read by the figures `freq_anal` and `method_overview_cell1_no_h`: the C-rate of the C/50 profile is its current over this capacity, so the SOC steps of the sampling criterion are fractions of it. Fixed values that do not follow it: in `freq_anal`, the 0.06 A profile current, the 0.5 % reference line with its label, and the alpha printed for that line; in `method_overview_cell1_no_h`, the 0.06 A profile current and the adopted SOC step of 0.5 % | every run |
| `alpha` | `0.3:0.005:1.00` | fractions of the signal energy that the sampling criterion retains; read by the figure `freq_anal`, which draws the SOC step against each fraction | every run |

**figures**: one logical per figure, `cfg.figures.<name>`. A figure set to `false` is not drawn and no PDF of it is written.

### Worked example: identify again into a new folder

Set in `config.m`

```matlab
cfg.recompute = {'identify', 'assemble'};
cfg.results_dir = 'results_run1';
```

and run `main`.  `main` then

1. prints the plan: `captest` and `ocv` reused, `identify` and `assemble` (both
   Channels) recomputed, `plots` run;
2. creates `results_run1/` next to `results/` and copies the shipped results into it, without
   the stage cache entries of Channels 1 and 2;
3. runs `identify` for Channels 1 and 2: the 10 fitted stages of each Channel, each over all
   of its GITT steps, and the 4 R0 stages, which are computed directly;
4. runs `assemble` for each Channel, which writes the parameters file;
5. runs `plots`, which draws the eight figures into `figures/`.

With `cfg.channels = 1` as well, `identify` and `assemble` run for Channel 1 only. The copy then
keeps the 14 stage cache entries and the parameters file of Channel 2, and the figures read
Channel 2 from them.

`identify` prints the iteration table of every particle swarm, one line per iteration
(`'Display', 'iter'` in `src/core/pso_options.m`), also when the GITT steps run on the pool. 

## Shipped results

`results/` holds 34 files and the marker file `.shipped_results`: 6 in `params/` and 28 in `cache/`.

| Files | Count | What each holds |
|---|---|---|
| `params/new_data_Arbin_Channel_<N>_pseudoOCV.mat` | 2 | the pseudo-OCV curves: SOC and terminal voltage of the C/50 discharge and the C/50 charge test, as the processed files `discharge_C50` and `charge_C50` hold them (4 variables) |
| `params/new_data_Arbin_Channel_<N>_OCV.mat` | 2 | the GITT OCV: SOC and voltage at the end of each relaxation, and the capacity `Q` of the GITT test, in charge and in discharge (6 variables). Channel 2: 71 charge and 70 discharge samples; Channel 1: 71 and 78 |
| `params/new_data_Arbin_Channel_<N>_ECM_parameters_PSO_def.mat` | 2 | the parameters file (30 variables): R0 with its SOC at the rising and falling edges of the pulses, in both directions; R1 and tau1 of the first-order fits of pulse and relaxation; R1, R2, tau1, tau2 of the second-order fit of pulse and relaxation together; the SOC of each GITT step of each fit |
| `cache/<N>_full_<stage>.mat` | 28 | the stage cache, 14 entries per Channel: 4 R0 stages, 6 first-order stages (pulse, relaxation, and both together, per direction), 2 second-order and 2 third-order stages (pulse and relaxation together, per direction). A fitted entry holds SOC, R, tau and the RMSE per step, an R0 entry SOC and R0; each records the settings of the run in `provenance`. The field `provenance.config_overrides` lists the settings that differ from `production_settings`, and is empty in the shipped entries; the package records the list and does not read it |

A recompute writes the same variables into each file as the shipped file holds.
Resistances are in Ω, time constants in s, SOC is a unitless fraction from 0 to 1, voltage is in volts, and current is in ampere. 

## Channel and Cell

File names keep the Arbin channel numbers. The figures and the text of the study number the
cells the other way round:

| Arbin channel (file names) | Label in the Arbin test names | Cell of the study (figures) |
|---|---|---|
| Channel 2 | `C2` | Cell 1 |
| Channel 1 | `C1` | Cell 2 |

The figures whose names end in `_cell1` show Channel 2. Channel 1 enters the figures only through its GITT OCV, 
in panel (e) of `appendix_differences_r0`.

## Processed experimental data

`data/processed/` holds eight files, one per part and Channel, named `Channel_<N>_<test>.mat` with `<N>` 1 or 2 
and `<test>` one of `discharge_C50`, `charge_C50`, `discharge_GITT` and `charge_GITT`. 

| File | Samples, Channel 1 | Samples, Channel 2 | `Q` [Ah], Channel 1 | `Q` [Ah], Channel 2 |
|---|---|---|---|---|
| `discharge_C50` | 1 885 408 | 1 883 873 | 3.1424 | 3.1380 |
| `charge_C50` | 189 389 | 188 983 | 3.1566 | 3.1510 |
| `charge_GITT` | 1 351 612 | 1 343 104 | 3.1567 | 3.1472 |
| `discharge_GITT` | 1 461 437 | 1 330 794 | 3.1488 | 3.1397 |

`SOC` and `Q` come from the running trapezoid sum of the file's own current, started at its first sample, 
with the current counted positive in the direction of the test: 
`Ah = cumtrapz(time/3600, I)` in discharge and `Ah = cumtrapz(time/3600, -I)` in charge.
In discharge `SOC = 1 - Ah/Q`, in charge `SOC = Ah/Q`.

Every file holds the same five variables, is saved with the `-v7` option of `save`, and is read-only:

| Variable | Content |
|---|---|
| `time` | test time of the tester [s], as the tester logged it, not shifted to start at zero, column |
| `I` | current [A], positive in discharge, column |
| `v` | terminal voltage [V], column |
| `SOC` | state of charge [fraction], column |
| `Q` | capacity that the test itself measures [Ah], scalar |

## Figures and the Phases they read

All figures read Channel 2 (Cell 1), except where the table names Channel 1.

| Figure | Reads | Phases |
|---|---|---|
| `c50_time_soc` | time, current and voltage of the processed file `discharge_C50` | none |
| `freq_anal` | time and voltage of the processed file `discharge_C50`; `nominal_capacity_Ah`, `alpha` | none |
| `ocv_experim_cell1` | pseudo-OCV file, GITT OCV file | `captest`, `ocv` |
| `gitt_time_profiles` | time, current and voltage of the processed file `discharge_GITT` | none |
| `method_overview_cell1_no_h` | time and voltage of the processed file `discharge_C50`; GITT OCV file; `nominal_capacity_Ah` | `ocv` |
| `r0_rc_combined_cell1` | parameters file | `assemble` |
| `time_sim_res_cell1` | time, current and voltage of the processed file `discharge_GITT`; GITT OCV file; parameters file; the stage cache entry `2_full_double_dis_joint.mat` | `ocv`, `identify`, `assemble` |
| `appendix_differences_r0` | GITT OCV of Channels 2 and 1; parameters file | `ocv`, `assemble` |