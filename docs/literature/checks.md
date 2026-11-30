# Full-text checks

This file records what each retrieved source confirms, corrects or adds, compared with `docs/literature_review.md`. The review rests on abstracts and search excerpts. Where this file disagrees with the review, this file takes precedence.

## 2026-11-30: first five sources

### Entry 15: Bonkoungou et al., Microelectron. Reliab. 186, 116316 (2026)

**Correction to the review.** The research notes and the review describe ScienceDirect S0026271426003203 as a hard-switching study that separates V<sub>DS</sub>, I<sub>D</sub>, V<sub>GS</sub>, dv/dt and T<sub>j</sub>. The full text shows a different paper. It models V<sub>th</sub> drift under gate switching stress only, with V<sub>DS</sub> = 0. Its Table 1 states that frequency is not an explicit variable for the GSS part, that temperature is neglected, and that the gate slew rate is not included. The question of a drain-stress contribution therefore stays open. Entries 16 and 17 are the remaining sources for it.

**Model form.** The total drift is ΔV<sub>th</sub> = ΔV<sub>th,BTI</sub> + ΔV<sub>th,GSS</sub>.
- The BTI part is a power law with exponent β<sub>BTI</sub>. The fit gives β<sub>BTI</sub> ≈ 0.1. This agrees with the review's recommendation of n ≈ 10 for static BTI.
- The GSS part is a stretched exponential in the cycle count N: ΔV<sub>th,max,GSS</sub>·(1 − exp(−(N/N<sub>char</sub>)<sup>β<sub>GSS</sub></sup>)). It saturates. The review proposed a power law in N without saturation, so this form is better supported.
- ΔV<sub>th,max,GSS</sub> and N<sub>char</sub> depend on V<sub>GS,on</sub> and V<sub>GS,off</sub>. The paper stores them in a look-up table rather than as a function. |V<sub>GS,off</sub>| has the strongest effect.
- For changing stress conditions, the paper maps the present drift to an equivalent cycle count on the curve of the new condition (its Eqs. 8 to 10). This is the same idea as the damage-state method in `agingStep.m`. The paper states that Miner's rule does not apply, because the drift saturates and depends on the stress history.

**Magnitude.** Read approximately from the log-scale Fig. 5: a planar device at +18/−5 V shows a GSS drift of a few tens of mV at 10<sup>10</sup> to 10<sup>11</sup> cycles. The drift reaches several hundred mV only at V<sub>GS,off</sub> = −8 to −10 V. One trench device (Fig. 5d) drifts much more at −5 V. The H-bridge reaches 3.6×10<sup>11</sup> cycles in 1000 h. For a planar device at −5 V, this suggests tens of mV, not the 0.15 to 0.26 V that the review estimated from one excerpt. No data exist at V<sub>GS,on</sub> = +10 V.

**Recovery.** The paper excludes BTI recovery and treats the GSS part as permanent. It cites entry 86 (Habersat and Lelis 2022): GSS damage anneals at 300 °C under negative DC overstress, which a packaged device cannot reach.

**Consequences for the model.**
1. Add a gate-switching term of this form: stretched exponential in N, with parameters that depend on V<sub>GS,on</sub> and V<sub>GS,off</sub>, and no temperature dependence.
2. Use the minimum V<sub>GS</sub> per period, including undershoot, as V<sub>GS,off</sub>.
3. Lower the expected GSS drift for this planar device at −5 V to tens of mV in 1000 h.

### Entry 75: Ceccarelli PhD thesis (Aalborg, 2019), with entries 73 and 74

**What it adds.** Section 5.2 summarizes entry 74. That work inserts **prescribed** aging levels into a PSpice electro-thermal model and simulates a 30-minute traction mission profile. The two levels are +10 % V<sub>T</sub> with 20 % solder voids, and +20 % V<sub>T</sub> with 40 % solder voids.
- A 10 % to 20 % V<sub>T</sub> shift raised the conduction loss by 3 % to 6 % and the switching energy by about 12 % on average.
- A die-attach void of 20 % to 40 % changed Z<sub>jc</sub>(t) by up to 35 %.
- The aged device ran hotter, with larger temperature swings.

