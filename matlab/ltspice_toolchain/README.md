# MATLAB ↔ LTspice toolchain

Edit the circuit in the LTspice GUI. Set parameters from MATLAB, run LTspice in batch mode, and read the waveforms and `.meas` results back into MATLAB.

Tested with LTspice 26.0.1 output files. The readers and helper functions pass `matlab/tests/run_tests.m` in GNU Octave 8.4. `LTspiceSim` itself needs MATLAB and LTspice on Windows, and `matlab/scripts/test_runner.m` tests it end to end.

## Files

| File | Role |
|---|---|
| `LTspiceSim.m` | Runner. Writes the include file, netlists the `.asc`, runs `LTspice -b`, and reads the results. |
| `ltBuildInclude.m` | Builds the text of the include file from a parameter structure. |
| `ltRewriteIncludes.m` | Points the include lines of a netlist at absolute paths, so that a run in another folder finds its files. |
| `readLTspiceRaw.m` | `.raw` reader. Handles binary and ASCII data, UTF-16 headers, FastAccess, AC data, `.step` and the `Offset` header of LTspice 26. |
| `readLTspiceLog.m` | `.log` reader. Extracts `.meas` results (including stepped tables), `.step` values, warnings and errors. |
| `ltTrace.m` | `[y, t] = ltTrace(raw, 'V(a)', step)`. Name matching ignores case. |
| `dutStressVector.m` | Stress vector of one device with a 3-pin model. It will be replaced by a four-device version that uses the Kelvin source. |
| `reuseFigure.m` | Reuses an existing figure window by name. |

The H-bridge functions are in `matlab/framework/`. `hbridgeCircuit.m` and `deviceState.m` hold the circuit settings and the device states. `hbridgeParams.m` combines them into the include-file parameters. `hbridgeRunSummary.m` calculates the load current, the losses, the ZVS check and the diode conduction from a run.

## Typical use

```matlab
P   = setupHBridge();
sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
dev = deviceState();
dev(1).TJ = 125;                          % U5 runs hot
res = sim.run(hbridgeParams(hbridgeCircuit(), dev), 'Name', 'u5hot');
S   = hbridgeRunSummary(res.raw, 10e-6);
```

## How a run works

1. MATLAB writes every parameter to `spice/matlab_params.inc`, which the GUI also reads, and to a private copy for the run.
2. `LTspice -netlist` turns the saved schematic into `spice/HBridge_aging.net`.
3. MATLAB copies the netlist to `runs/HBridge_aging_mlrun_<Name>.net`. The parameter include points at the private copy, and `HBridge_aging.lib` points at its absolute path.
4. `LTspice -b` runs the netlist. MATLAB reads the `.raw` and `.log` files from `runs/`.

`LTspiceSim` stops with an error when the log reports a fatal problem, when the log does not report completion, or when LTspice did not find the operating point. Convergence messages during the operating-point search are warnings when LTspice found the operating point in the end.

## Notes for LTspice 26

- The `.raw` file stores time relative to the `Offset` header value, which equals the `.tran` start time. The reader adds the offset back.
- `.meas` evaluates time from the start of the saved data. `FIND ... AT {t_save}` therefore fails. Write `AT`, `FROM` and `TO` times relative to `t_save`.
- LTspice names pin currents after the subcircuit ports, for example `Ix(U5:D)`. The ports of `MSC080SMB120B4` are `D`, `G`, `S1` (Kelvin source) and `S2` (power source).
