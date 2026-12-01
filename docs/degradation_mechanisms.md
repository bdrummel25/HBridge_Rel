# Degradation mechanisms in the H-bridge SiC MOSFETs

This document explains the degradation mechanisms that the HBridge_Rel framework tracks or considers. For each mechanism, it answers five questions:

1. Why does the mechanism matter?
2. How does it apply to typical operation, and to this H-bridge?
3. What is the physical mechanism?
4. Which models describe it, and which model does the framework use?
5. How can a test accelerate the mechanism, and how can this experiment isolate it?

The document collects material from `docs/literature_review.md`, `docs/literature/checks.md` and `docs/assumptions.md`. Where these files disagree, `checks.md` takes precedence, because it records the full-text checks. The numbers in brackets (for example, entry 15) refer to `docs/literature/index.md`. The IDs in brackets (for example, [A41]) refer to `docs/assumptions.md`.

**Status of the numbers.** Some sources are checked against the full text, and some are known only from abstracts and excerpts. Each section says which applies. Every model constant in this document is an assumed value until the readouts of this project fit it.

## Contents

1. [Operating point used for the estimates](#1-operating-point-used-for-the-estimates)
2. [Summary of the mechanisms](#2-summary-of-the-mechanisms)
3. [Positive bias temperature instability (PBTI)](#3-positive-bias-temperature-instability-pbti)
4. [Negative bias temperature instability (NBTI)](#4-negative-bias-temperature-instability-nbti)
5. [Gate switching instability (GSI)](#5-gate-switching-instability-gsi)
6. [Off-state drain bias and dynamic reverse bias](#6-off-state-drain-bias-and-dynamic-reverse-bias)
7. [Hot-carrier degradation](#7-hot-carrier-degradation)
8. [Bipolar degradation of the body diode](#8-bipolar-degradation-of-the-body-diode)
9. [Package and thermal fatigue](#9-package-and-thermal-fatigue)
10. [Gate-oxide breakdown](#10-gate-oxide-breakdown)
11. [How the mechanisms interact in this experiment](#11-how-the-mechanisms-interact-in-this-experiment)
12. [Calibration of the degradation laws](#12-calibration-of-the-degradation-laws)
13. [Stress levers available on the H-bridge](#13-stress-levers-available-on-the-h-bridge)
14. [Open questions](#14-open-questions)

## 1. Operating point used for the estimates

The estimates in this document use the simulated operating point in the table below, as of 2026-12-01. All values are assumed until the board exists. The model results come from aging run 261201_1302, which used the constants in `degradationLaws.m` of that date.

| Quantity | Value | Register ID |
|---|---|---|
| Device | Microchip MSC080SMB120B4 (1.2 kV planar SiC MOSFET, 80 mΩ at +18 V) | – |
| Gate drive | Leg A (U5, U6): +20 / −8 V, accelerated. Leg B (U7, U8): +18 / −5 V, the datasheet recommendation and the reference. The board's isolated supplies allow at most 25 V in total, so leg A would be +18 / −7 V on the board. | A05 |
| Bus voltage | 960 V (0.8 of the rated V<sub>DS</sub>, the HTRB level of AQG 324 QL-05) | A01 |
| Switching frequency | 100 kHz | A02 |
| Load current | about 18 A peak (stand-in load) | A04 |
| Schottky diodes | On the board, an antiparallel SiC Schottky diode sits across each MOSFET. They are not in the model at present (to-do 3.17), so the body diodes carry the dead-time current. | A46 |
| Loss per device at t = 0 | 6.7 W (leg A) and 7.2 W (leg B) at 150 °C | – |
| Junction temperature | 150 °C at t = 0, set by poor cooling to a 25 °C ambient (about 18 K/W). The thermal resistance then stays fixed, so T<sub>j</sub> follows the loss. | A10, A12 |
| Gate cycles | 3.6×10<sup>11</sup> in 1000 h; 10<sup>11</sup> in about 280 h | – |
| Switch-node dV/dt (10–90 %) | about 146 V/ns (about 54 V/ns with the Schottky diodes) | A05 |

## 2. Summary of the mechanisms

| Mechanism | Main observable | Driver | Temperature sensitivity | Expected effect at this operating point | Model term |
|---|---|---|---|---|---|
| PBTI | V<sub>th</sub> up | Positive V<sub>GS</sub>, time | Weak (E<sub>a</sub> about 0.1 eV) | The largest term: about +0.28 V (leg A) and +0.27 V (leg B) after 3508 h | `pbti` [A30] |
| NBTI | V<sub>th</sub> down | Negative V<sub>GS</sub>, time | Uncertain (0.2 to 1.1 eV) | About −0.06 V after 3508 h; mostly recoverable in real devices | `nbti` [A31] |
| GSI | V<sub>th</sub> up, R<sub>DS,on</sub> up | Bipolar gate cycles below about −3 V | None significant in one study | Saturates at about +0.14 V (leg A, −8 V) and +0.07 V (leg B, −5 V); explains most of the difference between the legs | `gsi` [A41] |
| Off-state drain bias, DRB | V<sub>th</sub> down, I<sub>DSS</sub> up | V<sub>DS</sub> while off, dV<sub>DS</sub>/dt | Unknown | About −0.08 V after 3508 h at 960 V | `off` [A32] |
| Hot carriers | g<sub>m</sub> down, V<sub>th</sub> shift | V<sub>DS</sub> and I<sub>D</sub> together | Weak or negative (in Si) | Probably negligible | `hci`, switched off [A33] |
| Charged traps (from PBTI, NBTI, GSI) | Channel mobility down (KP0), R<sub>DS,on</sub> up | The V<sub>th</sub> terms above, as a trap density | Through the V<sub>th</sub> terms | KP0 falls to 0.854 (leg A) and 0.899 (leg B) after 3508 h; this drives the loss and T<sub>j</sub> up | `DNT`, `KP0` [A43 to A45] |
| Bipolar degradation | V<sub>SD</sub> up, R<sub>DS,on</sub> up | Hole density during diode conduction | Onset threshold changes with T; glide E<sub>a</sub> 0.23 to 0.27 eV | Not expected on the board: the Schottky diodes carry the dead-time current. In the model without them, the current density is far below the onset. | `redg`, with a threshold [A34] |
| Package and thermal fatigue | R<sub>th</sub> up, V<sub>DS</sub> up | Temperature swings ΔT<sub>j</sub> | Strong (through ΔT<sub>j</sub> and T<sub>j,max</sub>) | Small, because the test runs continuously | None yet [A39] |
| Gate-oxide breakdown | I<sub>GSS</sub> up, then short | Oxide field, time | Strong | Not expected within the test | None |

The model results in this table come from aging run 261201_1302 (figure 2 of that run; values read from the figure are approximate). The run stopped at 3508 h, when leg A reached the 200 °C temperature guard. At that time the net shift was +0.272 V on leg A and +0.195 V on leg B. The high-side and low-side devices of each leg behave almost the same. All values depend on the assumed constants and are not predictions for the real devices.

## 3. Positive bias temperature instability (PBTI)

### Why it matters

PBTI raises V<sub>th</sub> while the gate is on. A higher V<sub>th</sub> lowers the gate overdrive at a fixed V<sub>GS,on</sub>. This raises R<sub>DS,on</sub> and the conduction loss, and it changes the switching transients. The AEC-Q101 failure criterion is a drift of more than 20 % of the initial reading. For a V<sub>th</sub> near 3 V, that is about 0.6 V. PBTI is also the mechanism that the HTGB qualification test measures, so vendor data exist for it.

### Relevance to typical operation

Every MOSFET in a converter spends part of each period at positive gate bias. In a DAB or an H-bridge, this is close to half of the operating time. Vendor HTGB data on commercial 1.2 kV parts show +0.1 to +0.3 V after 1000 h (entries 22, 23). The test conditions are +20 to +22 V and 150 to 175 °C. In the H-bridge, the devices see +20 V (leg A) or +18 V (leg B) for about half of the time. In run 261201_1302, PBTI gives about +0.28 V (leg A) and +0.27 V (leg B) after 3508 h, while T<sub>j</sub> rises from 150 °C to 202 °C and 179 °C.

### Physical mechanism

- Electrons from the inversion layer are captured by defects in the oxide close to the SiO<sub>2</sub>/SiC interface. These near-interface traps and border traps have levels near or above the SiC conduction band edge. The captured negative charge raises V<sub>th</sub>.
- Charge exchange with these traps follows non-radiative multiphonon (NMP) theory (entries 45, 46, 59). Each trap has its own capture and emission time constants. A wide distribution of time constants gives a drift that is close to log(t), or a power law with a small exponent.
- Part of the shift recovers when the bias is removed. The other part is quasi-permanent on the time scale of the experiment. More than 80 % of the measured BTI can recover in some devices (entry 18). The measured shift therefore depends on the delay between stress and readout.
- At the 4H-SiC interface, quantum confinement changes the carrier density in inversion. The simple Maxwell-Boltzmann and SRH picture does not apply, so apparent activation energies can be small, negative or bias dependent.
- At high positive gate bias, hole generation can produce a negative shift that competes with electron trapping (entry 28). The sign of the net PBTI shift can therefore reverse at high V<sub>GS</sub>.

### Models

- **Empirical power law.** ΔV<sub>th</sub> = A·t<sup>β</sup>, with β between 0.03 and 0.17 in published SiC data (entries 21, 22, 23). Bonkoungou et al. fit β ≈ 0.1 (entry 15, checked).
- **Logarithmic law.** ΔV<sub>th</sub> = a + b·log(t). This form follows from a uniform distribution of tunnelling distances or time constants (entry 25). Over 10<sup>2</sup> to 10<sup>4</sup> h, it is almost the same as a power law with β ≈ 0.1.
- **Physics-based trap ensemble.** Comphy uses NMP charge trapping with defect bands (entries 47, 59, 62, 63, 88). It predicts stress and recovery from one parameter set. It needs measured stress and recovery traces to fit the trap bands.
- **Framework model [A30, A48].** The damage state D grows at the rate R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨exp(γ·V<sub>GS</sub>) for V<sub>GS</sub> > 0⟩. The shift is (D + D<sub>0</sub>)<sup>1/n</sup> − D<sub>0</sub><sup>1/n</sup>, with D<sub>0</sub> = R<sub>anchor</sub>·t<sub>0</sub> and t<sub>0</sub> = 1 h. The constants are A = 1.05×10<sup>−11</sup>, E<sub>a</sub> = 0.1 eV, n = 10 and γ = 0.1 /V. A is computed so that the law gives 0.25 V after 1000 h at +20 V and 175 °C.

**Why the time offset t<sub>0</sub>.** The published exponents (β ≈ 0.1) come from readouts between about 1 h and 1000 h. A pure t<sup>1/n</sup> law extended to t = 0 has an infinite initial rate. With n = 10 it gives 40 % of the 1000 h shift after 36 s and 25 % after 4 ms. Such a fast early component exists, but it is the recoverable trapping that shows as V<sub>th</sub> hysteresis and that the JEP183A conditioning pulse sets before each readout. It therefore belongs to the R00 reference, not to the drift. With t<sub>0</sub> = 1 h the shift starts linearly from zero and follows t<sup>0.1</sup> for t ≫ t<sub>0</sub>. At the anchor, PBTI is 0.018 V after 1 h instead of 0.125 V without the offset. The first log-spaced readouts (1, 3, 10 h) will fit t<sub>0</sub>.

A property of this law form controls the sensitivity of the prediction. For t ≫ t<sub>0</sub> and n = 10, a rate ten times higher raises the shift by only 26 %. Therefore, A, E<sub>a</sub> and γ have little effect on the predicted drift. The exponent n and the end-point anchor have a large effect.

### How to accelerate it

- Raise V<sub>GS,on</sub>. HTGB uses the maximum rated V<sub>GS</sub>, which is +21 V for this device (AEC-Q101 B2, AQG 324 HTGB).
- Raise T<sub>j</sub>. HTGB uses T<sub>j,max</sub>, which is 175 °C. With E<sub>a</sub> near 0.1 eV, temperature has a small effect.
- Extend the time at positive bias. A duty cycle above 50 % increases the on-time.
- Note that the voltage acceleration depends on the readout delay (entry 18). The mechanism also changes between moderate and high bias (+25 V against +35 V). One γ value cannot cover both HTGB levels and the operating V<sub>GS</sub>.

### How to isolate it in this experiment

- At one operating point, PBTI, NBTI and the off-state term all scale with time. Only the exponent of the readout history and the recovery behaviour separate them.
- A temperature contrast cannot identify E<sub>a</sub>. A difference of about 120 °C gives a shift ratio of only about 1.1 with E<sub>a</sub> = 0.1 eV and n = 10. Since 2026-12-01 all four devices start at the same temperature.
- Use the JEP183A readout with a fixed conditioning pulse and a recorded delay (to-do 2.1). JEP184 describes how to separate drift, transient shift and hysteresis.
- Stand-alone HTGB on spare devices gives a PBTI-only reference (to-do 2.10).

## 4. Negative bias temperature instability (NBTI)

### Why it matters

NBTI lowers V<sub>th</sub> while the gate is at negative bias. A lower V<sub>th</sub> reduces the margin against parasitic turn-on from Miller coupling during fast dV<sub>DS</sub>/dt transients. In a bridge leg, that can cause shoot-through. It also offsets part of the PBTI and GSI shifts, so it affects the net drift that a readout shows.

### Relevance to typical operation

Most SiC gate drivers use a negative off-level between −2 and −5 V. Leg B uses −5 V, which is the datasheet recommendation, and leg A uses −8 V. Published negative-bias shifts are small. A trench study stayed below 50 mV after 500 h at −10 V and 150 °C. A review reports less than 0.2 V after 2500 h at −10 V and 175 °C. Both values come from excerpts and are not checked. In modern devices, most of the NBTI shift recovers (entry 18). In run 261201_1302 the model gives about −0.065 V (leg A) and −0.055 V (leg B) after 3508 h.

### Physical mechanism

- In accumulation, holes are captured by oxide and border traps with levels near the SiC valence band edge. The positive charge lowers V<sub>th</sub>.
- The same NMP description applies as for PBTI. The hole-trap population differs from the electron-trap population, so the time constants and the recovery differ.
- Hole capture also causes the V<sub>th</sub> hysteresis between up and down sweeps (entries 61, 64). This hysteresis is a measurement artefact for aging if the readout protocol does not control it.

### Models

- The same power-law, logarithmic and Comphy forms as for PBTI apply.
- **Framework model [A31].** R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨exp(γ·|V<sub>GS</sub>|) for V<sub>GS</sub> < 0⟩. The same time offset t<sub>0</sub> applies as for PBTI [A48]. The constants are A = 3.79×10<sup>−20</sup>, E<sub>a</sub> = 0.5 eV, n = 10 and γ = 0.1 /V. A is computed so that the law gives −0.05 V after 1000 h at −10 V and 150 °C.
- The model assumes no recovery [A38]. This assumption overestimates NBTI at a readout made after a long delay.

### How to accelerate it

- Make V<sub>GS,off</sub> more negative. HTGB at negative bias uses the minimum rated V<sub>GS</sub>, which is −10 V for this device.
- Raise T<sub>j</sub>. The published activation energy ranges from about 0.23 eV to about 1.1 eV (the 1.1 eV attribution is not confirmed). NBTI may therefore be more temperature sensitive than PBTI.
- Shorten the readout delay. A short delay captures more of the recoverable part.

### How to isolate it in this experiment

- A negative gate bias also drives GSI when the gate switches. A static negative-bias stress on a spare device separates NBTI from GSI.
- NBTI and the off-state drain-bias term act in the same half period and have the same sign. At a fixed 960 V bus, the data cannot separate them. Treat them as one fitted negative term, or change the bus voltage in one test phase.
- A recovery series after a readout (several delays) measures the recoverable fraction directly.

## 5. Gate switching instability (GSI)

### Why it matters

GSI is a V<sub>th</sub> drift that occurs only when the gate switches between inversion and accumulation. It is driven by the number of switching cycles, not by the time at bias. At 100 kHz, a converter accumulates 10<sup>11</sup> cycles in about 280 h. AQG 324 added a dedicated dynamic gate stress test (QL-09) for this reason. JEDEC JEP195 also describes it. Static HTGB data do not include GSI, so a lifetime estimate from HTGB alone can underestimate the drift in switching operation.

### Relevance to typical operation

Any hard-switched or soft-switched converter with a negative gate off-level sees GSI. The H-bridge switches every device at 100 kHz, leg A between +20 V and −8 V and leg B between +18 V and −5 V. GSI is therefore active in all four devices. For a planar device at +18/−5 V, Bonkoungou et al. show a GSI drift of a few tens of mV at 10<sup>10</sup> to 10<sup>11</sup> cycles (entry 15, checked, read from a log-scale figure). The drift reaches several hundred mV only at −8 to −10 V. In the model, the undershoot takes the minimum V<sub>GS</sub> to −8.85 V on leg A and −5.87 V on leg B, so the GSI term saturates at about +0.14 V and +0.07 V. It is the main reason why leg A drifts more. The board's active Miller clamp and its 10 Ω turn-off resistor will change the undershoot, and with it the GSI stress [A05]. GSI does not depend on temperature in the trench devices of Feil et al.

### Physical mechanism

The mechanism is from Feil et al. and Grasser et al. (entries 1 and 2, checked) and their related work (entries 51 to 54).

- Each transition from accumulation to inversion, and back, brings holes and electrons to the same interface defects. Recombination at these defects releases energy locally. The process resembles charge pumping.
- The recombination energy drives defect reactions. Grasser et al. model a species X that defects A release when they are pumped. X first activates a site B (B<sub>0</sub> → B) and then deactivates it (B → B<sub>2</sub>). This competition gives the observed saturation and, at very high V<sub>GS,on</sub>, a reversal.
- The created defects are acceptor-like interface states with levels close to E<sub>C</sub>. They charge in the weak-to-strong inversion range. They stretch the C–V curve and the transfer curve near threshold, instead of shifting them rigidly. GSI does not create fixed oxide charge.
- Optical spectroscopy shows light emission from recombination at interfacial point defects during gate switching (entry 54). This supports the recombination picture.
- GSI needs a low level below about −3 V, so that the interface goes into accumulation. It also needs a high level that reaches inversion. Above −3 V, GSI is suppressed in the trench devices of Feil et al. The onset for the planar MSC080SMB120B4 is not known.
- An undershoot counts as the low level. A 200 ns undershoot to −10 V in each period gave the same drift as a static low level of −10 V.
- A longer rise time reduced the drift in the trench devices. The fall time had no effect. Other studies report a dependence on both.
- GSI is quasi-permanent. Its annealing has an activation energy of about 2 eV. The recovery time constant is about 10<sup>22</sup> s at room temperature. Habersat and Lelis found that GSI damage anneals at 300 °C (entry 86), which a packaged device cannot reach.

### Models

- **Rate-equation model (Grasser et al., Part II).** dA/dn = −cA, dB<sub>0</sub>/dn = −k<sub>1</sub>B<sub>0</sub>X, dB/dn = k<sub>1</sub>B<sub>0</sub>X − k<sub>2</sub>BX, dX/dn = cA − k<sub>1</sub>B<sub>0</sub>X − k<sub>2</sub>BX. The closed form is B(n) = B<sub>t</sub>/(r − 1)·[f(R, n, c) − f(rR, n, c)], with f(ρ, n, c) = exp(−ρ(1 − exp(−cn))). For small n, B ≈ A<sub>t</sub>·c·n, which gives a cycle exponent of 1. log(c) is normally distributed. The published constants come from trench test structures and do not transfer to a planar device without a fit.
- **Stretched exponential (Bonkoungou et al., entry 15).** ΔV<sub>th,GSS</sub> = ΔV<sub>max</sub>·(1 − exp(−(N/N<sub>char</sub>)<sup>β</sup>)). ΔV<sub>max</sub> and N<sub>char</sub> depend on V<sub>GS,on</sub> and V<sub>GS,off</sub>, and |V<sub>GS,off</sub>| has the strongest effect. When the gate condition changes, the present drift maps to an equivalent cycle count on the new curve. Miner's rule does not apply, because the drift saturates and depends on the history.
- **Power law in N.** Several sources report cycle exponents from 0.25 to 0.5 (entry 13) or close to 1 before saturation (entry 1). A plain power law does not saturate, so it overestimates long-term drift.
- **Framework model [A41].** The framework uses the stretched exponential. ΔV<sub>max</sub> = 0.025 V/V·(V<sub>crit</sub> − min V<sub>GS</sub>), with V<sub>crit</sub> = −3 V, N<sub>char</sub> = 3×10<sup>11</sup> and β = 0.8. It counts only cycles that reach inversion and go below V<sub>crit</sub>. The minimum V<sub>GS</sub> includes undershoot. The model has no temperature factor. N<sub>char</sub> and β are assumed.
- A rigid `DVTO` shift is only an approximation of GSI, because GSI also changes the shape of the transfer curve near threshold [A07].

### How to accelerate it

- Make V<sub>GS,off</sub> more negative. This is the strongest lever. AQG 324 QL-09 uses V<sub>GS,min</sub> − 0.5 V to V<sub>GS,min</sub>, so about −10 V for this device. On the board, the 25 V limit of the isolated supplies limits this lever: a more negative off-level requires a lower on-level.
- Raise V<sub>GS,on</sub> up to about +20 V. Feil et al. found a reversal at +25 V, so very high levels do not simply accelerate GSI.
- Raise the switching frequency. The drift follows the cycle count, so a higher frequency gives the same drift in less time. QL-09 allows 25 to 1000 kHz.
- Allow larger undershoot, or use a faster gate rise time (smaller gate resistance).
- Do not rely on temperature. QL-09 runs at 25 °C.

### How to isolate it in this experiment

- At one frequency, the cycle count is proportional to time. GSI and BTI then have the same time support. The exponent of the readout history separates them only weakly.
- **Control device with V<sub>GS,off</sub> at or above −3 V (to-do 3.1a).** It shows BTI without GSI, and the other devices show both. Measure the onset on a spare device first.
- **One frequency step.** A change in frequency changes the cycle rate and not the time-driven rates.
- **Gate-only stress on a spare device (JEP195).** Use V<sub>DS</sub> = 0 at the board gate levels. This gives ΔV(N) and V<sub>crit</sub> for this device.
- Record the minimum V<sub>GS</sub> per period on the board, including undershoot.

## 6. Off-state drain bias and dynamic reverse bias

### Why it matters

In the off state, the device blocks the bus voltage. The high drain voltage produces a high field in the gate oxide over the JFET region of a planar device. That field can inject or trap charge, shift V<sub>th</sub> and increase leakage. Under switching, the fast dV<sub>DS</sub>/dt adds displacement currents and gate transients. AQG 324 tests this with HTRB (QL-05) and dynamic reverse bias (QL-10). A fivefold increase of I<sub>DSS</sub> counts as a failure in QL-05.

### Relevance to typical operation

Every device in a bridge blocks the bus voltage for about half of each period. The H-bridge blocks 960 V, which is 0.8 of the rated V<sub>DS</sub>. This equals the QL-05 HTRB level and is above the QL-10 minimum of 0.5 V<sub>DS,max</sub>. Published shifts are small. A 650 V planar part shifted by less than 4 % under pulsed HTRB (entry 29). Three 1.2 kV devices shifted by about −47 mV under DRB (entry 30). Another DRB study found drifts at or below 1 % after 1000 h (entry 31). These are excerpts and are not checked. In run 261201_1302 the model gives about −0.08 V after 3508 h for every device.

### Physical mechanism

- In a planar device, the peak oxide field in blocking is over the JFET region between the p-wells. The gate is at a negative potential relative to the drain-side SiC there.
- Holes generated in the drift region, or injected under the high field, are trapped in the oxide over the JFET region. The positive charge lowers V<sub>th</sub> (entry 29). A negative gate bias during blocking adds to the oxide field. The QL-05 annex states that this combination can change the failure mode.
- Under DRB, the dV<sub>DS</sub>/dt drives displacement current through C<sub>gd</sub> and C<sub>ds</sub>. This produces gate voltage transients and may cause local charge injection (entry 30). Infineon states that DRB drift depends mainly on frequency and turn-off gate bias (excerpt).
- A rise of I<sub>DSS</sub> indicates damage in the termination or the bulk. The framework does not track I<sub>DSS</sub> [A32].

### Models

- No source found so far gives a voltage exponent, an activation energy or a time exponent for drain-bias ΔV<sub>th</sub>.
- HTRB lifetime data describe oxide breakdown, not V<sub>th</sub> drift. They show steep voltage acceleration near avalanche (excerpt). Do not use them for the drift law.
- **Framework model [A32].** R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨(V<sub>DS</sub>/800 V)<sup>3</sup> while V<sub>GS</sub> < v<sub>t</sub>⟩. The same time offset t<sub>0</sub> applies as for PBTI [A48]. The constants are A = 3.06×10<sup>−17</sup>, E<sub>a</sub> = 0.1 eV, n = 10 and m = 3. Only the negative sign has support. A is computed so that the law gives −0.047 V after 1000 h at 800 V. At a fixed bus voltage, the exponent m has no effect and cannot be identified.
- If the test changes bus voltage or frequency, a count of high-dV/dt switching events is a better driver than the time at V<sub>DS</sub>. The DRB literature supports this driver.

### How to accelerate it

- Raise V<sub>DS</sub>. HTRB uses at least 0.8 V<sub>DS,max</sub> (960 V), at T<sub>vj,max</sub>.
- Use V<sub>GS,off</sub> at the recommended negative level during blocking. QL-05 tests at V<sub>GS</sub> = 0 and at the recommended off voltage.
- Raise dV<sub>DS</sub>/dt and the overshoot. QL-10 requires at least 50 V/ns and an overshoot of 0.8 to 0.95 V<sub>DS,max</sub>. The simulated dV/dt (10–90 %) is about 146 V/ns without the Schottky diodes and about 54 V/ns with them, so the model meets the dV/dt condition. The simulated overshoot is only about 970 V, because the model has no parasitic inductance [A06]. A sweep of the gate resistance from 0.05 to 2.2 Ω did not change dV/dt: at turn-off with zero-voltage switching, the load current charging C<sub>oss</sub> sets it.
- Raise the switching frequency, which raises the number of dV/dt events.

### How to isolate it in this experiment

- At a fixed 960 V, the off-state term and NBTI act in the same half period with the same sign. They cannot be separated.
- One test phase at a different bus voltage separates them, because NBTI does not depend on V<sub>DS</sub>. With the assumed law the step signal is only a few mV, so static HTRB and negative HTGB on spare devices separate them more directly (to-do 3.1c, 2.10).
- Measure I<sub>DSS</sub> at the bus voltage in each readout (to-do 2.3). A rise in I<sub>DSS</sub> with no NBTI-like V<sub>th</sub> change points to this mechanism.
- Stand-alone HTRB on a spare device gives a drain-only reference.

## 7. Hot-carrier degradation

### Why it matters

During hard switching, the device carries current and voltage at the same time. Carriers accelerated by the high field can gain enough energy to cross the oxide barrier or to create interface defects. In silicon MOSFETs, this degrades g<sub>m</sub> and shifts V<sub>th</sub>. The question is whether it matters in a vertical SiC power MOSFET under normal switching.

### Relevance to typical operation

The evidence suggests that it does not matter under rated conditions. Direct channel hot-carrier evidence in SiC comes from lateral test devices at V<sub>D</sub> = 20 V (excerpt). In vertical power MOSFETs, sources invoke hot holes only under avalanche, short circuit or above-rated switching (entries 41, 43). A study of repetitive switching reports that turn-off causes little damage (entry 42). TCAD shows that almost all of V<sub>D</sub> drops across the JFET region at low V<sub>G</sub> and high V<sub>D</sub>. Impact ionization in the channel is then small (excerpt). The H-bridge switches within ratings, so this mechanism is probably negligible.

### Physical mechanism

- In a lateral channel, the field near the drain end accelerates electrons. Impact ionization creates hot holes, which can be injected into the oxide. Hot electrons can break bonds at the interface.
- In a vertical device, the channel is short and is followed by the JFET and drift regions. In blocking and in the switching transient, the high field sits in the drift region and in the oxide over the JFET region. The channel field stays low.
- Under avalanche or short circuit, holes from impact ionization in the drift region reach the oxide over the JFET region. That process resembles the off-state mechanism in section 6 more than classic channel hot-carrier injection.

### Models

- No source found so far gives a hot-carrier rate law, an activation energy or a time exponent for SiC.
- In silicon, channel hot-carrier degradation usually has a weak or negative temperature dependence. A positive activation energy has no support.
- **Framework model [A33].** The term uses V<sub>DS</sub>·I<sub>D</sub> during the switching overlap. It lowers `KP0`. It is switched off (A = 0). The driver uses the drain pin current, which includes the C<sub>oss</sub> displacement current [A37]. If the term is used, it must use the die channel current of `B1` in `MSCSICFET1200SMB`.

### How to accelerate it

- Switch above the rated V<sub>DS</sub>, or with very slow transients that lengthen the overlap.
- Use repetitive avalanche or short-circuit pulses. These are destructive tests and are outside the scope of this project.

### How to isolate it in this experiment

- GSI and NBTI also change g<sub>m</sub> and the subthreshold slope. In the model, the charged traps from PBTI, NBTI and GSI already lower `KP0` (section 11). B1505A readouts alone cannot attribute a `KP0` change to hot carriers.
- Switch the term on only if the readouts show a g<sub>m</sub> loss that BTI and GSI cannot explain.

## 8. Bipolar degradation of the body diode

### Why it matters

When the body diode conducts, holes and electrons recombine in the drift layer. In 4H-SiC, this recombination can expand stacking faults from basal-plane dislocations. The faults reduce the effective conducting area of the drift layer. This raises the body-diode forward voltage V<sub>SD</sub> and R<sub>DS,on</sub> together. The effect is permanent. It was a major field-failure risk for early SiC devices.

### Relevance to typical operation

In a bridge, the body diode conducts during the dead time and when current freewheels. **On PCB048 Rev A, an antiparallel SiC Schottky diode sits across each MOSFET.** It carries most of the dead-time current, so the body diode barely conducts and the mechanism is not expected on the board. The rest of this section applies to the model without the diodes and to circuits without them. Modern devices use buffer layers and substrate screening to suppress this mechanism. Commercial 1.2 kV planar parts showed reliable body diodes in one study, while deep-P+ trench parts degraded (entry 35). The onset for commercial body diodes is at about five times the nominal current, or above about 1000 A/cm<sup>2</sup> (entry 33). Buffer layers raise the demonstrated limit to 3500 A/cm<sup>2</sup> (entry 34). In the H-bridge, the diode carries the load current for about 0.25 µs per period. With an assumed active area of 0.1 cm<sup>2</sup>, 15 A is about 150 A/cm<sup>2</sup>. That is well below the onset, so the mechanism is probably inactive. The active area is not in the datasheet. The Microchip request asks for it.

### Physical mechanism

- Basal-plane dislocations in the substrate and the epitaxial layer can split into partial dislocations bounding a Shockley stacking fault.
- Electron-hole recombination at the partial dislocation releases energy that lowers the barrier for glide. This is recombination-enhanced dislocation glide (REDG). The fault then expands across the drift layer (entries 48, 49).
- Expansion has a threshold in the excess hole density, not in current density. Iijima and Kimoto report about 4×10<sup>14</sup> cm<sup>−3</sup> at room temperature (entry 36). Design reviews use 10<sup>16</sup> cm<sup>−3</sup>, with 4×10<sup>14</sup> cm<sup>−3</sup> as the worst case (entry 50). The threshold rises with temperature.
- The stacking fault acts as a quantum well for electrons and as a barrier to vertical transport. Its area therefore stops conducting.
- Above the threshold, the glide velocity has an activation energy of 0.23 to 0.27 eV (entries 37, 38).
- The drift is not linear in time. An activation phase comes first, and the drift saturates when the faults reach the surface.
- A recombination-enhancing buffer layer between substrate and drift layer keeps the hole density at the substrate interface below the threshold. This prevents faults that start in the substrate.

### Models

- **Threshold model.** No expansion below the threshold hole density. Above it, the expanded area grows with a velocity that follows Arrhenius with E<sub>a</sub> of about 0.25 eV. The shift saturates at the full fault coverage.
- No source gives a J<sup>2</sup> law.
- **Framework model [A34].** The driver is |I<sub>D</sub>|<sup>2</sup> during body-diode conduction, but only above an onset current of 100 A. This corresponds to about 1000 A/cm<sup>2</sup> with the assumed 0.1 cm<sup>2</sup>. The constants are A = 4.6×10<sup>−9</sup>, E<sub>a</sub> = 0.25 eV and n = 1. The shift raises `RDRIFT`. At the present operating point, the rate is zero.
- The literature review proposes a better form. It uses a peak current density above J<sub>th</sub>(T<sub>j</sub>), a saturating shift and an active-area scaling that moves `GM` and the diode parameters together. This form is a proposal and is not from a paper.

### How to accelerate it

- Raise the current density during diode conduction. Body-diode stress tests use the rated forward current or more, often as DC or long pulses (entries 33, 40).
- Lengthen the dead time or the freewheeling time. A pulse of about 0.25 µs is comparable to the ambipolar lifetime, so the hole density may not reach its DC value. A longer conduction time raises the hole density.
- Temperature has two effects. It raises the glide velocity, and it also raises the onset threshold.

### How to isolate it in this experiment

- The signature is a rise of V<sub>SD</sub> at low current with a matching rise of R<sub>DS,on</sub>. BTI and GSI do not change V<sub>SD</sub> in this way.
- The IISB work describes a kink in V<sub>f</sub>(t) as the REDG signature, while bond-wire wear gives a smooth rise (excerpt).
- Measure the body-diode I<sub>SD</sub>–V<sub>SD</sub> curve at V<sub>GS</sub> = −5 V in each readout (to-do 2.3).
- The body-diode V<sub>SD</sub> was the planned TSEP (to-do 2.6). On the board, the Schottky diode in parallel prevents an in-circuit measurement of the body-diode V<sub>SD</sub>, so the TSEP must change or be measured off the board. A V<sub>SD</sub> shift from aging would also corrupt a T<sub>j</sub> estimate. Entry 69 describes V<sub>SD</sub> shifts after gate switching that affect the calibration.

## 9. Package and thermal fatigue

### Why it matters

For converters in the field, package wear-out often limits life more than the die does. Temperature swings stress the interfaces between materials with different thermal expansion. Bond wires lift off or crack at the heel, and the solder or sintered die attach develops cracks and voids. Bond-wire damage raises the on-state voltage. Die-attach damage raises R<sub>th</sub>, which raises T<sub>j</sub> and accelerates every other mechanism.

### Relevance to typical operation

Grid-storage converters see load cycles and on/off cycles every day. Mission-profile studies of SiC converters use package wear-out as the main lifetime limit and treat T<sub>j</sub> as the main stress (entries 73, 76). In entry 74, a die-attach void of 20 % to 40 % changed Z<sub>jc</sub>(t) by up to 35 % (checked). The H-bridge test runs continuously at one operating point [A39]. The only temperature cycles come from the readout pauses. Each device swings from 150 °C or more to room temperature at each readout. The board mounts all four MOSFETs on one fan heatsink, so they heat each other; the test will use a different, purposely inefficient cooling strategy [A15]. The number of such cycles is small, so package fatigue is probably minor in this year's test. It becomes important for the DAB and the mission profile.

### Physical mechanism

- Thermal expansion mismatch between SiC, the die-attach layer, the copper lead frame and the aluminium bond wires produces cyclic strain at each temperature swing.
- The strain accumulates as plastic deformation and crack growth. The rate depends on the swing ΔT<sub>j</sub>, the mean or maximum temperature and the heating time.
- SiC has a higher Young's modulus than silicon. This raises the stress in the die attach for the same ΔT<sub>j</sub>.
- Damage feeds back. A higher R<sub>th</sub> gives a larger ΔT<sub>j</sub> at the same power, which accelerates the damage.

### Models

- Power-cycling lifetime models of the Coffin-Manson and Arrhenius type relate the cycles to failure to ΔT<sub>j</sub>, T<sub>j,max</sub> and the heating time. The index does not yet hold a source for these models. Add one before the framework uses them.
- Rainflow counting reduces a mission profile to a set of cycles. Miner's rule then sums the damage. Entry 73 uses condition mapping to simulate a one-year mission profile quickly.
- AQG 324 power cycling uses end-of-life criteria of a 5 % rise in V<sub>DS</sub> or a 20 % rise in R<sub>th</sub> (secondary source).
- **Framework model.** None. The parameters `RSPKG` and `KILIM` exist in the subcircuit but no law drives them [A39].

### How to accelerate it

- Increase ΔT<sub>j</sub>. Turn the load on and off with a period of seconds to minutes (power cycling).
- Raise T<sub>j,max</sub>.
- Lengthen the heating time per cycle, which shifts the stress from bond wires toward the die attach.
- Use passive temperature cycling of the whole board to stress the larger interfaces.

### How to isolate it in this experiment

- Measure R<sub>th</sub> and Z<sub>th</sub> with the TSEP before and after aging (to-do 2.7). A change in Z<sub>th</sub> at long times points to the die attach or the thermal interface.
- Measure the on-state voltage at high current with a Kelvin sense. A smooth rise without a change in V<sub>th</sub> or V<sub>SD</sub> at low current points to the bond wires or the package resistance.
- Count each readout pause as a thermal cycle [A38].

## 10. Gate-oxide breakdown

### Why it matters

Time-dependent dielectric breakdown (TDDB) of the gate oxide is a catastrophic failure. SiC MOSFETs use a thin oxide at a higher field than silicon devices. Extrinsic defects, for example from substrate or process defects, cause early failures in a small fraction of parts. Vendors screen for these defects.

### Relevance to typical operation

At +18 V and −5 V, the oxide operates within the rated window. Intrinsic TDDB lifetimes at rated V<sub>GS</sub> are far beyond the test duration. With four devices, the test cannot measure an extrinsic failure rate. Breakdown is therefore not expected and is not modeled.

### Physical mechanism and models

- Defect generation in the oxide forms a percolation path under field and time. An extrinsic defect locally thins the effective oxide and shortens the time to breakdown.
- Wolfspeed reports a field acceleration of about 35 nm/V for TDDB (excerpt). This is a breakdown parameter. Do not use it as a BTI voltage acceleration.

### How to accelerate it and how to monitor it

- Raise V<sub>GS</sub> above the rating, or raise T<sub>j</sub>. Both are destructive test methods.
- Measure I<sub>GSS</sub> at both polarities in each readout (to-do 2.3). The datasheet limit is ±100 nA at +21 / −10 V. GSI does not affect gate leakage (JEP195), so a rise in I<sub>GSS</sub> points to oxide damage.

## 11. How the mechanisms interact in this experiment

### The net V<sub>th</sub> shift is the sum of opposite terms

The framework sums the V<sub>th</sub> terms in `applyDamage.m`. PBTI and GSI raise V<sub>th</sub>. NBTI and the off-state term lower it. In run 261201_1302 the net shift after 3508 h is +0.272 V on leg A and +0.195 V on leg B, while the positive terms alone are about +0.42 V and +0.33 V. A readout of the net V<sub>th</sub> alone therefore cannot show which mechanism moved.

### Charged traps lower the channel mobility

The framework converts the V<sub>th</sub> terms into a density of charged traps near the channel [A43 to A45]:

ΔN<sub>t</sub> = (w<sub>BT</sub>·(|ΔV<sub>PBTI</sub>| + |ΔV<sub>NBTI</sub>|) + ΔV<sub>GSI</sub>)·C<sub>ox</sub>/q.

- PBTI and NBTI charge existing border traps. GSI creates new interface states near E<sub>C</sub> (section 5). Charge of either sign scatters the channel electrons, so both magnitudes add.
- A border trap sits farther from the channel than an interface state and scatters less. The weight w<sub>BT</sub> = 0.25 expresses this.
- The off-state term is left out, because its charge sits in the oxide over the JFET region, not over the channel.
- C<sub>ox</sub> follows from an assumed 40 nm oxide (8.63×10<sup>−8</sup> F/cm<sup>2</sup>); 0.1 V corresponds to 5.4×10<sup>10</sup> cm<sup>−2</sup>.

Coulomb scattering then lowers the mobility: 1/μ = 1/μ<sub>0</sub> + α·N<sub>t</sub>, so KP0 = 1/(1 + f<sub>C</sub>·ΔN<sub>t</sub>/N<sub>t0</sub>). The initial density N<sub>t0</sub> = 3.6×10<sup>11</sup> cm<sup>−2</sup> is the integral of D<sub>it</sub> + D<sub>bt</sub> from E<sub>C</sub> − 0.68 eV to E<sub>C</sub>, measured by Brian on NO-annealed n-type 4H-SiC MOS capacitors, times 2 because the measurement underestimates the density. f<sub>C</sub> = 0.5 is the assumed fraction of the initial scattering rate that comes from these traps.

In run 261201_1302, ΔN<sub>t</sub> reaches 1.23×10<sup>11</sup> cm<sup>−2</sup> on leg A and 0.81×10<sup>11</sup> cm<sup>−2</sup> on leg B, and KP0 falls to 0.854 and 0.899. This is level 1 of the trap model. Level 2 (a gate-voltage-dependent occupancy that stretches the transfer curve) and level 3 (a subthreshold region with a swing set by D<sub>it</sub>) are planned (to-do 1.4a).

### Electro-thermal feedback can end the test thermally

With poor cooling, the loss sets T<sub>j</sub>, and T<sub>j</sub> sets the loss. The loop gain g = R<sub>th</sub>·dP/dT<sub>j</sub> amplifies every loss change by 1/(1 − g); g ≥ 1 is thermal runaway.

- In run 261201_1302 the gain rose from about 0.4 to about 0.75 as T<sub>j</sub> rose. The mobility loss raised the loss of leg A from 6.7 W to 9.5 W (+40 %), and T<sub>j</sub> rose from 150 °C to 202 °C. Leg B rose from 7.2 W to 8.8 W and from 150 °C to 179 °C.
- The chain is: charged traps lower the mobility, the loss rises, T<sub>j</sub> rises, BTI accelerates, more traps charge. The run ended at 3508 h because leg A reached the 200 °C guard. Neither electrical limit (|ΔV<sub>TO</sub>| ≥ 0.4 V, KP0 ≤ 0.8) was reached.
- At t = 0 leg A has the lower loss, because +20 V gives a lower R<sub>DS,on</sub> than +18 V. Its faster mobility loss overtakes this at about 800 h. The stronger gate drive is an advantage at first and a liability later.
- An earlier run at T<sub>j</sub> = 175 °C and about 20 K/W started with g ≈ 0.8 and reached runaway within one hour of model time. A cooling strategy for the test should keep g well below 1 (to-do 3.13).
- The 200 °C guard is not a failure criterion. The temperature limit will follow from the failure modes that start at high temperature, for example the package above 175 °C (to-do 3.18).

### Passive parts do not respond to the device aging

In run 261201_1302 the load, the bus and the switch nodes changed by less than their period-to-period noise. Only the mean DC input current rose, by 10.4 %. That is 8.8 W more input power, which matches the extra loss of the four devices (27.8 W to 36.5 W).

### A temperature contrast would mainly test the package

Since 2026-12-01 all four devices start at 150 °C [A12]. If a cool position is used again: a contrast of about 120 °C changes the BTI shift by only about 10 % with the literature values of E<sub>a</sub> and n, and GSI has no significant temperature dependence. Such a contrast would therefore mainly test the thermal path, the package and the vendor temperature model [A17], not the BTI activation energies.

### Time-driven and cycle-driven terms are proportional at one operating point

Consider one frequency, one bus voltage and one gate drive. The cycle count, the time at positive bias and the time at negative bias are then all proportional. Only the exponents of the readout history separate the terms, and readout-delay scatter can mask the exponents. The literature review lists three additions that make the constants identifiable:

1. a control device with V<sub>GS,off</sub> at or above −3 V, or a gate-only switching control device;
2. one change of frequency, V<sub>GS,off</sub> or bus voltage during the test;
3. a fixed JEP183A readout with a recorded delay.

### Degradation feeds back into the stress

A V<sub>th</sub> rise and a mobility loss raise R<sub>DS,on</sub> and the conduction loss. The higher loss raises T<sub>j</sub>, which changes the rates. Ceccarelli et al. imposed a V<sub>T</sub> shift of 10 % to 20 % (entry 74, checked). It raised the conduction loss by 3 % to 6 % and the switching energy by about 12 %. The framework closes this loop. It updates the subcircuit parameters, re-runs LTspice and re-solves T<sub>j</sub> at each step. In the present model the mobility loss, not the V<sub>th</sub> shift, causes most of the loss increase.

## 12. Calibration of the degradation laws

This section records the strategy for fitting the law constants to the B1505A readouts (decided 2026-12-01; to-do 3.19). The constants in `degradationLaws.m` are placeholders until this fit is done.

### The principle: LTspice is not inside the optimizer

The laws turn a stress history into parameter changes. The stress is the time at each gate level, the minimum V<sub>GS</sub> and the cycle count, V<sub>DS</sub> while off, and T<sub>j</sub>. The laws do not depend on the details of the circuit model. Between two readouts the stress changes little; in run 261201_1302 the load, the bus and the switch nodes stayed constant within their noise. The fit can therefore separate the circuit from the laws.

### Steps

1. **Fit the device model to each readout** (to-do 2.8). Fit the subcircuit parameters (`VTO`/`DVTO`, `KP0`, and later the subthreshold parameters) to the B1505A curves. This uses the static channel equations of the subcircuit and can be done in MATLAB without LTspice.
2. **Build one stress table for each readout interval.**
   - Gate levels, bus voltage, frequency and cycle count: from the test settings and the logged run time.
   - T<sub>j</sub>: measured on the board (TSEP or thermocouple), not simulated. This removes the electro-thermal loop from the fit.
   - Waveform quantities (duty, minimum V<sub>GS</sub> including undershoot, time at V<sub>DS</sub> while off): one LTspice run per interval, with the device parameters of the last readout. About 5 s per run, so less than 2 minutes for about 20 readouts.
3. **Fit the law constants with a fast forward model.** With the stress table fixed, the laws are closed-form expressions or a small integration over the intervals (`lawShift`, the GSI stretched exponential, the trap density and `KP0`). One evaluation for all four devices takes milliseconds. A nonlinear least-squares fit (`lsqnonlin`) needs thousands of evaluations, so seconds. A Bayesian fit (MCMC, about 10<sup>5</sup> evaluations) is also affordable and gives uncertainties for the constants.
4. **Predict forward with the fitted laws.** Put the fitted constants into the closed loop (`run_aging.m`). Only this step needs LTspice repeatedly, including the electro-thermal feedback (5 to 10 minutes per run).

### What the readouts provide

- the V<sub>th</sub> shift, with the JEP183A readout and a recorded delay;
- g<sub>m</sub> and R<sub>DS,on</sub> at a fixed V<sub>GS</sub>, which give `KP0`;
- the subthreshold slope and the midgap point, which separate border-trap charge (N<sub>ot</sub>) from interface states (N<sub>it</sub>) and constrain f<sub>C</sub> and w<sub>BT</sub>;
- hysteresis and recovery after the readout delay, which constrain t<sub>0</sub> and the recoverable part [A38, A48];
- I<sub>DSS</sub> and I<sub>GSS</sub>, which flag the off-state mechanism and oxide damage.

### The real limit is identifiability, not computation

At one operating point several terms have the same time dependence: the off-state term and NBTI cannot be separated, and BTI and GSI only partly (section 11). A fit with all constants free would find many equally good solutions. The remedies:

- literature ranges as priors (`docs/literature_review.md`, `docs/literature/checks.md`);
- the two legs at different gate levels, which the test already has;
- a control device with V<sub>GS,off</sub> at or above −3 V, which shows BTI without GSI (to-do 3.1a);
- stand-alone stress tests on spare devices: HTGB at both polarities, HTRB, and gate switching stress per JEP195 (to-do 2.10).

### If a fit needs the waveforms directly

If a law depends on the switching transient itself, precompute a table of LTspice runs over the few parameters that matter and interpolate it during the fit. Ceccarelli et al. use this as condition mapping (entry 73). It costs a few hundred runs once, not runs inside the optimizer.

## 13. Stress levers available on the H-bridge

The table lists the parameters that the H-bridge can change, and which mechanisms each one drives. "Strong" means the published data show a large effect. "Weak" means a small or unknown effect.

| Lever | PBTI | NBTI | GSI | Off-state, DRB | Bipolar | Package | Parameter in the model |
|---|---|---|---|---|---|---|---|
| V<sub>GS,on</sub> up | Strong | – | Medium (reversal at +25 V) | – | – | Through loss | `VGS_ON_A`, `VGS_ON_B` |
| V<sub>GS,off</sub> more negative (on the board: V<sub>GS,on</sub> − V<sub>GS,off</sub> ≤ 25 V) | – | Strong | Strongest | Medium | Weak | – | `VGS_OFF_A`, `VGS_OFF_B` |
| Frequency up | – | – | Strong (more cycles) | Medium (more dV/dt events) | Weak | Through loss | `t_sw` |
| Bus voltage up | – | – | Unknown (open question) | Strong | – | Through loss | `V_BUS` |
| T<sub>j</sub> up (poorer cooling; watch the loop gain) | Weak | Uncertain | None found | Unknown | Two effects | Strong | `opt.TjSet`, `Rth`, `Tref` |
| Gate resistance down | – | – | Medium (rise time; smaller undershoot) | Small: the load current sets dV/dt at turn-off | – | – | `RG_A`, `RG_B` |
| Dead time up | – | – | – | – | Medium without the Schottky diodes; none with them | – | `t_dead` |
| Load current up | – | – | – | – | Strong if above onset | Strong | `L_1`, `L_2`, timing |
| On/off cycling | – | – | – | – | – | Strong | Not in the model [A39] |

## 14. Open questions

- **Drain stress and GSI.** JEP195 states that V<sub>DS</sub> plays no role in GSI, based on the literature then available. Entries 16 and 17 report a drain-stress contribution in converter operation. Both are still to retrieve. The H-bridge cannot answer this without a gate-only control device.
- **GSI onset and magnitude for this device.** All V<sub>crit</sub> data come from trench devices. The planar MSC080SMB120B4 needs its own measurement (to-do 3.1a and 2.10).
- **Recovery.** The model assumes no recovery [A38]. The readout protocol must record the delay, so that the recoverable part can be modeled.
- **Shape change near threshold.** GSI and border traps change the subthreshold slope. A rigid `DVTO` shift may not fit the readout curves [A07].
- **Active area.** The bipolar degradation threshold needs the active die area, which Microchip has not yet provided.
- **Temperature dependence of the aging shifts.** The model applies the room-temperature shifts at every T<sub>j</sub> [A40].
- **Dynamic R<sub>DS,on</sub>.** Entry 90 describes frequency-dependent dynamic on-resistance. It is retrieved but not yet read for this document.
- **Package fatigue law.** Add a source for a power-cycling lifetime model before the DAB mission-profile work.
- **Trap-model constants.** t<sub>0</sub>, f<sub>C</sub>, w<sub>BT</sub> and N<sub>t0</sub> drive the mobility loss and, through the electro-thermal loop, the end of the run. The first readouts must fit them (section 12).
- **Gate drive and gate network of the board.** The measured supply levels, the separate on and off resistors and the Miller clamp change the undershoot and therefore GSI (to-do 3.10).
- **Load of the reliability test.** The model uses a stand-in load (to-do 3.9).
- **Cooling strategy and temperature limit.** The loop gain decides whether the test ends electrically or thermally (to-do 3.13, 3.18).
- **Schottky diodes.** They change the losses (by about −40 %) and dV/dt (to about 54 V/ns), and they are not yet in the model because of a convergence problem (to-do 3.17). They may themselves age, for example by a leakage rise under HTRB.