**Comparison with this project.** The aging in entry 74 is imposed, not derived from the stress that the simulation calculates. This project's loop derives the drift from the simulated stress and feeds it back. The numbers above are still a useful check on the size of the electro-thermal feedback.

Entry 73 uses loss look-up tables (condition mapping) to simulate a one-year mission profile in minutes. The same method could cut the LTspice runs in `agingRun.m` when the mission profile has many operating points.

### Entry 76: Chakraborty et al., IEEE JESTPE 10(5), 2022

Retrieved. It estimates the lifetime of a SiC DC/DC converter from package wear-out under a real mission profile. It treats junction temperature as the main stress. It does not model V<sub>th</sub> drift. It is a reference for item A39 (mission profile and package fatigue), not for the device laws.

### Entry 54: Feil et al., arXiv 2404.13463v1

Retrieved. It is a mechanistic source: light emission during gate switching from recombination at interfacial point defects. It gives no constants for the model. It belongs with entries 1, 2 and 51 to 53 for a physics-based gate-switching model.

## 2026-11-30: entries 1 and 2 (Feil et al. and Grasser et al., IEEE TED 71(7), 2024)

### Devices and method (Part I)

- The devices are Infineon packaged test structures of single-sided **trench** SiC MOSFETs with the channel on the a-plane. The gate capacitance is 0.31 nF, chosen so that the gate switches cleanly.
- During gate switching stress, drain and source are grounded. The papers therefore contain no drain-stress data.
- V<sub>th</sub> is read at I<sub>DS</sub> = 1 mA and V<sub>DS</sub> = 0.5 V with a feedback loop. A reference of 50 gate pulses before each readout removes the hysteresis, so the reported drift is the more permanent part.

### Findings that confirm the review

1. **Cycle count.** The total drift is ΔV<sub>th,BTI</sub>(t<sub>stress</sub>) + ΔV<sub>th,GSI</sub>(n), with n = t<sub>stress</sub>·f<sub>sw</sub>. The GSI part depends only on n. No significant duty-cycle dependence has been reported.
2. **Exponent close to 1** before saturation. The drift then saturates, and at V<sub>H</sub> = 25 V it reverses.
3. **Undershoots count.** An undershoot of about 200 ns to −10 V in each period, during a low level of −3 V, gave the same drift as a low level of −10 V. Its position within the low phase did not matter. The stress vector must therefore record the minimum V<sub>GS</sub> of each period, not the nominal low level.
4. **Recombination mechanism.** The bias, transition-time and temperature dependences match charge pumping. Part II models GSI as recombination-enhanced defect reactions.

### Findings that correct or add to the review

1. **Activation energy.** The review quotes an activation energy of about 1.5 to 2.4 eV for GSI. Part I gives about **2 eV for the annealing** of GSI at V<sub>GS</sub> = 0, which corresponds to a recovery time constant of about 10<sup>22</sup> s at room temperature and 2×10<sup>5</sup> s at 600 K. This is not an activation energy of the growth. For the growth, Part I observed **no significant temperature dependence** from 30 to 175 °C in these devices. It also states that the temperature dependence differs between devices in other studies: some drift more at high temperature, others less.
2. **Onset of GSI.** GSI appears only when the low level is below about **−3 V**, so that the interface goes into accumulation. The high level must reach inversion. The H-bridge uses −5 V, so GSI is active. A low level at or above −3 V would suppress it in these trench devices. The onset for the planar MSC080SMB120B4 is not known.
3. **Transition times.** A longer **rise** time reduced the drift. The fall time had no effect in these devices. Other studies report dependence on both.
4. **Nature of the damage.** GSI does not create fixed charge. It creates acceptor-like interface defects with levels close to E<sub>C</sub>. These charge in the weak-to-strong inversion range and stretch the C–V curve, instead of shifting it rigidly. In the subcircuit, a rigid `DVTO` shift is therefore only an approximation. The change of the transfer-curve shape near threshold would need a further parameter (see A07 and the note on the subthreshold slope in the kickoff review).

### The Part II model

