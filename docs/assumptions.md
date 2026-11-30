# Register of assumptions

This file lists every assumed value in the simulation and the aging loop. The code cites the IDs in comments, for example `[A10]`. When the physical board is available, work through the "How to correct" column. Change the status to **confirmed** or **corrected** and give the date and source.

Status values:
- **assumed** means that nobody has checked the value.
- **confirmed** means that Brian or a measurement has confirmed the value.
- **corrected** means that a measured value has replaced the assumed value.

## Circuit and operating point

| ID | Assumption | Value | Basis | Where | How to correct | Status |
|---|---|---|---|---|---|---|
| A01 | DC bus voltage, which is also the off-state drain bias | 800 V | Brian, 2026-11-30 | `V10` in the schematic | Measure the bus at the board. | **confirmed** |
| A02 | Switching frequency, dead time and gate-source edge time | 100 kHz, 250 ns, 10 ns | Original schematic | `hbridgeCircuit.m` | Use the controller settings. Measure V<sub>GS</sub> edges and dead time with the scope. | assumed |
| A03 | Square-wave operation with no phase shift between the legs | `t_ps` = 0 | Original schematic | `hbridgeCircuit.m` | Use the planned modulation of the hardware. | assumed |
| A04 | Load: `L1` 250 µH in series with `L2` 0.32 mH ‖ `R13` 1 kΩ, with 1 mΩ winding resistance | as listed | Old DAB schematic | Schematic | Measure each inductor at 100 kHz with an LCR meter, including the winding resistance. Add the core loss. | assumed |
| A05 | Gate drive: ideal isolated sources, −5 V / +10 V, 2.2 Ω external resistor, no delay | as listed | Original schematic. **The datasheet (DS00005733C, 2025) recommends +15 to +18 V on and −5 V off.** Absolute maximum: +21/−10 V; transient: +23/−12 V. R<sub>DS(on)</sub> is rated at +18 V (80 mΩ typical) and +15 V (98 mΩ typical); at +10 V the channel is far from fully on. | `hbridgeCircuit.m`, schematic | Use the gate voltages of the hardware driver. Measure V<sub>GS</sub> at the Kelvin pins, including undershoot. | assumed; **conflicts with the datasheet** |
| A06 | No parasitics outside the package. The model has no power-loop or gate-loop inductance, no DC-link ESR or ESL at the bridge, and no switch-node capacitance. | none | Original schematic | Schematic | Extract them from the layout. Fit them to the measured V<sub>DS</sub> ringing frequency and overshoot. | assumed |
| A07 | The Microchip MSC080SMB120B4 model represents the four devices without a fit. | `VTO0` = 2.0 V and all subcircuit defaults | Vendor model. The datasheet gives V<sub>GS(th)</sub> = 1.9 / 3.0 / 5.0 V (min/typ/max) at V<sub>GS</sub> = V<sub>DS</sub>, I<sub>D</sub> = 0.75 mA. The model threshold at 27 °C is about 1.9 V by its own equation, but it is defined differently. Compare both at 0.75 mA. | `HBridge_aging.lib`, `deviceState.m` | Fit the model to the pristine B1505A readout (R00) of each device. | assumed |
| A08 | The start phase `t_ph` comes from a linear model of the load. It leaves an offset of about 23 mA. | `t_ph` = (t_on + t_rf − t_dead)/2 | Calculation, 2026-11-30 | Schematic | Recalculate it if A02 to A04 change. Check `I_dc` after each change. | assumed |

## Thermal

| ID | Assumption | Value | Basis | Where | How to correct | Status |
|---|---|---|---|---|---|---|
| A10 | Thermal resistance of the hot device from junction to ambient. The device has no heatsink. | 40 K/W | Typical value for a TO-247 package in free air | `deviceState.m` | Measure T<sub>j</sub> with a temperature-sensitive electrical parameter (TSEP) or T<sub>case</sub> with a thermocouple at a known loss. | assumed |
| A11 | Thermal resistance of each cool device from junction to ambient, on a heatsink | 1.5 K/W | R<sub>θJC</sub> = 0.72 K/W typical, 0.93 K/W maximum (datasheet, checked 2026-11-30), plus an assumed interface and heatsink | `deviceState.m` | Add the measured interface material and heatsink. Measure as for A10. | assumed (R<sub>θJC</sub> confirmed) |
| A12 | Reference (ambient) temperature of every device | 25 °C | Laboratory | `deviceState.m` | Measure it during the test. | assumed |
| A13 | U5 is the hot position. | U5 | Choice | `deviceState.m` | Use the board design. | assumed |
| A14 | Quasi-static thermal model: T<sub>j</sub> = T<sub>ref</sub> + P·R<sub>th</sub>. The model has no thermal capacitance and no temperature ripple within a period. The loss is the mean pin power, including the gate-drive power. | – | The thermal time constants are much longer than 10 µs. | `thermalSolve.m` | Add a Z<sub>th</sub> network if the duty cycle has on/off periods. | assumed |
| A15 | The devices do not heat each other. | – | Simplification | `thermalSolve.m` | Measure the coupling on the shared heatsink. | assumed |
| A16 | Reverse drain current counts as body-diode current while V<sub>GS</sub> is below the model threshold at T<sub>j</sub>. | v<sub>t</sub> = VTO0 + DVTO − TJ·0.5/150 | Subcircuit equation | `hbridgeStress.m` | Keep it, unless the fitted model changes the threshold form. | assumed |
| A17 | The temperature dependence of the device model is the vendor's. It is checked at one elevated temperature on a few devices, including the control device. | Vendor forms of `vt`, `p0`, `ILIM` and `kd22` against `TEMP` | Decision, 2026-11-30 | `HBridge_aging.lib` | Measure R00 at room temperature and at about 125 °C on two or three devices. Refit the temperature forms if the model does not match. | assumed |

