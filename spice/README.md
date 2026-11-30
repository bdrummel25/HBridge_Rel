# Working LTspice files

- `HBridge_aging.asc` is the schematic that you edit in the GUI and that MATLAB runs.
- `HBridge_aging.lib` holds the `MSC080SMB120B4` and `MSCSICFET1200SMB` subcircuits with the aging parameters.
- `matlab_params.inc` holds the parameter values. MATLAB rewrites it before each run. The GUI reads the same file, so a GUI run uses the values of the last MATLAB run.

Keep these three files in this folder. The schematic includes the other two by file name.

Put the `.asy` symbol for `MSC080SMB120B4` here too, if it is not in your LTspice symbol library.

`matlab_params.inc` changes on each MATLAB run. Commit it only when you want to change the default values.
