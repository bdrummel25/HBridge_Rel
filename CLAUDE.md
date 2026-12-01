# HBridge_Rel: H-bridge SiC MOSFET aging study for a DAB reliability framework

Read this file first. Then read `docs/project_overview.md`, and read everything in `input/` before writing code.

## Who you are working with

Brian Rummel leads the Power Electronics Reliability Laboratory (PERL) at Sandia National Laboratories. He is a device physicist (Ph.D. in Microsystems Engineering) and works in the Wide-Bandgap Device Performance and Degradation group. His expertise is in SiC, GaN and Ga2O3 devices, and above all in MOS interface analysis. Explain circuit and simulation choices clearly. Do not explain basic device physics to him.

## What the project is

The long-term goal is a modular reliability framework that predicts the lifetime of grid-storage power converters. The target topology is the dual active bridge (DAB). The work is funded through the DOE Office of Electricity (OE), and the intended beneficiaries are utilities and storage owners and operators.

This fiscal year is a proof of concept on an H-bridge with four 1.2 kV SiC MOSFETs. This year's objectives are:
1. Build and commission the H-bridge test setup.
2. Demonstrate an LTspice model with parasitics and temperature dependence that accurately reproduces the measured waveforms of the experimental H-bridge.
3. Begin accelerated aging of the four SiC MOSFETs. One MOSFET runs hot because its cooling is deliberately poor.
4. Show that device degradation can be tracked with periodic Keysight B1505A readouts.

The closed loop that the code must support works like this:
1. Measure the devices on the B1505A.
2. Update the SPICE device model with the measured parameters.
3. Simulate the H-bridge in LTspice.
4. Extract the stress each device experiences.
5. Fit empirical degradation laws to the readout history and update the thermo-electric model.
6. Repeat at the next readout.

## Software architecture (decided)

- **LTspice is driven from MATLAB.** Brian keeps editing the schematic in the LTspice GUI. MATLAB sets the inputs, runs LTspice in batch mode, and reads all outputs back. Do not move this to PySpice or ngspice; that was considered and rejected. ngspice may be used later only as an independent cross-check simulator.
- **Parameters pass through an include file.** The schematic contains `.include matlab_params.inc`. MATLAB writes `.param` lines and `.model` cards into that file before each run. The GUI reads the same file, so a GUI run reproduces the last MATLAB state.
- **Temperature scaling happens in MATLAB.** LTspice runs at `.temp 27`, so its built-in temperature scaling is inactive. MATLAB scales each switch to its own junction temperature. The scaling laws come from Brian's thermo-electric model.
- **Microsecond SPICE runs are reduced to a per-operating-point stress vector.** Degradation laws integrate the stress vector over hours. Re-simulate only when the device state has drifted enough to change the stress vector.
- `matlab/ltspice_toolchain/` holds a first version of this toolchain. It was written without access to MATLAB or LTspice, so it has never been run. Treat it as a starting point and test every part. The parts most likely to need fixes are the `.raw` reader, the `.log` parser for stepped `.meas` results, `.asc` netlisting through `LTspice.exe -netlist`, and the VDMOS parameter names.

## Decisions made on 2026-11-25

These decisions take precedence over older text in this file and in `docs/`.

- **MATLAB is the primary language.** MATLAB drives LTspice and holds the production code in `matlab/`.
- **Python is for prototypes only.** Python code is in `python/`. Python can run LTspice in batch mode in the same way as MATLAB. Port a prototype to MATLAB when it works.
- **Aging enters the model through the open subcircuit parameters.** The schematic uses the open `MSC080SMB120B4` and `MSCSICFET1200SMB` subcircuits. Aging changes their parameters directly, as `input/docs/Parameter_Explanation_1.pdf` describes. The external terminal parts in `input/docs/LocusAwareModel_DAB.docx` are not used for this device.
- This decision replaces the VDMOS approach. The VDMOS files were removed on 2026-11-30. `matlab/framework/deviceState.m` holds the device parameters, and `hbridgeParams.m` writes them as subcircuit parameters.
- The parameter-to-observable map from the PDF is as follows. `VTO` sets V<sub>th</sub>. `GM`, `p0`, `ILIM` and `q1` to `q6` set g<sub>m</sub> and R<sub>DS,on</sub>. `kd22` and `kd23` set the body-diode V<sub>f</sub>. `Rs` and `Rs2` set the package resistance.
- The subcircuit already scales with `TEMP`. Do not also apply MATLAB temperature scaling to the same parameters, or the temperature effect counts twice. Pass each switch its own `TEMP` value instead.

