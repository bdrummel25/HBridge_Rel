# To-do list

The IDs in brackets refer to `docs/assumptions.md`. Mark an item done with `[x]` and add the date.

## 1. Literature for mechanistic and empirical modeling

Goal: a collection of primary sources for each degradation mechanism. Each number in the model must trace to a source that someone has read in full.

- [ ] **1.1 Retrieve the full texts.** The literature review (`docs/literature_review.md`, section "Full texts to retrieve") lists the key papers in order of priority. The cloud session could not open them, because the network blocked the publisher sites. Brian can retrieve them through the Sandia library.
- [ ] **1.2 Set up the reference library.**
  - Keep one BibTeX file in the repository: `docs/literature/references.bib`.
  - Keep one index in the repository: `docs/literature/index.md`. It lists each source by mechanism, with its status (to retrieve, retrieved, numbers checked).
  - Keep the PDFs outside Git, for example in a shared Sandia folder, because of copyright. The index gives the file name of each PDF.
- [ ] **1.3 Check every number in the literature review against the full text.** Mark each value as checked, corrected or removed.
- [ ] **1.4 Cover each mechanism with mechanistic sources, not only fitted constants.**
  - [ ] Static BTI (PBTI and NBTI). Include near-interface and border-trap models that do not rely on the simple SRH exponential depth dependence. Quantum confinement in inversion and accumulation breaks the Maxwell-Boltzmann picture. [A30, A31, A38]
  - [ ] Gate switching instability under bipolar gate switching (Feil, Grasser et al., IEEE TED 2024, Parts I and II). [A30, A31]
  - [ ] Off-state drain bias (HTRB and dynamic reverse bias), including the oxide field over the JFET region in planar devices. [A32]
  - [ ] Bipolar degradation of the body diode (threshold carrier density, glide activation energy, buffer layers). [A34]
  - [ ] Hot-carrier degradation in vertical SiC MOSFETs. Confirm whether it matters at the operating point. [A33]
  - [ ] Package and thermal fatigue, for later power-cycling work. [A39]
- [ ] **1.4a Review interface-trap and border-trap models** for the device model (added 2026-12-01). Level 1 is in the code: charged traps from PBTI, NBTI and GSI lower KP0 through Coulomb scattering [A43 to A45]. Review:
  - the mobility models for Coulomb scattering by interface and border traps, including the distance of a border trap from the channel (`wBT`) and screening in inversion;
  - level 2: a gate-voltage-dependent occupancy of the new states, which stretches the transfer curve instead of shifting it;
  - level 3: a subthreshold region in the subcircuit with a swing set by D<sub>it</sub> (the vendor model has a hard cut-off at V<sub>th</sub>);
  - the temperature dependence of the trap occupancy between 293 K and 448 K;
  - methods that separate N<sub>ot</sub> and N<sub>it</sub> in the B1505A readouts (midgap, subthreshold swing, hysteresis per JEP184).
- [ ] **1.5 Collect the standards.** Get AEC-Q101 Rev E, AQG 324 Release 04.1/2025, JEP183A, JEP184 and JEP195. Record the exact test conditions and pass criteria. [A35]
- [ ] **1.6 Ask Microchip** for the qualification data of the MSC080SMB120B4: HTGB, HTRB, body-diode stress and gate switching stress.
- [ ] **1.7 Update the law forms in `degradationLaws.m`** from the checked sources, and update the register. The literature review proposes these changes:
  - a gate switching term driven by the cycle count;
  - a threshold-based REDG term;
  - removal or demotion of the HCI term.

## 2. Device measurements to baseline the H-bridge

Goal: a measured starting state for every device and a measured thermal path. Save all data under `measurements/B1505A/` in the layout of its README.

- [ ] **2.1 Fix the readout protocol before the first measurement.** Choose the preconditioning, the sweep step and the readout delay after JEP183A. Use the same protocol for every later readout. [A38]
- [ ] **2.2 Choose and label the devices.** Four board devices and at least one control device from the same lot. Fill in `measurements/B1505A/devices.csv`.
- [ ] **2.3 Pristine readout R00 at room temperature on every device.** [A07]
  - [ ] Transfer curve I<sub>D</sub>–V<sub>GS</sub> at low V<sub>DS</sub>, and at V<sub>GS</sub> = V<sub>DS</sub>.
  - [ ] Output curves at V<sub>GS</sub> = 10, 15, 18 and 20 V, pulsed at high current.
  - [ ] Body-diode I<sub>SD</sub>–V<sub>SD</sub> at V<sub>GS</sub> = −5 V, from 10 mA to above 4 A.
  - [ ] C<sub>iss</sub>, C<sub>oss</sub> and C<sub>rss</sub> against V<sub>DS</sub> up to 800 V. [A08, A37]
  - [ ] Internal gate resistance from the C<sub>iss</sub> impedance.
  - [ ] I<sub>DSS</sub> at 800 V with V<sub>GS</sub> = 0 and −5 V. [A32]
  - [ ] I<sub>GSS</sub> at both gate polarities.
  - [ ] V<sub>th</sub> hysteresis and subthreshold swing.