- Defects A are pumped by recombination and release a species X. X first activates site B (B<sub>0</sub> → B) and then deactivates it (B → B<sub>2</sub>). This competition gives saturation and reversal. A simple A → B conversion cannot reproduce the observed earlier saturation at stronger stress.
- Rate equations (Part II, Eqs. 19 to 22): dA/dn = −cA, dB<sub>0</sub>/dn = −k<sub>1</sub>B<sub>0</sub>X, dB/dn = k<sub>1</sub>B<sub>0</sub>X − k<sub>2</sub>BX, dX/dn = cA − k<sub>1</sub>B<sub>0</sub>X − k<sub>2</sub>BX.
- Closed-form result (Eqs. 24 to 27): B(n, c) = B<sub>t</sub>/(r − 1)·[f(R, n, c) − f(rR, n, c)], with f(ρ, n, c) = exp(−ρ(1 − exp(−cn))), R = A<sub>t</sub>/B<sub>t</sub> and r = k<sub>2</sub>/k<sub>1</sub>. For small n, B ≈ A<sub>t</sub>·c·n, which gives the exponent of 1.
- log(c) is normally distributed with width σ<sub>c</sub>. Eq. 31 gives an approximation of the integral over this distribution.
- One parameter set fits all data with V<sub>H</sub> ≤ 20 V when only A<sub>t</sub> changes with V<sub>H</sub>/V<sub>L</sub>. The text lists "A<sub>t</sub> = 9.4×10<sup>11</sup> cm<sup>-2</sup>, c<sub>0</sub> = 4.2×10<sup>-13</sup> s<sup>-1</sup>, σ<sub>c</sub> = 2.45" and then says that A<sub>t</sub> depends on bias (Fig. 13). The first value is probably B<sub>t</sub>. The extracted text is ambiguous, so check the printed page before using it. The fit used A<sub>t</sub> = 2·B<sub>t</sub> and r ≈ 10 as a conservative choice.
- The V<sub>H</sub> = 25 V data could not be fitted with the same parameters. The authors attribute this to a change of the interface electrostatics above 20 V.

### Consequences for the model and the experiment

1. Use the Part II form, or the simpler stretched exponential of entry 15, for the gate-switching term. Both saturate. A plain power law in n does not.
2. Drive the term with the cycle count and the **minimum V<sub>GS</sub> per period**. Do not add an Arrhenius factor to it.
3. Add the onset of about −3 V as a threshold, and measure it for this planar device.
4. **Experiment design.** V<sub>GS,off</sub> is a control lever. One device driven with V<sub>GS,off</sub> ≥ −3 V would show BTI without GSI, while the others show both. This would separate the two mechanisms. Add it to to-do item 3.1.
5. The constants in Part II come from trench test structures. They do not transfer to the planar MSC080SMB120B4 without a fit.

## 2026-11-30: files from the zip

### Entry 4: MSC080SMB120B4N datasheet (DS00005733C, 2025)

| Quantity | Datasheet value | Effect on this project |
|---|---|---|
| V<sub>GS</sub> absolute maximum | +21 / −10 V (transient +23 / −12 V) | Limits for the readout conditioning pulse and for gate stress tests |
| Recommended V<sub>GS</sub> | +15 to +18 V on, −5 V off | **A05 is in conflict.** The model drives +10 V. |
| R<sub>DS(on)</sub> | 80 mΩ typical, 107 mΩ maximum at +18 V, 6 A; 98 mΩ at +15 V; 132 mΩ at +18 V and 175 °C | A35 uses 80 mΩ, which applies only at +18 V |
| V<sub>GS(th)</sub> | 1.9 / 3.0 / 5.0 V at V<sub>GS</sub> = V<sub>DS</sub>, 0.75 mA; minimum 1.5 V at V<sub>DS</sub> = 960 V | Wide spread between parts. Supports per-device R00 fits (A07). |
| I<sub>DSS</sub> | 0.02 µA typical, 3.75 µA maximum at 1200 V; 0.30 µA at 175 °C | Baseline for A32 |
| I<sub>GSS</sub> | ±100 nA maximum at +21 / −10 V | Baseline for gate-oxide checks |
| R<sub>θJC</sub> | 0.72 K/W typical, 0.93 K/W maximum | **A11 corrected** |
| T<sub>J</sub> | −55 to 175 °C | A35 confirmed |
| C<sub>iss</sub>, C<sub>oss</sub>, C<sub>rss</sub> | 884, 41 and 3.0 pF at 1000 V | Check of the die model capacitances |
| Q<sub>G</sub> | 34 nC at +18/−5 V | Gate-drive design |
| Internal gate resistance | 2.7 Ω at 1 MHz | Matches `Rg` = 2.7 Ω in the subcircuit |
| V<sub>SD</sub> | 3.5 V at 6 A, V<sub>GS</sub> = 0; 3.9 V typical, 5.0 V maximum at 6 A, V<sub>GS</sub> = −5 V | Check of the body-diode model (`kd22`) |
| Q<sub>rr</sub>, t<sub>rr</sub> | 70 nC, 22 ns at 20 A | |
| Qualification | MSC080SMB120B4N is "Industrial"; MSC080SMB120B4NVAO is AEC-Q101 | Ask Microchip for the AEC-Q101 data of the VAO part (entry 5) |

