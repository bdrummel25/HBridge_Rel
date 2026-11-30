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