- [ ] **2.4 R00 at about 125 °C on two or three devices, including the control device.** This checks the temperature dependence of the vendor model. [A17]
- [ ] **2.5 Repeatability.** Measure the control device several times. Its spread sets the noise floor for the Q4 milestone.
- [ ] **2.6 TSEP calibration.** Body-diode V<sub>SD</sub> at one low current against temperature, at four or five temperatures.
- [ ] **2.7 Thermal resistance.** Measure R<sub>th</sub> and Z<sub>th</sub> with the TSEP, in free air (hot position) and on the planned heatsink (cool positions). [A10, A11, A14]
- [ ] **2.8 Fit the model to R00.** Write a MATLAB script that sets the subcircuit parameters of each device from its R00 curves and updates `deviceState.m`. [A07, A16]
- [ ] **2.9 Measure the load inductors** at 100 kHz: inductance, winding resistance and self-resonance. [A04]
- [ ] **2.10 Optional: stand-alone stress on spare devices** (HTGB+, HTGB−, HTRB, body-diode current) with log-spaced readouts. This gives first measured constants before the board runs. [A30 to A34]

## 3. Other open items

- [ ] **3.1 Choose the operating point and the stress levels.** Decided 2026-12-01: leg A at +20/−8 V, leg B at +18/−5 V (reference), 960 V bus, T<sub>j</sub> = 175 °C on all four devices. Open: run `sweep_rg.m` and set `RG_A` and `RG_B` for ≥ 50 V/ns (3.1b). Check that the drift exceeds the repeatability (2.5) within the test time. [A01, A05, A12]
- [ ] **3.1c Possible later: one bus-voltage step (960 V to 800 V)** to separate the off-state term from NBTI. Decided 2026-12-01: not now; the bus stays at 960 V. With the assumed laws the step signal is a few mV, so first compare it with the repeatability (2.5). Static HTRB and negative HTGB on spare devices (2.10) separate the two terms more directly. [A01, A32]
- [x] **3.1b Run `matlab/scripts/sweep_rg.m`** (2026-12-01). Peak dV/dt is about 170 V/ns for every R<sub>G</sub> from 0.05 to 2.2 Ω, so R<sub>G</sub> stays at 2.2 Ω. The turn-off current sets dV/dt. The model has no parasitics [A06], so the board value will be lower. Check the 10–90 % value in the next run. [A05]
- [ ] **3.1a Consider V<sub>GS,off</sub> as a control lever.** One device with V<sub>GS,off</sub> at or above about −3 V would show BTI without gate switching instability (Feil et al. 2024; see `docs/literature/checks.md`). Measure the onset for the MSC080SMB120B4 first.
- [ ] **3.2 Correct the gate drive.** The datasheet recommends 15 to 18 V on and −5 V off. The model uses +10 V. [A05]
- [ ] **3.3 Correct R<sub>th,jc</sub>.** The MSC080SMB120B4 datasheet gives 0.72 K/W typical and 0.93 K/W maximum. [A11]
- [ ] **3.4 Save the channel current** of each die (`B1` in `MSCSICFET1200SMB`) and use it for the overlap driver. [A37]
- [ ] **3.5 Answer the kickoff questions** in `docs/kickoff_review.md` section 5: leg phase shift, hardware operating point, gate voltages, hot position and control device.
- [ ] **3.6 Update `CLAUDE.md`.** Its "Software architecture" section still says that MATLAB scales the device parameters with temperature. The decision of 2026-11-25 replaced that.
- [ ] **3.7 Run `run_aging.m` with LTspice** and compare it with the stand-in result.
- [ ] **3.8 Add the board parasitics after the circuit is built** (decided 2026-12-01: not before). Fit them to the measured waveforms (ringing frequency, overshoot, gate ringing). Make each one a parameter in `matlab_params.inc`. [A06]
  - Power-loop inductance: drain inductance of each device, and DC-link ESL and ESR at the bridge. It sets the V<sub>DS</sub> overshoot and ringing.
  - External gate-loop inductance, the driver output resistance and current limit, the driver delays and their mismatch. They set the gate overshoot and undershoot (minimum V<sub>GS</sub> for gate switching instability) and the effective dead time.
  - Common-mode capacitance of the isolated high-side drivers and their supplies. At high dV/dt it can disturb V<sub>GS</sub> of U5 and U7 only.
  - Switch-node capacitance: winding capacitance of L1 and L2, tab-to-heatsink capacitance of U6 and U8, PCB capacitance. It causes current spikes, lowers dV/dt and can remove zero-voltage switching.
  - Load inductor core loss and saturation.
  - Then run a sensitivity sweep of peak V<sub>DS</sub>, minimum and maximum V<sub>GS</sub>, loss and dV/dt.
