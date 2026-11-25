# Project overview and design decisions

This file records the project as discussed with Claude between October and November 2026. Brian's own documents in `input/docs/` take precedence where they differ.

## 1. Long-term vision

- The framework predicts the lifetime of grid-connected power conversion systems (PCS) for energy storage. Those systems interface with expensive batteries.
- Lifetime comes from forecasting how each component's performance parameters drift under the stress that component actually sees. The drifts are then carried up to system-level behavior.
- Components are modules with one shared interface. A module takes a stress history as input and holds degradation state. It outputs updated circuit-model parameters and a failure probability. MOSFETs, capacitors and magnetics then plug into the same simulation loop.
- Later modules include DC-link capacitors, magnetics, diodes, resistors and gate drivers. For now the battery is a boundary condition.
- The closed loop sets this work apart from Aalborg-style mission-profile reliability work. In this loop, measured parameter drift updates the circuit model, and the updated model updates the stress on every component.

## 2. This year's hardware and test plan

- The H-bridge contains four 1.2 kV SiC MOSFETs. One MOSFET runs hot because its cooling is deliberately poor. The other three run cooler and give a free second temperature condition.
- A Keysight B1505A takes periodic readouts.
- The tracked parameters are R<sub>DS,on</sub>, off-state leakage, V<sub>th</sub>, peak g<sub>m</sub> and body-diode forward voltage.
- Recommended additions are:
  - I<sub>GSS</sub> at both bias polarities.
  - V<sub>th</sub> hysteresis and subthreshold swing.
  - C<sub>iss</sub>, C<sub>oss</sub> and C<sub>rss</sub> versus V<sub>DS</sub>.
  - The internal gate resistance.
  - R<sub>DS,on</sub> mapped against V<sub>GS</sub> and T. The map separates the channel, drift and package resistances.
  - V<sub>SD</sub> at several currents, with Q<sub>rr</sub>.
  - Z<sub>th,jc</sub>.
  - E<sub>on</sub> and E<sub>off</sub> from a double-pulse test.
  - I<sub>DSS</sub> at V<sub>GS</sub> = 0 and at a negative V<sub>GS</sub>.

## 3. Strategy recommendations already discussed

1. **Model mechanisms, not parameters.** Latent states such as ΔN<sub>ot</sub>, ΔD<sub>it</sub>, bipolar degradation, R<sub>pkg</sub> and R<sub>th</sub> each get an acceleration law. The states map to all observables, and one solver fits them jointly.
2. **The readout protocol dominates the V<sub>th</sub> data.** SiC BTI recovers. Standardize the delay after stress and the readout temperature, and precondition the gate before each sweep (JEDEC JEP183 and JEP184). Keep the devices on the board and route them to the B1505A through relays or a connector. Count each pause as a thermal cycle.
3. **Gate switching stress is not DC BTI.** Track V<sub>GS,off</sub>, gate ringing extrema and cycle count.
4. **Bridge the timescale gap.** Simulate a few periods per operating point and reduce them to a stress vector. Integrate the degradation laws over the mission profile. Capture the hardware's real V<sub>GS</sub>, V<sub>DS</sub> and I<sub>D</sub> periodically.
5. **Control temperature, or at least measure it.** Use a hot plate, or monitor T<sub>j</sub> with a temperature-sensitive electrical parameter. Body-diode V<sub>SD</sub> at low current with negative V<sub>GS</sub> is one such parameter. Keep mean temperature (BTI, TDDB, leakage) separate from ΔT<sub>j</sub> (package fatigue).
6. **One device does not constrain a model.** Use all four MOSFETs, add an unstressed control device from the same lot, and space readouts logarithmically in time.
7. **The solver can later become recursive and Bayesian.** A particle filter or UKF would update the parameter posterior after each readout.
8. **Make the H-bridge stress look like a DAB.** Use phase-shift modulation into an inductive load (ZVS) and the dead time a DAB would use.
9. **Define end of life at the device level and the system level.** AQG 324 and AEC-Q101 supply device windows. Efficiency, ZVS range and thermal stability are system-level criteria.

## 4. Top-down justification (FMMEA)

A failure modes, mechanisms and effects analysis of a DAB PCS under grid duty cycles would rank failure mechanisms. The ranking weights criticality and the knowledge gap together. It justifies why SiC MOSFETs come first and sets the order of later modules. The overview text mentions this analysis, but this year's objectives do not. That inconsistency is unresolved.

## 5. Status of the toolchain in `matlab/ltspice_toolchain/`

| File | Purpose |
|---|---|
| `LTspiceSim.m` | Runner class. It writes the include file, netlists the `.asc`, runs `LTspice -b`, and reads results back. |
| `readLTspiceRaw.m` | Reads `.raw` files in binary or ASCII form, with UTF-16 headers, FastAccess layout, AC data and `.step` runs. |
| `readLTspiceLog.m` | Parses `.meas` results (including stepped tables), `.step` values, warnings and errors. |
| `ltTrace.m` | Looks up a trace by name, ignoring case, with an optional step index. |
| `sicBaseParams.m` | Holds placeholder parameters for a generic 1.2 kV SiC MOSFET. Replace them with B1505A extractions. |
| `sicDeviceAtTemp.m` | Applies temperature scaling in MATLAB. This file is where the thermo-electric model plugs in. |
| `vdmosModelCard.m` | Converts a parameter struct to a `.model VDMOS(...)` card. |
| `dutStressVector.m` | Reduces waveforms to losses, E<sub>on</sub>/E<sub>off</sub>, a ZVS check, diode charge, overshoots and dv/dt. |
| `reuseFigure.m` | Reuses an existing figure window by name. |
| `hbridge_dut.cir` | Example H-bridge netlist with parasitics. |
| `run_hbridge_example.m` | End-to-end demo with a T<sub>j</sub> sweep. |

None of this code has been run. Validate it against Brian's real LTspice files before building on it.

## 6. Open decisions

- The choice between the VDMOS model and a subcircuit is decided. The project uses the open `MSC080SMB120B4` subcircuit and changes its parameters for aging. `CLAUDE.md` records this decision.
- Settle the readout schedule and the stress levels. These depend on the decision-point outcome in `docs/preproposal_text.md`.
- Decide whether to add the control device.