The active die area is not in the datasheet. Entry 5 still asks for it.

### Entry 10: AEC-Q101 Rev E (March 1, 2021)

- **Failure criterion (§2.4b):** a part fails if it does not remain within ±20 % of the initial reading of each test after the stress. For leakage below 100 nA, tester accuracy may prevent a comparison with the initial reading.
- **HTRB (B1):** 1000 h at the maximum specified DC reverse voltage, with the junction temperature adjusted to avoid thermal runaway. Remove the bias only after cooling to 30 ± 5 °C if the technology shows relaxation. 77 parts per lot, zero failures.
- **HTGB (B2):** 1000 h at T<sub>J(max)</sub> with the gate at 100 % of the maximum gate-voltage rating, part biased off. Three lots positive and three lots negative for a new technology. The duration can be reduced to 500 h by raising T<sub>J</sub> by 25 °C. 77 parts per lot, zero failures.
- **Correction:** the literature review quotes a criterion of 5× the initial leakage. That criterion is not in the AEC-Q101 Rev E base document. It is in AQG 324 QL-05 (HTRB); see below.

### Entry 6: JEDEC JEP183A (January 2023)

- **Conditioning pulse:** a positive gate pulse before each V<sub>T</sub> measurement, and also before an output characteristic or R<sub>ON</sub> measurement. "A common practice … is simply to use the maximum rating of V<sub>GS</sub> for 100 ms." For this device that is +21 V. Check that the pulse width gives a stable V<sub>T</sub>, because the required width changes with temperature.
- **Recommended intervals:** conditioning time 1 to 100 ms; float time between conditioning and measurement < 10 ms (sweep method); measurement time < 10 ms per step. Keep all intervals the same across the whole study.
- **Sweep step:** small, for example 0.1 V.
- Three methods: a gate sweep at fixed V<sub>DS</sub>, and two methods with gate and drain shorted (V<sub>T(GDS)</sub>).

This sets to-do item 2.1 (readout protocol).

### Entry 8: JEDEC JEP195 (February 2023)

- Defines a critical negative gate voltage V<sub>GScrit</sub>. Below it, GSI can exceed BTI. V<sub>GScrit</sub> depends on the device and technology.
- Defines the minimum gate voltage including undershoot as the relevant low level.
- States that, according to the literature then available, the applied V<sub>DS</sub> plays no role in GSI, and that this must be verified for each technology. This is relevant to the open drain-stress question (entries 16 and 17 report the opposite for converter operation).
- GSI is typically positive, independent of the duty cycle and of frequency up to 2 MHz, and does not affect drain or gate leakage.
- Recommends a brief initial stress or conditioning of about 100 ms before the first V<sub>T</sub>, for better extrapolation.

### Entry 3: Infineon AN2018-09, revision 1.5

The literature review cited revision 1.40. The retrieved file is revision 1.5. It gives the allowed turn-off voltage including undershoot as a function of the turn-on voltage, and the relative R<sub>DS(on)</sub> drift against the cycle count from a predictive model. It does not give V<sub>th</sub> drift in mV. These numbers apply to Infineon devices only.

