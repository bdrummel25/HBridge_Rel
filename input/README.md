# Put your files here before starting Claude Code

- `spice/` takes your LTspice files. Include the schematic (`.asc`), which is plain text and is the file that matters most for the GUI workflow. Add any netlist (`.net` or `.cir`) and every model or library file the schematic references (`.lib`, `.sub`, `.mod`, `.inc`). If you have a `.raw` and `.log` from a run, include those too, because they let Claude test the MATLAB readers against real LTspice output.
- `matlab_old/` takes the older MATLAB script.
- `docs/` takes the document that describes the idea.
- B1505A data, if you have any yet, can go in a new folder named `measurements/`.