- [ ] **3.9 Load of the reliability test.** Will PCB048 drive a transformer (leakage and magnetizing inductance, DC blocking capacitor, secondary side) or an inductive load on J2/J3? Replace the stand-in load. [A04]
- [ ] **3.10 Gate drive of the board.** Measure VDD and VEE at TP1/TP3 and at the test points of the other three drivers, or get them from the designer. Check whether R10, R21 and R24 (fitted for Q2 to Q4, not for Q1) are intended. Choose the levels of each leg within the 25 V limit of the UCC14241 (proposal: leg A +18/−7 V, leg B +18/−5 V) and set the dividers. Then model the separate on/off resistors (2.35 Ω, 10 Ω) and the Miller clamp. [A05]
- [ ] **3.11 Layout of PCB048.** Get the Altium layout, or the stack-up and the geometry of the power loop and the gate loops, to estimate the parasitics before measurement (see 3.8). [A06]
- [ ] **3.12 MOSFET pinout.** The schematic symbol is G3R30MT12K (pins 1 D, 2 S, 3 Kelvin S, 4 G). Confirm that the MSC080SMB120B4N has the same pin order.
- [ ] **3.13 Cooling strategy for T<sub>j</sub> = 150 to 175 °C** with the fan heatsink HS1 (fan off, reduced speed or an added thermal barrier). Keep the electro-thermal loop gain below 1: at 175 °C and 20 K/W it was about 0.8 (run 261201_1051). [A10, A15]
- [ ] **3.14 Transformer current sensor range.** AMC3302 (±50 mV) with the 15 mΩ shunt R100 is linear to ±3.3 A, but the load current peaks near 18 A. Consider AMC3301 (±250 mV) with a smaller shunt, for example 10 mΩ (±25 A).
- [ ] **3.15 Board files in the repository.** Decide whether the PCB048 Rev A schematic PDF and BOM may be committed (Sandia design by another author). They are not in the repository now.
- [ ] **3.16 Replace R1 (200 Ω bleeder) with the 6 MΩ voltage-sensing divider** of the board. [A42]
- [ ] **3.17 Put the Schottky diodes back into the model.** Removed on 2026-12-01. With D1 to D4 and the MOSFETs at 150 °C, LTspice stalled at the start (time step about 2×10<sup>−14</sup> s). The stall persisted with CJO = 1 pF, with 20 nH lead inductance, with Gear integration, without `startup` (then it ran but took about 3 min), with a bus-only ramp, and with a smoothed piecewise-linear diode (then it ran in the GUI but took 5 to 10 min). It did not occur at 27 °C (about 55 s). Next steps: find which diode position triggers it (diodes across the conducting or the blocking devices), test the Normal solver, and smooth the V<sub>DS</sub> = 0 branch switch of the vendor MOSFET model. Meanwhile the body diodes carry the dead-time current, so the losses are higher than on the board. [A34, A46]
  - Speed test with the smoothed diodes at 150 °C (2026-12-01, Alternate solver): baseline (1 ns, 180 to 230 µs) 235 s; `t_max` = 5 ns 263 s (no gain); window 60 to 110 µs 110 s. The run time scales with the simulated time, about 1 s per µs. Results with the diodes: losses 4.5 to 4.8 W per device (about 7.4 to 7.9 W without them), switch-node dV/dt (10–90 %) 54 V/ns (about 146 V/ns without them; QL-10 needs ≥ 50 V/ns), load current 18.1 A peak. The short window changed the losses by ≤ 0.37 %, the peak current by 0.23 % and dV/dt by 0.0 %. The Normal solver was slower than Alternate for the baseline (stopped before the end).
- [ ] **3.18 Set the junction-temperature limit from the failure modes.** The aging loop stops at T<sub>j</sub> ≥ 200 °C, which is only a guard against runaway [A35]. Replace it with the lowest temperature at which another failure mode starts, for example package or die-attach failure above 175 °C. Run 261201_1302 reached 200 °C on leg A at 3508 h; leg A passed 175 °C at about 850 h.
- [ ] **3.19 Write the calibration of the degradation laws** (`fitDegradationLaws.m`). The strategy is recorded in `docs/degradation_mechanisms.md` section 12. Fit the law constants to the readout history with a fast forward model of the laws, driven by a stress table per readout interval (measured T<sub>j</sub>, gate levels, bus, frequency, and the waveform quantities from one LTspice run per interval). No LTspice inside the optimizer. Use the literature ranges as priors, and the control and spare-device tests (2.10, 3.1a) to separate the mechanisms. [A30 to A34, A41, A43 to A45, A48]

