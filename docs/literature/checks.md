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