## Calibration strategy (decided 2026-12-01)

The constants of the degradation laws are fitted to the B1505A readout history WITHOUT LTspice inside the optimizer. For each readout interval, build a stress table once (test settings, measured T<sub>j</sub>, and one LTspice run for the waveform quantities). Then fit the constants with a fast forward model of the laws (lsqnonlin or MCMC; milliseconds per evaluation). Use LTspice repeatedly only for the forward prediction with the fitted laws (`run_aging.m`). The limit is identifiability, not computation: use literature priors, the two gate-drive legs, the control device and spare-device stress tests. Details: `docs/degradation_mechanisms.md` section 12; to-do 3.19.

## Assumptions

`docs/assumptions.md` lists every assumed value with an ID, its basis, the file that uses it and how to correct it on the board. When code adds or changes an assumed value, add or update its row and cite the ID in a code comment, for example `[A10]`. Do not present results that depend on an assumed value as measured or validated.

## Differences between the input files (unresolved)

- The Word document describes a 3.3 kV device in a DAB. The schematic and this year's hardware use the 1.2 kV `MSC080SMB120B4` in an H-bridge.
- The Word document tracks V<sub>th</sub>, g<sub>m</sub> and V<sub>f</sub>. `docs/project_overview.md` lists more parameters.

## Tools in the cloud session

The Claude Code cloud container runs Linux. It does not have MATLAB or LTspice. Claude cannot run either program there. Claude must give Brian exact commands to run on his Windows computer, or the session must connect to his computer. Claude can install GNU Octave (`apt-get install -y octave`) and run `matlab/tests/run_tests.m`, which tests the readers and helper functions against real LTspice 26 files in `tests/fixtures/`. Octave cannot run `LTspiceSim`.

## Inputs Brian provides (in `input/`)

- `input/spice/` holds his LTspice schematic (`.asc`) and any netlist (`.net` or `.cir`) or model files (`.lib`, `.sub`, `.mod`).
- `input/matlab_old/` holds an older MATLAB script. He expects it needs a complete rewrite. Use it to learn what he was trying to do, not as code to preserve.
- `input/docs/` holds the idea document (`LocusAwareModel_DAB.docx`) and the explanation of the subcircuit parameters (`Parameter_Explanation_1.pdf`).
- `spice/HBridge_aging.asc` is the working schematic. `spice/HBridge_aging.lib` and `spice/matlab_params.inc` go with it. `README.md` lists the other project folders.
- `input/spice/11-18-2026_H-Bridge_preliminary.asc` is the original schematic. It uses Windows-1252 encoding. Do not convert it to UTF-8, because LTspice reads it in that encoding.

If these conflict with this file or with `docs/project_overview.md`, his documents win. Ask him about real conflicts.

## Coding conventions (Brian's standing preferences)

- **MATLAB figures:** never open a new figure window on each run. Reuse an existing window by name and clear it. `matlab/ltspice_toolchain/reuseFigure.m` does this.
- **MATLAB naming:** never use "QsLUT" as a file or variable name. Use a name such as "QsTable".
- Keep the LTspice GUI workflow intact. Do not write MATLAB code that overwrites his `.asc` or the GUI's own `.raw` and `.log` files.
- Put every device parameter that comes from measurement in one place, so that one readout updates one structure.
- If MATLAB is on PATH, test with `matlab -batch "..."`. If it isn't, say so and give Brian exact commands to run.

## Writing conventions (for reports, proposals and documentation)

- Do not use an appositive noun phrase to rename or label another noun. This rule covers appositives set off by a comma, a dash or parentheses. Write the relation as a full clause with a verb. For example, write "Section 4 contains the results" and not "Section 4, the results."
- Do not overstate claims. Check each claim against its source. The pre-proposal text in `docs/preproposal_text.md` was already checked this way.

## Device physics note (Brian's standing correction)

Near-band-edge interface and border traps matter here because they drive SiC threshold-voltage drift. In inversion or accumulation, trap time constants do not simply increase exponentially with energy depth below the band edge. Quantum confinement makes the carrier density deviate strongly from the exponential Maxwell-Boltzmann relationship, so the simple SRH exponential picture does not apply there. Do not make him re-explain this.
