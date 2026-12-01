# Results

MATLAB saves its results here. Git ignores everything in this folder except this file. Copy a result that you want to keep into `docs/` or another tracked folder.

Each run of `matlab/scripts/run_aging.m` writes a new folder `aging_<yymmdd_HHMM>/`:

| File | Contents |
|---|---|
| `log.txt` | The command-window output of the run |
| `aging.mat` | `hist`, `dev`, `ckt` and `L` |
| `devices.csv` | Time and, for each device, T<sub>j</sub>, T<sub>ref</sub>, loss, ΔV<sub>TO</sub>, the contribution of each mechanism, KP0 and RDRIFT |
| `passives.csv` | Time and each passive-part quantity from `hbridgePassives.m` |
| `operating_point.inc` | The simulation parameters at t = 0 |
| `figures/` | Four figures, each as a 300 dpi PNG and a vector PDF (IEEE column widths) |

`matlab/scripts/sweep_rg.m` saves `rgsweep_<yymmdd_HHMM>.mat` here.