### Other files

Entries 51, 56, 57, 58, 65, 66, 68, 70, 71, 72 and 74 are retrieved, and their citations are corrected in the index. Two new files are entries 90 and 91. The co-author of entry 74 is Bahman (the paper), not Kotecha (the thesis list).

The JEDEC files carry a download licence for Brian. Do not put them in the repository or share them.

### Still missing from Priority 1

- Entry 5: Microchip qualification data. The request is drafted.

## 2026-11-30: entry 9, ECPE AQG 324 Release 04.1/2025 (SiC annex)

### Corrections to the literature review and to the notes

- The dynamic gate stress test is **QL-09** and the dynamic reverse bias test is **QL-10**. The notes called them QL-06a and QL-05a.
- The DRB frequency range is 25 to 1000 kHz. The notes gave "about 25 kHz".
- The 5× leakage criterion belongs to QL-05 (HTRB): an increase of the drain-source leakage by a factor of 5 counts as a failure.

### QL-09 Dynamic gate stress (DGS), Table 9.13

| Parameter | Value |
|---|---|
| Duration | ≥ 10<sup>11</sup> cycles (minimum equivalent of an automotive inverter; 10<sup>12</sup> for other applications, extrapolation allowed by agreement) |
| T<sub>vj</sub> | 25 °C |
| V<sub>DS</sub> | 0 V |
| \|dV<sub>GS</sub>/dt\| | ≥ 0.3 V/ns |
| Frequency | 25 to 1000 kHz |
| Duty cycle | 40 to 60 % |
| V<sub>GS,on</sub> | V<sub>GS,max</sub> to V<sub>GS,max</sub> + 0.5 V |
| V<sub>GS,off</sub> | V<sub>GS,min</sub> − 0.5 V to V<sub>GS,min</sub> |
| Readouts | V<sub>GS,th</sub> and R<sub>DS,on</sub> at intermediate points |
| Failure | A drift of V<sub>GS,th</sub> or R<sub>DS,on</sub> greater than 20 %. The guideline notes that all SiC MOSFETs show GSI, so the final pass criterion is agreed with the customer. |

The dataset asks for the temperature dependence of the drift and its dependence on V<sub>DS</sub>. Both remain open questions in the literature.

### QL-10 Dynamic reverse bias (DRB), Table 9.15

| Parameter | Value |
|---|---|
| Duration | ≥ 10<sup>11</sup> cycles; no need to exceed 1500 h |
| T<sub>vj</sub> | ≥ 25 °C |
| V<sub>DS,DC</sub> | > 0.5 V<sub>DS,max</sub> |
| Overshoot | 0.8 to 0.95 V<sub>DS,max</sub> |
| dV<sub>DS</sub>/dt | ≥ 50 V/ns at turn-off, ≤ −50 V/ns at turn-on |
| Frequency | 25 to 1000 kHz |
| Duty cycle | 40 to 60 % |
| Gate | Recommended on and off voltages |

### QL-05 HTRB (SiC annex), Table 9.9

≥ 1000 h at T<sub>vj,max</sub>, V<sub>DS</sub> ≥ 0.8 V<sub>DS,max</sub>, with the gate at 0 V and also at the recommended off voltage. The annex explains that the negative gate voltage together with the blocking voltage raises the field in the SiC gate oxide and can change the failure mode. V<sub>GS,th</sub> and V<sub>BR,DS</sub> are recorded before and after. A fivefold increase of the drain-source leakage is a failure.

### Comparison with the H-bridge

The H-bridge operates as a combined DRB and DGS stress at the recommended gate levels. It has 100 kHz, 800 V (0.67 V<sub>DS,max</sub>, above the 0.5 V<sub>DS,max</sub> DC minimum) and a duty cycle near 50 %. It reaches 10<sup>11</sup> cycles in about 280 h. Two points do not meet QL-10: the overshoot (about 804 V in the simulation, against 960 to 1140 V required), and the dV/dt (about 32 V/ns at the old operating point, against ≥ 50 V/ns). The dV/dt at the new 15 A operating point is not yet simulated.
