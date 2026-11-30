# Kickoff review (2026-11-30)

This review answers `KICKOFF_PROMPT.md` from the original project zip. It covers the schematic `input/spice/11-18-2026_H-Bridge_preliminary.asc`, the old script `input/matlab_old/ClosedLoop_Solver.m`, and the plan to adapt `matlab/ltspice_toolchain/`.

Nobody has run LTspice or MATLAB for this review. The numbers below are hand estimates from the schematic values. A GUI run must confirm them.

## 1. What the schematic models

### 1.1 Circuit

- A stiff 800 V source (`V10`, 10 mΩ series resistance) feeds the bridge through `R2` (1 nΩ). `R2` is the input current sense for the `Pin` measurement.
- `C1` (60 µF, initial voltage 0) and `R1` (200 Ω) are on the source side of `R2`. `R1` takes about 3.2 kW from `V10`. It does not change the bridge waveforms, and `Pin` does not include it.
- `R11` (1 MΩ) connects the negative bus to ground. The negative bus has no net label.
- Four `MSC080SMB120B4` subcircuits form the bridge. `U5` and `U6` form leg A, with node `A` between them. `U7` and `U8` form leg B, with node `B` between them.
- The load between `A` and `B` is `L1` (250 µH) in series with `L2` (0.32 mH). `R13` (1 kΩ) is in parallel with `L2`. This load is the old DAB transformer branch without the secondary side.
- Each gate has an ideal `PULSE(-5 10 ...)` source with 10 ns edges and a 2.2 Ω resistor. Each source returns to the Kelvin source pin (`S5` to `S8`). The high-side sources float, so the model has ideal isolated drivers.
- The `.meas` lines calculate the total loss of `U7`, the input power, the load power, the efficiency and the mean load current.

### 1.2 The legs have no phase shift

`V7` drives `U5` and `V6` drives `U8`. Both use `t_on_Q5Q8`. `V8` drives `U6` and `V9` drives `U7`. Both use `t_on_Q6Q7`. The diagonal pairs therefore switch together. `t_phi` delays all four gates by the same 1 µs, so it does not cause a phase shift between the legs.

The bridge is a two-level full bridge with a ±800 V square wave across the load, and 250 ns dead time at each edge. In the old DAB schematic, `t_phi` was the phase shift between the primary and secondary bridges. In the H-bridge, it has no effect.

### 1.3 Operating point (hand estimate)

- At 100 kHz the load impedance is about 39 + j350 Ω. The load current is close to a triangle with a peak of about 3 A.
- The current lags the voltage by about 84°. Each turn-on is therefore ZVS, and each turn-off is a hard turn-off at about 3 A.
- `R13` takes most of the real power, which is about 160 W.
- Each device conducts about 1.9 A RMS during its half period. Its conduction loss is a fraction of a watt. The total loss in each device is likely 1 W or less.
- The switch node needs about 2·Q<sub>oss</sub>/I to move from one rail to the other. If Q<sub>oss</sub> at 800 V is near 50 nC, this time is about 35 ns. The body diode then conducts for most of the 250 ns dead time at about 3 A. This conduction is the REDG stress.

### 1.4 Start-up transient

The inductors start at zero current. The first half period then puts a DC offset of about half the peak-to-peak current (about 3 A) into the load. Only the device on-resistances and the 1 mΩ winding resistances damp this offset. The time constant is roughly 0.57 mH / 0.16 Ω, which is about 3.5 ms. The run ends at 2 ms. At 1 ms, about 75 % of the offset remains (my estimate).

If this estimate is correct, the saved window has a current that is offset to one side. One leg can lose ZVS, and the four devices see different stress. This error does not depend on aging. The fix is an initial condition on `L1` and `L2` at the steady-state current at t = 0, or a soft start with a half-width first pulse. A period-to-period steady-state check must run on every extraction.

### 1.5 The device model

- `MSC080SMB120B4` is the package. It has the gate, Kelvin and power-source inductances and resistances, and it scales the die with `MDE = 0.147`.
- `MSCSICFET1200SMB` is the die. Only `TEMP`, `VTO`, `GM` and `MDE` are subcircuit parameters. `p0`, `ILIM`, `q1` to `q6`, `kd22` and `kd23` are internal `.param` lines.
- `vt = VTO - TEMP*0.5/150` gives a threshold coefficient of about −3.3 mV/K.
- The channel current comes from `Efb = v(100)*p0*ILIM*v(110)/(v(100)*p0 + ILIM)`. `p0` controls the linear region and R<sub>DS,on</sub>. `ILIM` and `GM` control only the saturation limit. A loss of channel mobility therefore maps to `p0` first, and only secondarily to `GM`.
- The body diode is `B2`. Its current is close to `exp((|V| − kd22)/kd23)`. `kd22` sets the knee. `kd23` is fixed at 0.184 V and does not change with temperature. The only series resistance is `Rpwell2` (about 68 mΩ after `MDE` scaling).
- The channel and the diode have no shared drift resistance. Bipolar degradation raises the drift resistance, so it raises both V<sub>f</sub> and R<sub>DS,on</sub>. A single aging resistor in series with the drain inside the package subcircuit reproduces that coupling. Changing only `kd22` does not.
- The instance line passes `MDE=MDE` without braces. LTspice may accept this, but `MDE={MDE}` is safer.
- The model has no parameter for the subthreshold slope or for V<sub>th</sub> hysteresis. The `q1` to `q6` fit sets the transfer curve shape near threshold. Interface-trap effects beyond a rigid V<sub>th</sub> shift therefore need a new parameter if the readouts show them.

