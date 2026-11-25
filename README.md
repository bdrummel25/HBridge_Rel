# HBridge_Rel

This project predicts the degradation of four 1.2 kV SiC MOSFETs in an H-bridge. It is the proof of concept for a reliability framework for dual active bridge (DAB) converters.

MATLAB drives LTspice in batch mode. MATLAB writes the device parameters, runs the simulation, extracts the stress on each device and updates the device model. Python is used for prototypes.

## Folders

- `matlab/` contains the MATLAB code. `matlab/ltspice_toolchain/README.md` explains the LTspice toolchain.
- `python/` contains Python prototypes.
- `input/` contains the LTspice schematic, the idea document and the parameter explanation.
- `docs/` contains the project overview and the pre-proposal text.
- `CLAUDE.md` contains the instructions for Claude Code.

## Python prototypes

```bash
cd python
python -m venv .venv
source .venv/bin/activate
pip install -e ".[dev]"
pytest
```
