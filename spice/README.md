# Working LTspice files

- `HBridge_aging.asc` is the schematic that you edit in the GUI and that MATLAB runs.
- `HBridge_aging.lib` holds the `MSC080SMB120B4` and `MSCSICFET1200SMB` subcircuits with the aging parameters.
- `matlab_params.inc` holds the parameter values. MATLAB rewrites it before each run. The GUI reads the same file, so a GUI run uses the values of the last MATLAB run.

Keep these three files in this folder. The schematic includes the other two by file name.

`MSC080SMB120B4.asy` is the symbol for the four MOSFETs. LTspice finds it because it is in the same folder as the schematic. Its pins are D, G, S1 (Kelvin source) and S2 (power source), in the order of the subcircuit pins in `HBridge_aging.lib`. The symbol does not name a model file, so the only definition of the subcircuit comes from `HBridge_aging.lib`.

`matlab_params.inc` changes on each MATLAB run. Commit it only when you want to change the default values.