### 1.6 Missing compared with real hardware

| Area | Missing item |
|---|---|
| Power loop | DC-link capacitor near the bridge with ESR and ESL, bus and PCB loop inductance, and the decoupling capacitors. Without these, the V<sub>DS</sub> overshoot and ringing at turn-off cannot match the measurement. |
| Switch node | Capacitance from the switch node to the heatsink and to ground. Load inductor winding capacitance. |
| Load | Inductor core loss and the frequency dependence of the winding resistance. The real load inductors and their values. |
| Gate drive | Driver output resistance and its asymmetry, external gate-loop inductance, propagation delay and its spread, isolation capacitance of the high-side drivers, and the real gate levels. +10 V is low for this class of device. Check the MSC080SMB120B4 datasheet for the recommended on-state voltage. |
| Temperature | All four devices run at the default `TEMP = 27`. No instance passes a junction temperature. |
| Measurement | The probes and the current shunt or Rogowski coil that the hardware uses. The model must report V<sub>DS</sub> and I<sub>D</sub> at the same points that the scope measures. |
| Simulation | `.tran 0 2m 1m 50n` uses a 50 ns maximum step, but the gate edges are 10 ns. `.options plotwinsize=0` is missing. There is no `.save`. |

### 1.7 Effect on the Q2 decision point

The decision point requires the hot device to run at least 50 °C above the other three. At about 1 W of loss, the hot device needs a junction-to-ambient thermal resistance of about 50 K/W. The operating point needs a check before the hardware design is fixed. Higher current, a lower load inductance, harder turn-off or a smaller `R13` can raise the loss. Each of those also changes the stress mix.

## 2. The old MATLAB script

### 2.1 What it does

`ClosedLoop_Solver.m` implements the loop in `LocusAwareModel_DAB.docx` for a 3.3 kV DAB primary device.

1. It writes ΔV<sub>th</sub>, ΔV<sub>f</sub>, ΔR<sub>DS</sub>, `.temp` and the time step into `matlab_params.txt`.
2. It runs LTspice in batch mode with ASCII output and waits on the process list.
3. It reads V<sub>DS</sub>, I<sub>D</sub>, V<sub>GS</sub> and the transformer current over the last period.
4. It calculates T<sub>j</sub> from the energy per cycle and R<sub>th,jc</sub>, and it repeats until T<sub>j</sub> converges.
5. It integrates BTI, REDG and HCI rate laws over the period.
6. It selects the aging time step from the mechanism that reaches a 1 % shift first, and it moves all three states by that time.
7. It plots the switching edges, the DC bias, the conduction energy and the parameter shifts over time.

### 2.2 What a rewrite keeps

- The damage-state integration. D = ΔP<sup>n</sup> integrates linearly in time, and ΔP = D<sup>1/n</sup> gives power-law saturation.
- The adaptive time step that the fastest mechanism controls.
- The thermal fixed-point loop in each aging iteration. The rewrite adds damping, a convergence warning and one T<sub>j</sub> for each device.
- The `PARAMS: ... TEMP={...}` pattern on each instance.
- `.save` with only the needed traces, and `.options plotwinsize=0`.
- The system-level observables. These are the diode conduction time, the conduction energy, V<sub>DS</sub> at turn-on and the DC bias.
- A timeout on each run.

### 2.3 What a rewrite drops or fixes

The errors listed in the earlier review are these. `trapz` integrates across gaps between intervals. REDG damage counts channel conduction. The gate-loop ΔV<sub>th</sub> source lowers the BTI stress. The BTI law has no polarity dependence. The HCI term does not depend on the locus. `V_sense_2` uses the wrong current. The process wait can kill the GUI. The script overwrites the GUI `.raw` file. Only some devices age. The script does not check the failure criteria. The external injection parts are no longer needed, because the subcircuit is open.

## 3. Conflicts with `CLAUDE.md`

