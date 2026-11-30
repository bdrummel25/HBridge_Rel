# HBridge_Rel

This project predicts the degradation of four 1.2 kV SiC MOSFETs in an H-bridge. It is the proof of concept for a reliability framework for dual active bridge (DAB) converters.

MATLAB drives LTspice in batch mode. MATLAB writes the device parameters, runs the simulation, extracts the stress on each device and updates the device model. Python is used for prototypes.

## Folders

- `spice/` contains the working LTspice files. These are the schematic, the subcircuit library and the parameter include file.
- `matlab/setupHBridge.m` adds the MATLAB folders to the path and returns the project folders. Call it at the top of each script.
- `matlab/ltspice_toolchain/` contains the code that runs LTspice and reads its output files.
- `matlab/framework/` will contain the closed-loop functions.
- `matlab/scripts/` contains the scripts that you run.
- `measurements/B1505A/` contains the device readouts. Its README gives the folder and file names.
- `runs/` receives the LTspice batch outputs. Git ignores its contents.
- `results/` receives figures and `.mat` files. Git ignores its contents.
- `input/` contains the original files for reference. Do not edit them.
- `docs/` contains the project overview, the pre-proposal text, the kickoff review, the register of assumptions (`docs/assumptions.md`), the to-do list (`docs/todo.md`) and the description of the degradation mechanisms (`docs/degradation_mechanisms.md`).
- `python/` contains Python prototypes.
- `CLAUDE.md` contains the instructions for Claude Code.

## Python prototypes

```bash
cd python
python -m venv .venv
source .venv/bin/activate
pip install -e ".[dev]"
pytest
```
