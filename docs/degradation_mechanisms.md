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
12. [Stress levers available on the H-bridge](#12-stress-levers-available-on-the-h-bridge)
13. [Open questions](#13-open-questions)

## 1. Operating point used for the estimates

The estimates in this document use the simulated operating point in the table below. All values are assumed until the board exists.

**Change on 2026-12-01.** The stress test now runs harder. Leg A (U5, U6) uses +20/−8 V, and leg B (U7, U8) stays at +18/−5 V as the reference. The bus is 960 V, and all four devices run at T<sub>j</sub> = 175 °C. The gate resistance will be set for a switch-node dV/dt of at least 50 V/ns. The numbers in this document do not yet include these changes.

| Quantity | Value | Register ID |
|---|---|---|
| Device | Microchip MSC080SMB120B4 (1.2 kV planar SiC MOSFET, 80 mΩ at +18 V) | – |
| Gate drive | +18 V on, −5 V off | A05 |
| Bus voltage | 800 V (0.67 of the rated V<sub>DS</sub>) | A02 |
| Switching frequency | 100 kHz | A03 |
| Load current | about 15 A peak | A04 |
| Loss per device | about 5 W (hot) and 3.7 W (cool) | – |
| Junction temperature | about 150 °C for all four devices since 2026-12-01. Before that, U5 was at about 150 °C and U6 to U8 at about 31 °C. | A10 to A14 |
| Gate cycles | 3.6×10<sup>11</sup> in 1000 h; 10<sup>11</sup> in about 280 h | – |

## 2. Summary of the mechanisms

| Mechanism | Main observable | Driver | Temperature sensitivity | Expected effect at this operating point | Model term |
|---|---|---|---|---|---|
| PBTI | V<sub>th</sub> up | Positive V<sub>GS</sub>, time | Weak (E<sub>a</sub> about 0.1 eV) | About +0.2 V in 1000 h (model estimate) | `pbti` [A30] |
| NBTI | V<sub>th</sub> down | Negative V<sub>GS</sub>, time | Uncertain (0.2 to 1.1 eV) | A few tens of mV, mostly recoverable | `nbti` [A31] |
| GSI | V<sub>th</sub> up, R<sub>DS,on</sub> up | Bipolar gate cycles below about −3 V | None significant in one study | Tens of mV in 1000 h for a planar device at −5 V | `gsi` [A41] |
| Off-state drain bias, DRB | V<sub>th</sub> down, I<sub>DSS</sub> up | V<sub>DS</sub> while off, dV<sub>DS</sub>/dt | Unknown | About −0.05 V in 1000 h | `off` [A32] |
| Hot carriers | g<sub>m</sub> down, V<sub>th</sub> shift | V<sub>DS</sub> and I<sub>D</sub> together | Weak or negative (in Si) | Probably negligible | `hci`, switched off [A33] |
| Bipolar degradation | V<sub>SD</sub> up, R<sub>DS,on</sub> up | Hole density during diode conduction | Onset threshold changes with T; glide E<sub>a</sub> 0.23 to 0.27 eV | Probably zero (current density far below onset) | `redg`, with a threshold [A34] |
| Package and thermal fatigue | R<sub>th</sub> up, V<sub>DS</sub> up | Temperature swings ΔT<sub>j</sub> | Strong (through ΔT<sub>j</sub> and T<sub>j,max</sub>) | Small, because the test runs continuously | None yet [A39] |
| Gate-oxide breakdown | I<sub>GSS</sub> up, then short | Oxide field, time | Strong | Not expected within the test | None |

The model estimates in this table come from the present constants in `degradationLaws.m`. They assume 50 % of the period at +18 V, 50 % at −5 V and 800 V while off. At 150 °C, PBTI gives +0.22 V, NBTI −0.04 V, the off-state term −0.05 V and GSI +0.03 V in 1000 h. At 31 °C, the values are +0.20 V, −0.03 V, −0.05 V and +0.03 V. The net shift is about +0.16 V for both the hot and the cool devices.

## 3. Positive bias temperature instability (PBTI)

### Why it matters

PBTI raises V<sub>th</sub> while the gate is on. A higher V<sub>th</sub> lowers the gate overdrive at a fixed V<sub>GS,on</sub>. This raises R<sub>DS,on</sub> and the conduction loss, and it changes the switching transients. The AEC-Q101 failure criterion is a drift of more than 20 % of the initial reading. For a V<sub>th</sub> near 3 V, that is about 0.6 V. PBTI is also the mechanism that the HTGB qualification test measures, so vendor data exist for it.

### Relevance to typical operation

Every MOSFET in a converter spends part of each period at positive gate bias. In a DAB or an H-bridge, this is close to half of the operating time. Vendor HTGB data on commercial 1.2 kV parts show +0.1 to +0.3 V after 1000 h (entries 22, 23). The test conditions are +20 to +22 V and 150 to 175 °C. In the H-bridge, all four devices see +18 V for about half of the time. The model predicts about +0.2 V in 1000 h for both hot and cool devices.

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
- **Framework model [A30].** The damage state D grows at the rate R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨exp(γ·V<sub>GS</sub>) for V<sub>GS</sub> > 0⟩. The shift is D<sup>1/n</sup>, so β = 1/n. The constants are A = 9.9×10<sup>−15</sup>, E<sub>a</sub> = 0.1 eV, n = 10 and γ = 0.1 /V. A is anchored to 0.25 V after 1000 h at +20 V and 175 °C.

A property of this law form controls the sensitivity of the prediction. With a shift of (R·t)<sup>1/n</sup> and n = 10, a rate ten times higher raises the shift by only 26 %. Therefore, A, E<sub>a</sub> and γ have little effect on the predicted drift. The exponent n and the end-point anchor have a large effect.

### How to accelerate it

- Raise V<sub>GS,on</sub>. HTGB uses the maximum rated V<sub>GS</sub>, which is +21 V for this device (AEC-Q101 B2, AQG 324 HTGB).
- Raise T<sub>j</sub>. HTGB uses T<sub>j,max</sub>, which is 175 °C. With E<sub>a</sub> near 0.1 eV, temperature has a small effect.
- Extend the time at positive bias. A duty cycle above 50 % increases the on-time.
- Note that the voltage acceleration depends on the readout delay (entry 18). The mechanism also changes between moderate and high bias (+25 V against +35 V). One γ value cannot cover both HTGB levels and the operating V<sub>GS</sub>.

### How to isolate it in this experiment

- At one operating point, PBTI, NBTI and the off-state term all scale with time. Only the exponent of the readout history and the recovery behaviour separate them.
- The hot and cool devices cannot identify E<sub>a</sub>. A difference of about 120 °C gives a shift ratio of only about 1.1 with E<sub>a</sub> = 0.1 eV and n = 10.
- Use the JEP183A readout with a fixed conditioning pulse and a recorded delay (to-do 2.1). JEP184 describes how to separate drift, transient shift and hysteresis.
- Stand-alone HTGB on spare devices gives a PBTI-only reference (to-do 2.10).

## 4. Negative bias temperature instability (NBTI)

### Why it matters

NBTI lowers V<sub>th</sub> while the gate is at negative bias. A lower V<sub>th</sub> reduces the margin against parasitic turn-on from Miller coupling during fast dV<sub>DS</sub>/dt transients. In a bridge leg, that can cause shoot-through. It also offsets part of the PBTI and GSI shifts, so it affects the net drift that a readout shows.

### Relevance to typical operation

Most SiC gate drivers use a negative off-level between −2 and −5 V. The H-bridge uses −5 V, which is the datasheet recommendation. Published negative-bias shifts are small. A trench study stayed below 50 mV after 500 h at −10 V and 150 °C. A review reports less than 0.2 V after 2500 h at −10 V and 175 °C. Both values come from excerpts and are not checked. In modern devices, most of the NBTI shift recovers (entry 18). The model predicts −0.04 V for the hot device and −0.03 V for the cool devices in 1000 h.

### Physical mechanism

- In accumulation, holes are captured by oxide and border traps with levels near the SiC valence band edge. The positive charge lowers V<sub>th</sub>.
- The same NMP description applies as for PBTI. The hole-trap population differs from the electron-trap population, so the time constants and the recovery differ.
- Hole capture also causes the V<sub>th</sub> hysteresis between up and down sweeps (entries 61, 64). This hysteresis is a measurement artefact for aging if the readout protocol does not control it.

### Models

- The same power-law, logarithmic and Comphy forms as for PBTI apply.
- **Framework model [A31].** R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨exp(γ·|V<sub>GS</sub>|) for V<sub>GS</sub> < 0⟩. The constants are A = 3.6×10<sup>−23</sup>, E<sub>a</sub> = 0.5 eV, n = 10 and γ = 0.1 /V. A is anchored to −0.05 V after 1000 h at −10 V and 150 °C.
- The model assumes no recovery [A38]. This assumption overestimates NBTI at a readout made after a long delay.

### How to accelerate it

- Make V<sub>GS,off</sub> more negative. HTGB at negative bias uses the minimum rated V<sub>GS</sub>, which is −10 V for this device.
- Raise T<sub>j</sub>. The published activation energy ranges from about 0.23 eV to about 1.1 eV (the 1.1 eV attribution is not confirmed). NBTI may therefore be more temperature sensitive than PBTI.
- Shorten the readout delay. A short delay captures more of the recoverable part.

### How to isolate it in this experiment

- A negative gate bias also drives GSI when the gate switches. A static negative-bias stress on a spare device separates NBTI from GSI.
- NBTI and the off-state drain-bias term act in the same half period and have the same sign. At a fixed 800 V bus, the data cannot separate them. Treat them as one fitted negative term, or change the bus voltage in one test phase.
- A recovery series after a readout (several delays) measures the recoverable fraction directly.

## 5. Gate switching instability (GSI)

### Why it matters

GSI is a V<sub>th</sub> drift that occurs only when the gate switches between inversion and accumulation. It is driven by the number of switching cycles, not by the time at bias. At 100 kHz, a converter accumulates 10<sup>11</sup> cycles in about 280 h. AQG 324 added a dedicated dynamic gate stress test (QL-09) for this reason. JEDEC JEP195 also describes it. Static HTGB data do not include GSI, so a lifetime estimate from HTGB alone can underestimate the drift in switching operation.

### Relevance to typical operation

Any hard-switched or soft-switched converter with a negative gate off-level sees GSI. The H-bridge switches every device at 100 kHz between +18 V and −5 V. GSI is therefore active in all four devices. For a planar device at +18/−5 V, Bonkoungou et al. show a GSI drift of a few tens of mV at 10<sup>10</sup> to 10<sup>11</sup> cycles (entry 15, checked, read from a log-scale figure). The drift reaches several hundred mV only at −8 to −10 V. The model predicts about +0.03 V in 1000 h. GSI does not depend on temperature in the trench devices of Feil et al. The hot and cool devices should therefore drift by the same amount.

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

- Make V<sub>GS,off</sub> more negative. This is the strongest lever. AQG 324 QL-09 uses V<sub>GS,min</sub> − 0.5 V to V<sub>GS,min</sub>, so about −10 V for this device.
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

Every device in a bridge blocks the bus voltage for about half of each period. The H-bridge blocks 800 V, which is 0.67 of the rated V<sub>DS</sub>. This is above the QL-10 minimum of 0.5 V<sub>DS,max</sub>, but below the QL-05 HTRB level of 0.8 V<sub>DS,max</sub> (960 V). Published shifts are small. A 650 V planar part shifted by less than 4 % under pulsed HTRB (entry 29). Three 1.2 kV devices shifted by about −47 mV under DRB (entry 30). Another DRB study found drifts at or below 1 % after 1000 h (entry 31). These are excerpts and are not checked. The model predicts about −0.05 V in 1000 h for every device.

### Physical mechanism

- In a planar device, the peak oxide field in blocking is over the JFET region between the p-wells. The gate is at a negative potential relative to the drain-side SiC there.
- Holes generated in the drift region, or injected under the high field, are trapped in the oxide over the JFET region. The positive charge lowers V<sub>th</sub> (entry 29). A negative gate bias during blocking adds to the oxide field. The QL-05 annex states that this combination can change the failure mode.
- Under DRB, the dV<sub>DS</sub>/dt drives displacement current through C<sub>gd</sub> and C<sub>ds</sub>. This produces gate voltage transients and may cause local charge injection (entry 30). Infineon states that DRB drift depends mainly on frequency and turn-off gate bias (excerpt).
- A rise of I<sub>DSS</sub> indicates damage in the termination or the bulk. The framework does not track I<sub>DSS</sub> [A32].

### Models

- No source found so far gives a voltage exponent, an activation energy or a time exponent for drain-bias ΔV<sub>th</sub>.
- HTRB lifetime data describe oxide breakdown, not V<sub>th</sub> drift. They show steep voltage acceleration near avalanche (excerpt). Do not use them for the drift law.
- **Framework model [A32].** R = A·exp(−E<sub>a</sub>/k<sub>B</sub>·(1/T<sub>j</sub> − 1/T<sub>0</sub>))·⟨(V<sub>DS</sub>/800 V)<sup>3</sup> while V<sub>GS</sub> < v<sub>t</sub>⟩. The constants are A = 2.9×10<sup>−20</sup>, E<sub>a</sub> = 0.1 eV, n = 10 and m = 3. Only the negative sign has support. A is anchored to −0.047 V after 1000 h. At a fixed 800 V, the exponent m has no effect and cannot be identified.
- If the test changes bus voltage or frequency, a count of high-dV/dt switching events is a better driver than the time at V<sub>DS</sub>. The DRB literature supports this driver.

### How to accelerate it

- Raise V<sub>DS</sub>. HTRB uses at least 0.8 V<sub>DS,max</sub> (960 V), at T<sub>vj,max</sub>.
- Use V<sub>GS,off</sub> at the recommended negative level during blocking. QL-05 tests at V<sub>GS</sub> = 0 and at the recommended off voltage.
- Raise dV<sub>DS</sub>/dt and the overshoot. QL-10 requires at least 50 V/ns and an overshoot of 0.8 to 0.95 V<sub>DS,max</sub>. The H-bridge does not meet either at present. The simulated overshoot is about 804 V, and dV/dt was about 32 V/ns at the old operating point. A smaller gate resistance raises dV/dt.
- Raise the switching frequency, which raises the number of dV/dt events.

### How to isolate it in this experiment

- At a fixed 800 V, the off-state term and NBTI act in the same half period with the same sign. They cannot be separated.
- One test phase at a different bus voltage separates them, because NBTI does not depend on V<sub>DS</sub>.
- Measure I<sub>DSS</sub> at 800 V in each readout (to-do 2.3). A rise in I<sub>DSS</sub> with no NBTI-like V<sub>th</sub> change points to this mechanism.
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

- GSI and NBTI also change g<sub>m</sub> and the subthreshold slope. B1505A readouts alone cannot attribute a `KP0` change to hot carriers.
- Switch the term on only if the readouts show a g<sub>m</sub> loss that BTI and GSI cannot explain.

## 8. Bipolar degradation of the body diode

### Why it matters

When the body diode conducts, holes and electrons recombine in the drift layer. In 4H-SiC, this recombination can expand stacking faults from basal-plane dislocations. The faults reduce the effective conducting area of the drift layer. This raises the body-diode forward voltage V<sub>SD</sub> and R<sub>DS,on</sub> together. The effect is permanent. It was a major field-failure risk for early SiC devices.

### Relevance to typical operation

In a bridge, the body diode conducts during the dead time and when current freewheels. Modern devices use buffer layers and substrate screening to suppress this mechanism. Commercial 1.2 kV planar parts showed reliable body diodes in one study, while deep-P+ trench parts degraded (entry 35). The onset for commercial body diodes is at about five times the nominal current, or above about 1000 A/cm<sup>2</sup> (entry 33). Buffer layers raise the demonstrated limit to 3500 A/cm<sup>2</sup> (entry 34). In the H-bridge, the diode carries the load current for about 0.25 µs per period. With an assumed active area of 0.1 cm<sup>2</sup>, 15 A is about 150 A/cm<sup>2</sup>. That is well below the onset, so the mechanism is probably inactive. The active area is not in the datasheet. The Microchip request asks for it.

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
- The body-diode V<sub>SD</sub> is also the planned TSEP (to-do 2.6). A V<sub>SD</sub> shift from aging would corrupt the T<sub>j</sub> estimate. Entry 69 describes V<sub>SD</sub> shifts after gate switching that affect the calibration.

## 9. Package and thermal fatigue

### Why it matters

For converters in the field, package wear-out often limits life more than the die does. Temperature swings stress the interfaces between materials with different thermal expansion. Bond wires lift off or crack at the heel, and the solder or sintered die attach develops cracks and voids. Bond-wire damage raises the on-state voltage. Die-attach damage raises R<sub>th</sub>, which raises T<sub>j</sub> and accelerates every other mechanism.

### Relevance to typical operation

Grid-storage converters see load cycles and on/off cycles every day. Mission-profile studies of SiC converters use package wear-out as the main lifetime limit and treat T<sub>j</sub> as the main stress (entries 73, 76). In entry 74, a die-attach void of 20 % to 40 % changed Z<sub>jc</sub>(t) by up to 35 % (checked). The H-bridge test runs continuously at one operating point [A39]. The only temperature cycles come from the readout pauses. The hot device swings from about 150 °C to room temperature at each readout. The number of such cycles is small, so package fatigue is probably minor in this year's test. It becomes important for the DAB and the mission profile.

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

The framework sums the V<sub>th</sub> terms in `applyDamage.m`. PBTI and GSI raise V<sub>th</sub>. NBTI and the off-state term lower it. With the present constants, the net shift is about +0.16 V in 1000 h for both the hot and the cool devices. The hot device has more PBTI, but more NBTI cancels it. A readout of the net V<sub>th</sub> alone therefore cannot show which mechanism moved.

### Temperature contrast mainly tests the package and the vendor temperature model

Since 2026-12-01, all four devices run near 150 °C [A12]. This paragraph applies if a cool position is used again.

The hot device runs near 150 °C and the cool devices near 31 °C. With the literature values of E<sub>a</sub> and n, this contrast changes the BTI shift by about 10 %. GSI has no significant temperature dependence. The contrast will therefore mainly test the thermal path, the package and the temperature dependence of the vendor model [A17]. It will not identify the BTI activation energies.

### Time-driven and cycle-driven terms are proportional at one operating point

Consider one frequency, one bus voltage and one gate drive. The cycle count, the time at positive bias and the time at negative bias are then all proportional. Only the exponents of the readout history separate the terms, and readout-delay scatter can mask the exponents. The literature review lists three additions that make the constants identifiable:

1. a control device with V<sub>GS,off</sub> at or above −3 V, or a gate-only switching control device;
2. one change of frequency, V<sub>GS,off</sub> or bus voltage during the test;
3. a fixed JEP183A readout with a recorded delay.

### Degradation feeds back into the stress

A V<sub>th</sub> rise raises R<sub>DS,on</sub> and the conduction loss. The higher loss raises T<sub>j</sub>, which changes the rates. Ceccarelli et al. imposed a V<sub>T</sub> shift of 10 % to 20 % (entry 74, checked). It raised the conduction loss by 3 % to 6 % and the switching energy by about 12 %. The framework closes this loop. It updates the subcircuit parameters, re-runs LTspice and re-solves T<sub>j</sub> at each step.

## 12. Stress levers available on the H-bridge

The table lists the parameters that the H-bridge can change, and which mechanisms each one drives. "Strong" means the published data show a large effect. "Weak" means a small or unknown effect.

| Lever | PBTI | NBTI | GSI | Off-state, DRB | Bipolar | Package | Parameter in the model |
|---|---|---|---|---|---|---|---|
| V<sub>GS,on</sub> up | Strong | – | Medium (reversal at +25 V) | – | – | Through loss | `VGS_ON_A`, `VGS_ON_B` |
| V<sub>GS,off</sub> more negative | – | Strong | Strongest | Medium | Weak | – | `VGS_OFF_A`, `VGS_OFF_B` |
| Frequency up | – | – | Strong (more cycles) | Medium (more dV/dt events) | Weak | Through loss | `t_sw` |
| Bus voltage up | – | – | Unknown (open question) | Strong | – | Through loss | `V_BUS` |
| T<sub>j</sub> up (cooling or hot plate) | Weak | Uncertain | None found | Unknown | Two effects | Strong | `TJ_Ux`, `Rth`, `Tref` |
| Gate resistance down | – | – | Medium (rise time) | Strong (dV/dt) | – | – | `RG_A`, `RG_B` |
| Dead time up | – | – | – | – | Medium | – | `t_dead` |
| Load current up | – | – | – | – | Strong if above onset | Strong | `L_1`, `L_2`, timing |
| On/off cycling | – | – | – | – | – | Strong | Not in the model [A39] |

## 13. Open questions

- **Drain stress and GSI.** JEP195 states that V<sub>DS</sub> plays no role in GSI, based on the literature then available. Entries 16 and 17 report a drain-stress contribution in converter operation. Both are still to retrieve. The H-bridge cannot answer this without a gate-only control device.
- **GSI onset and magnitude for this device.** All V<sub>crit</sub> data come from trench devices. The planar MSC080SMB120B4 needs its own measurement (to-do 3.1a and 2.10).
- **Recovery.** The model assumes no recovery [A38]. The readout protocol must record the delay, so that the recoverable part can be modeled.
- **Shape change near threshold.** GSI and border traps change the subthreshold slope. A rigid `DVTO` shift may not fit the readout curves [A07].
- **Active area.** The bipolar degradation threshold needs the active die area, which Microchip has not yet provided.
- **Temperature dependence of the aging shifts.** The model applies the room-temperature shifts at every T<sub>j</sub> [A40].
- **Dynamic R<sub>DS,on</sub>.** Entry 90 describes frequency-dependent dynamic on-resistance. It is retrieved but not yet read for this document.
- **Package fatigue law.** Add a source for a power-cycling lifetime model before the DAB mission-profile work.
