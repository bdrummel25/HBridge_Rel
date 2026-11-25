# MATLAB ↔ LTspice toolchain

Edit the circuit in the LTspice GUI. Set parameters and device models from MATLAB, run LTspice in batch mode, and read the waveforms and `.meas` results back into MATLAB.

Requires LTspice 24 or XVII on Windows and MATLAB R2019b or newer. The macOS LTspice path is detected, but only Windows has been the target.

## Files

| File | Role |
|---|---|
| `LTspiceSim.m` | Runner. Writes the include file, netlists the `.asc`, runs `LTspice -b`, and reads the results. |
| `readLTspiceRaw.m` | `.raw` reader. Handles binary/ASCII, UTF-16 headers, FastAccess, AC complex data, and `.step`. |
| `readLTspiceLog.m` | `.log` reader. Extracts `.meas` (including stepped tables), `.step` values, warnings, and errors. |
| `ltTrace.m` | `[y,t] = ltTrace(raw,'V(d_dut)',step)`. Name matching is case-insensitive. |
| `sicBaseParams.m` | **Placeholder** SiC MOSFET parameter set. Replace with your B1505A extraction. |
| `sicDeviceAtTemp.m` | Applies temperature scaling in MATLAB and returns VDMOS parameters at Tj. This is where your thermo-electric model plugs in. |
| `vdmosModelCard.m` | Converts a parameter struct into a `.model NAME VDMOS(...)` card. |
| `dutStressVector.m` | Reduces DUT waveforms to a stress vector: losses, Eon/Eoff, ZVS check, diode charge, overshoots, dv/dt. |
| `reuseFigure.m` | Reuses an existing figure window by name instead of opening a new one. |
| `hbridge_dut.cir` | Example H-bridge netlist with parasitics. The DUT is the leg-A low side. |
| `run_hbridge_example.m` | End-to-end demo, including a Tj sweep. |

## Using your own GUI schematic

Your `.asc` needs the following:

1. **Include directive.** Add the SPICE directive `.include matlab_params.inc`.
2. **Parameters.** Write every MATLAB-controlled value as `{NAME}`. Do **not** also define those names with `.param` in the schematic.
3. **MOSFET symbols.** Use the 3-terminal `nmos` symbol with Value `SIC_DUT` for the DUT and `SIC_REF` for the other switches. MATLAB writes both model cards.
4. **Current sense.** Put a 0 V voltage source named `V_SENSE_DUT` in series with the DUT drain, with **+** on the bridge side. The defaults in `dutStressVector` also expect the net labels `d_dut`, `s_dut`, and `g_dut` (pin-level gate). You can change these in `cfg` instead.
5. **Directives.** Add `.temp 27` and `.options plotwinsize=0` (turns off waveform compression). Use `.save` to keep raw files small.
6. **Save before running.** MATLAB netlists the saved file.

Every MATLAB run rewrites `matlab_params.inc`, so pressing **Run** in the GUI simulates the state MATLAB last used.

MATLAB runs write `<name>_mlrun[_<tag>].net/.raw/.log`, so they never collide with the GUI's own files. To view a MATLAB run in LTspice's waveform viewer, use **File › Open** on the `.raw`.

## Temperature

Temperature scaling happens in MATLAB, not in LTspice. LTspice runs at `.temp 27` = Tnom, so the built-in VDMOS scaling stays inactive. This lets each switch have its own Tj and uses your own scaling laws, which matter here because SiC channel behavior isn't captured well by the built-in Si-oriented forms.

## Troubleshooting

- **The `.log` is the source of truth.** `LTspiceSim` raises an error on fatal log lines and prints warnings.
- **Unknown VDMOS parameters.** If LTspice reports an unknown model parameter, remove that field from `sicDeviceAtTemp`.
- **WHEN-type `.meas` results.** These return the crossing time. Check `res.log.measText` the first time you use a new measurement type.