1. **Temperature.** `CLAUDE.md` still says that MATLAB scales the device parameters with temperature and that LTspice runs at `.temp 27`. The 2026-11-25 decision replaces this. The subcircuit scales with `TEMP`, and MATLAB passes a junction temperature to each device. The old text must go.
2. **Toolchain names.** `CLAUDE.md` and the toolchain README expect the VDMOS model, the names `SIC_DUT` and `SIC_REF`, the 3-terminal `nmos` symbol, and a `V_SENSE_DUT` source. The schematic uses a 4-terminal subcircuit. `Ix(U5:D)` gives each drain current without a sense source.
3. **One DUT.** The toolchain treats one device as the DUT. The project needs all four devices, and possibly a control device.
4. **Parameters in the schematic.** The schematic defines `t_dead`, `t_sw` and `t_phi` with `.param`. MATLAB can only control them after they move to the include file.
5. **Include file name.** The old script used `matlab_params.txt`. The toolchain uses `matlab_params.inc`. Either works. One name must be chosen.

## 4. Plan

### 4.1 Schematic changes

I will make these changes in a new copy (`input/spice/HBridge_aging.asc`). The original file stays unchanged.

1. Move both subcircuits from schematic text into a library file `HBridge_aging.lib`, with `.include HBridge_aging.lib`. The GUI and MATLAB then use the same version, and Git tracks it.
2. Add aging parameters to `MSC080SMB120B4` and pass them to the die. The defaults give the pristine device, so the GUI still runs without MATLAB.
   - `DVTO` adds to `VTO`.
   - `KP0` multiplies `p0` (channel mobility and R<sub>DS,on</sub>).
   - `KILIM` multiplies `ILIM`.
   - `DKD22` adds to `kd22` (diode knee).
   - `RDRIFT` is a new drain series resistor for bipolar degradation. It affects both the channel and the diode.
   - `RSPKG` adds to `Rs` (package and source resistance).
3. Give each instance its own values, for example `PARAMS: TEMP={TJ_U5} DVTO={DVTO_U5} KP0={KP0_U5} ...`.
4. Add `.include matlab_params.inc`. Move `t_dead`, `t_sw` and `t_phi` there. Keep the derived `t_on_*` expressions in the schematic.
5. Add a leg phase parameter, if you want a phase-shifted bridge. See question 1.
6. Add a label `NBUS` to the negative bus.
7. Add `.options plotwinsize=0`, a `.save` list, a maximum step of about 1 ns as a parameter, and initial currents on `L1` and `L2`.
8. Add the power-loop and gate-loop parasitics after the hardware layout and the first measurements exist.

### 4.2 MATLAB changes

1. `LTspiceSim.m` stays mostly as it is. It needs tests of `-netlist` with LTspice 24, of the include redirection, and of the relative `.include` paths.
2. A new `deviceState.m` replaces `sicBaseParams.m`, `sicDeviceAtTemp.m` and `vdmosModelCard.m`. It holds one structure for each device with the pristine values, the aging shifts, the thermal resistance and the case temperature. One readout then updates one structure. A function converts these structures to the `.param` lines.
3. `dutStressVector.m` already integrates with masks and so has none of the `trapz` gap error. It needs a loop over four devices, the Kelvin source for V<sub>GS</sub>, `Ix(Ux:D)` for I<sub>D</sub>, and V<sub>th</sub>(T) from the model for the diode/channel split.
4. A new steady-state check compares the last two periods.
5. A new thermal function calculates T<sub>j</sub> for each device from its loss and its own thermal resistance, with damped fixed-point iteration.
6. A new degradation module ports the damage-state integration and the adaptive step from the old script, with the fixes in section 2.3. Each law has its own file so that the measured data can replace it.
7. A new loop driver connects these parts and checks the failure criteria.

### 4.3 Build and test order

1. **Files from Brian.** The `.asy` symbol for `MSC080SMB120B4`, one GUI `.raw` and `.log` from the current schematic, and the LTspice and MATLAB versions.
2. **Readers.** I write Python versions of the `.raw` and `.log` readers in `python/` and test them in the cloud session against your files. I then fix the MATLAB readers to match. You run a MATLAB test that compares both against the `.meas` values.
3. **Schematic.** I make the new schematic and library. You run it in the GUI with pristine values. Its waveforms must match the original schematic to within the solver noise.
4. **Runner.** You run `LTspiceSim` on the new schematic. This test checks netlisting, the include file and the output file names.
5. **Stress vector.** The four-device stress vector must agree with the `.meas` loss values.
6. **Thermal loop.**
7. **Degradation laws and time stepping.**
8. **Hardware match.** Add parasitics and fit them to the measured waveforms.

## 5. Questions for Brian

1. Should the two legs have a phase shift? At the moment `t_phi` has no effect, and the bridge makes a full square wave.
2. What bus voltage, frequency, load inductance and load resistance does the hardware use? The present operating point gives about 1 W of loss in each device (my estimate).
3. Which gate voltages does the hardware driver use?
4. Which position is the hot device? Does the hardware include an unstressed control device?
5. May I update `CLAUDE.md` and the toolchain README for the conflicts in section 3?
6. Please send the `.asy` symbol file and one GUI `.raw` and `.log`.