**Consequence:** at the assumed operating point, each device loses about 0.58 W. U5 then runs at about 50 °C and the cool devices at about 26 °C. That is a difference of about 24 °C. The Q2 decision point requires at least 50 °C. A02 to A05 and A10 must change to meet it.

## Degradation (all placeholders)

| ID | Assumption | Value | Basis | Where | How to correct | Status |
|---|---|---|---|---|---|---|
| A30 | PBTI raises V<sub>th</sub>. Driver: exp(γ·V<sub>GS</sub>) while V<sub>GS</sub> > 0. Shift = D<sup>1/n</sup>. | A = 6.9e-9, E<sub>a</sub> = 0.5 eV, n = 3, γ = 0.1 /V | γ and n come from the old script. A is set so that the time to end of life is a few thousand hours. | `degradationLaws.m` | Fit to the readout history of ΔV<sub>th</sub>. Use a standardized readout delay and preconditioning (JEP183/184). | assumed |
| A31 | Negative gate bias lowers V<sub>th</sub>. Driver: exp(γ·\|V<sub>GS</sub>\|) while V<sub>GS</sub> < 0. | A = 1.6e-10, E<sub>a</sub> = 0.5 eV, n = 3 | Placeholder | `degradationLaws.m` | As for A30. | assumed |
| A32 | Off-state drain bias (HTRB-like) lowers V<sub>th</sub>. Driver: (V<sub>DS</sub>/800 V)<sup>3</sup> while V<sub>GS</sub> < v<sub>t</sub>. The model does not track I<sub>DSS</sub>, because the subcircuit has no leakage parameter. | A = 3.5e-11, E<sub>a</sub> = 0.7 eV, n = 3 | Placeholder. A01 gives the bias. | `degradationLaws.m` | Fit to ΔV<sub>th</sub> and I<sub>DSS</sub>. Add a leakage parameter to the subcircuit if I<sub>DSS</sub> drifts. | assumed |
| A33 | Hot carriers lower the channel mobility term `KP0`. Driver: V<sub>DS</sub>·I<sub>D</sub> while V<sub>DS</sub> > 80 V and I<sub>D</sub> > 0.1 A. | A = 8.2e-10, E<sub>a</sub> = 0.1 eV, n = 2 | Placeholder | `degradationLaws.m` | Fit to Δg<sub>m</sub> and ΔR<sub>DS,on</sub>. See A37 for a known bias in the driver. | assumed |
| A34 | Bipolar degradation (REDG) raises `RDRIFT`, which raises both R<sub>DS,on</sub> and V<sub>f</sub>. Driver: \|I<sub>D</sub>\|<sup>2</sup> during body-diode conduction. The growth is linear in time. | A = 4.6e-9, E<sub>a</sub> = 0.25 eV, n = 1, p = 2 | Placeholder | `degradationLaws.m` | Fit to ΔV<sub>f</sub> at several currents and to ΔR<sub>DS,on</sub>. If only V<sub>f</sub> moves, map REDG to `DKD22`. | assumed |
| A35 | End-of-life limits | \|ΔV<sub>TO</sub>\| ≥ 0.4 V, `KP0` ≤ 0.8, `RDRIFT` ≥ 16 mΩ, T<sub>j</sub> ≥ 175 °C | AEC-Q101 Rev E §2.4b (checked): a part fails if it does not remain within ±20 % of the initial reading of each test. T<sub>j,max</sub> = 175 °C is confirmed by the datasheet. The 16 mΩ limit is 20 % of the 80 mΩ rating, which applies at V<sub>GS</sub> = +18 V, not at the +10 V of the model. The "5× initial leakage" criterion quoted in the literature review is not in the Rev E base document. | `degradationLaws.m`, `checkEndOfLife.m` | Express the limits as measured observables (V<sub>th</sub>, R<sub>DS,on</sub> at a fixed V<sub>GS</sub>, V<sub>f</sub>), each relative to its own R00 value. | assumed (20 % rule confirmed) |
| A36 | Step control. Each step moves the fastest parameter by δ: 0.02 V for ΔV<sub>TO</sub>, 0.01 for `KP0` and 0.8 mΩ for `RDRIFT`. The longest step is 1000 h. The stress is constant within a step. | as listed | Choice | `degradationLaws.m` | Halve δ and check that the time to end of life changes by less than a few percent. | assumed |
| A37 | The stress drivers use the drain pin current. It includes the displacement current of C<sub>oss</sub>. The HCI driver therefore counts C<sub>oss</sub> charging as overlap power (about 1.7 W, against 0.58 W of total loss). | – | Pin currents are the only currents saved | `hbridgeStress.m` | Save the channel current of the die (`B1` in `MSCSICFET1200SMB`) and use it for A33. | assumed |
| A38 | BTI does not recover, and readouts do not interrupt the stress. | – | Simplification | `degradationLaws.m` | Model recovery from the readout delay data. Count each pause as a thermal cycle. | assumed |
| A39 | Mission profile: continuous operation at one operating point. There is no on/off cycling, so no law drives `RSPKG` or `KILIM`. | – | Simplification | `agingRun.m` | Add the planned test schedule. Add a package-fatigue law if the test has thermal cycles. | assumed |
| A40 | Aging shifts measured at room temperature apply unchanged at every temperature. For example, `DVTO` is one offset at all T<sub>j</sub>, and aging does not change dV<sub>th</sub>/dT. | – | Readouts at room temperature only, decision 2026-11-30 | `applyDamage.m`, `HBridge_aging.lib` | Near the end of aging, repeat the elevated-temperature R00 measurements on the hot device and the control device. Compare the temperature coefficients. | assumed |
