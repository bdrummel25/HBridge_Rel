# Literature index

This index lists the sources for the degradation models, grouped by priority. The research notes in `research_notes/SiC MOSFET degradation law constants/` and the review in `docs/literature_review.md` cite them. The cloud session could read only abstracts and search excerpts, so some citation details below are incomplete or unconfirmed. Correct them from the PDF when you retrieve it.

## How to use this index

1. Download the PDF and name it `FirstAuthor_Year_ShortTitle.pdf`, for example `Feil_2024_GSI_PartI.pdf`.
2. Keep the PDFs outside Git, because of copyright. Put them in one shared folder, and write the folder path here: `(folder path)`.
3. Upload the PDFs to the Claude session. Claude reads them, checks the numbers in `docs/literature_review.md`, and changes the status.
4. Status values: **to retrieve**, **retrieved**, **checked** (numbers compared with the review), **not available**.

The "Notes" column marks details that the session could not confirm.

## Priority 1: sources that set the model constants

| # | Mechanism | Source | Identifier | What to check | Notes | Status |
|---|---|---|---|---|---|---|
| 1 | Gate switching | M. W. Feil, K. Waschneck, T. Grasser et al., "Gate Switching Instability in Silicon Carbide MOSFETs—Part I: Experimental," IEEE Trans. Electron Devices, 2024 | DOI 10.1109/TED.2024.3397636 | Cycle exponent, V<sub>GS,off</sub> and undershoot dependence, E<sub>a</sub>, devices tested | | to retrieve |
| 2 | Gate switching | T. Grasser, M. W. Feil et al., "Gate Switching Instability in Silicon Carbide MOSFETs—Part II: Modeling," IEEE Trans. Electron Devices, 2024 | Same issue as #1 | Model equations and fitted parameters | DOI not confirmed | to retrieve |
| 3 | Gate switching | Infineon, "Guidelines for CoolSiC MOSFET gate drive voltage window," application note, v1.40 | infineon.com | Drift against cycle count and V<sub>GS,off</sub>; semi-empirical model | | to retrieve |
| 4 | Device data | Microchip, MSC080SMB120B4N datasheet, 2025 | microchip.com | V<sub>GS(th)</sub>, absolute V<sub>GS</sub> (extract shows +21/−10 V), recommended V<sub>GS</sub>, R<sub>th,jc</sub>, V<sub>SD</sub>, I<sub>DSS</sub>, I<sub>GSS</sub>, R<sub>DS,on</sub>(T) | Affects A05, A11, A35 | to retrieve |
| 5 | Device data | Microchip qualification or reliability report for the MSC080SMB120B4 (HTGB, HTRB, body diode, gate switching) | Request drafted in `docs/correspondence/2026-11-30_microchip_reliability_data_request.md` | Measured drift after qualification stress | May not be public | to retrieve |
| 6 | Readout | JEDEC JEP183A, "Guidelines for measuring the threshold voltage (V<sub>T</sub>) of SiC MOSFETs," January 2023 | jedec.org (free after registration) | Preconditioning pulses, sweep, readout delay | Title wording not confirmed | to retrieve |
| 7 | Readout | JEDEC JEP184, "Guideline for evaluating bias temperature instability of silicon carbide metal-oxide-semiconductor devices for power electronic conversion," 2021 | jedec.org | Separation of drift, transient shift and hysteresis | Title wording not confirmed | to retrieve |
| 8 | Gate switching | JEDEC JEP195, gate switching stress test for SiC MOSFETs, February 2023 | jedec.org | Waveform, undershoot definition, readout | Title not confirmed | to retrieve |
| 9 | Standards | ECPE AQG 324, Release 04.1/2025 | ecpe.org | HTGB, HTRB, DGS (QL-06a) and DRB (QL-05a) conditions and limits | | to retrieve |
| 10 | Standards | AEC-Q101 Rev E | aecouncil.com | HTGB, HTRB, H3TRB conditions; ±20 % and 5× leakage criteria | | to retrieve |

## Priority 2: sources that check or bound the constants

| # | Mechanism | Source | Identifier | What to check | Notes | Status |
|---|---|---|---|---|---|---|
| 11 | Gate switching | P. Salmen et al., "Gate-switching-stress test: Electrical parameter stability of SiC MOSFETs in switching operation," Microelectron. Reliab. 135, 114575, 2022 | DOI 10.1016/j.microrel.2022.114575 | Drift against cycle count, frequency independence | | to retrieve |
| 12 | Gate switching | University of Milan study of commercial SiC MOSFETs under ±5/18 V gate switching (file "oj25.pdf") | Unknown | Percent table at 1.8e11 and 7e11 cycles; device identities | Authors and venue not identified | to retrieve |
| 13 | Gate switching | "Hypothesis to Explain Threshold Drift due to Dynamic Bipolar Gate Stress," Mater. Sci. Forum 1090, 159 | scientific.net | Cycle exponent 0.25 to 0.5; critical V<sub>off</sub> | Authors and year not confirmed | to retrieve |
| 14 | Gate switching | "Dynamic Gate Stress: Impact of duty cycle and gate resistance on automotive grade planar-gate 1200 V SiC MOSFET," Microelectron. Reliab., 2026 | ScienceDirect S0026271426001083 | Duty-cycle and R<sub>G</sub> effects on a planar device | | to retrieve |
| 15 | Gate switching + drain | Hard-switching V<sub>th</sub> drift study that separates V<sub>DS</sub>, I<sub>D</sub>, V<sub>GS</sub>, dv/dt and T<sub>j</sub>, Microelectron. Reliab., 2026 | ScienceDirect S0026271426003203 | Model form and factors for drain stress | Title and authors not identified | to retrieve |
| 16 | Gate switching + drain | Gómez et al., "Deep Investigation on SiC MOSFET Degradation under Gate Switching Stress and Application Switching Stress," IEEE APEC 2024 | IEEE Xplore | Converter stress against gate-only stress | | to retrieve |
| 17 | Gate switching + drain | "Dynamic Threshold Voltage Drift of Silicon Carbide MOSFET With Drain Stress," IEEE Trans. Electron Devices, 2025 | IEEE Xplore | Drain-stress contribution | Authors not identified | to retrieve |
| 18 | Static BTI | Puschkarsky, Grasser, Aichinger, Gustin, Reisinger, Waschneck et al., "Review on SiC MOSFETs High-Voltage Device Reliability Focusing on Threshold Voltage Instability," IEEE Trans. Electron Devices 66, 4604, 2019 | IEEE Xplore | Time exponents, recovery, CET maps | | to retrieve |
| 19 | Static BTI | Aichinger et al., Microelectron. Reliab. 80, 68, 2018 | ScienceDirect | NBTI E<sub>a</sub> of about 1.1 eV; measure-stress-measure method | Title not confirmed; 1.1 eV attribution unconfirmed | to retrieve |
| 20 | Static BTI | Volosov et al., PBTI on a 650 V ST planar MOSFET, Micromachines 15, 872, 2024 | DOI 10.3390/mi15070872 | E<sub>a</sub> of about 80 meV for the deeper-oxide component; JEP184 method | Title not confirmed | to retrieve |
| 21 | Static BTI | "Threshold-voltage bias-instability in SiC MOSFETs: effects of stress temperature and level on oxide charge buildup and recovery," Semicond. Sci. Technol. 37, 075015, 2022 | DOI 10.1088/1361-6641/ac606c | Time exponent 0.03 to 0.09; recovery E<sub>a</sub> of about 0.01 eV | Authors not confirmed | to retrieve |
| 22 | Static BTI | Lichtenwalner et al., IRPS 2018 (Wolfspeed Gen3 BTI) | IEEE Xplore | Fit 0.148·t<sup>0.119</sup>: units and conditions | Title not confirmed | to retrieve |
| 23 | Static BTI | D. Gajewski (Wolfspeed), "SiC Power Device Reliability," PowerAmerica WBG short course, 16 November 2021 | poweramericainstitute.org slides | About 0.3 V after 1000 h at +20 V; fit units | Slides, not peer reviewed | to retrieve |
| 24 | Static BTI | A. J. Lelis, D. B. Habersat, R. Green et al., "Threshold-voltage bias-temperature instability …," Jpn. J. Appl. Phys. 55, 04EA03, 2016 | DOI 10.7567/JJAP.55.04EA03 | Vintage comparison; NBTI at −15 V, 175 °C | Full title not confirmed | to retrieve |
| 25 | Static BTI | Lelis et al., "Time Dependence of Bias-Stress-Induced SiC MOSFET Threshold-Voltage Instability Measurements," IEEE Trans. Electron Devices 55(8), 2008 | IEEE Xplore | log(t) behaviour, tunnelling to near-interface traps | Older device generation | to retrieve |
| 26 | Static BTI | "BTI saturation and universal relaxation in SiC power MOSFETs" | ResearchGate 340670784 | Saturating log-time behaviour | Authors and venue not confirmed | to retrieve |
| 27 | Static BTI | "Power-Law Time Exponent n and Time-to-Failure in 4H-SiC MOSFETs: Beyond Fixed Reaction–Diffusion Theory," Micromachines 16(12), 1351, 2025 | DOI 10.3390/mi16121351 | Dependence of n on bias and on the V<sub>th</sub> definition | | to retrieve |
| 28 | Static BTI | "Hole-Induced Threshold Voltage Instability Under High Positive and Negative Gate Stress in SiC MOSFETs" (Wolfspeed, Lichtenwalner) | ResearchGate | Sign reversal of PBTI at high V<sub>GS</sub> | Venue and year not confirmed | to retrieve |
| 29 | Off-state | 650 V planar MOSFET under pulsed HTRB and negative HTGB, Materials 17, 1908, 2024 | DOI 10.3390/ma17081908 | ΔV<sub>th</sub> < 4 % under HTRB; TCAD oxide field in the JFET region | Title not confirmed | to retrieve |
| 30 | Off-state | DRB on three 1.2 kV devices, Microelectron. Reliab., 2026 | ScienceDirect S0026271426001952 | ΔV<sub>th</sub> of about −47 mV; dV/dt mechanism | Title not confirmed | to retrieve |
| 31 | Off-state | "Reliability assessment of SiC power MOSFETs in dynamic reverse bias test," Microelectron. Reliab., 2025 | ScienceDirect S0026271425001830 | Drifts ≤ 1 % after 1000 h | | to retrieve |
| 32 | Off-state | 1.2 kV V<sub>th</sub> instability paper from Ohio State University | OSU | Drain-bias ΔV<sub>th</sub> against time | Title not identified | to retrieve |
| 33 | Bipolar | Palanisamy, Basler, Lutz et al., "Investigation of the bipolar degradation of SiC MOSFET body diodes …," IEEE IRPS 2021 | DOI 10.1109/IRPS46558.2021.9405183 | Onset above about 1000 A/cm<sup>2</sup>; activation phase; magnitudes | Full title not confirmed | to retrieve |
| 34 | Bipolar | Kochoska, Domeij, Pham, Maslougkas, Sunkari, Justice, Das, "Pulsed Forward Bias Body Diode Stress of 1200 V SiC MOSFETs with Individual Mapping of Basal Plane Dislocations," Mater. Sci. Forum 1091, 43–47, 2023 | DOI 10.4028/p-52e297 | ΔR<sub>DS,on</sub> and ΔV<sub>f</sub> at 1200 to 1700 A/cm<sup>2</sup> | | to retrieve |
| 35 | Bipolar | Qian et al., "An Investigation of Body Diode Reliability in Commercial …," Micromachines, 2024 | PMC10892601 | Planar against trench; 100 h stress | Full title and volume not confirmed | to retrieve |
| 36 | Bipolar | Iijima and Kimoto, Appl. Phys. Lett. 116, 092105, 2020 | AIP | Threshold excess carrier density of about 4×10<sup>14</sup> cm<sup>-3</sup> | Title not confirmed | to retrieve |
| 37 | Bipolar | Iwahashi, Miyazato et al., "Extension of Stacking Faults in 4H-SiC pn Diodes under a High Current Pulse Stress," Mater. Sci. Forum 897, 218, 2017 | scientific.net | Glide E<sub>a</sub> of 0.23 and 0.27 eV | | to retrieve |
| 38 | Bipolar | "Modeling and Evaluation of Stacking Fault Expansion Velocity in Body Diodes of 3.3 kV SiC MOSFET," J. Electron. Mater., 2019 | DOI 10.1007/s11664-018-06901-0 | Velocity against J and T; E<sub>a</sub> of about 0.24 eV | | to retrieve |
| 39 | Bipolar | 1200 V and 1700 V body-diode stress across five suppliers, Mater. Sci. Forum 1004, 1027, 2020 | scientific.net | Which suppliers degraded | Title not confirmed | to retrieve |
| 40 | Bipolar | Wolfspeed, "Industrial and Body Diode Qualification of Gen III Medium Voltage SiC MOSFETs: Challenges and Solutions" | forum.wolfspeed.com PDF | 1000 h at rated forward current | | to retrieve |
| 41 | Hot carriers | "Degradation of SiC MOSFETs Under High-Bias Switching Events," IEEE, about 2021 | IEEE Xplore 9371732; OSTI 2424423 | Gate-oxide and bulk mechanisms under over-rated V<sub>DS</sub> switching | Likely a Sandia-linked paper | to retrieve |
| 42 | Hot carriers | "Investigation on the Degradation Mechanism for SiC Power MOSFETs Under Repetitive Switching Stress," IEEE J. Emerg. Sel. Topics Power Electron., 2019 | DOI 10.1109/JESTPE.2019.2948836 | Turn-off causes little damage | | to retrieve |
| 43 | Hot carriers | Wang et al., "Review and analysis of SiC MOSFETs' ruggedness and reliability," IET Power Electron., 2020 | DOI 10.1049/iet-pel.2019.0587 | Hot-hole injection over the JFET region | | to retrieve |

## Priority 3: mechanistic foundation

These sources support physics-based models rather than fitted constants. Entries 44 to 49 come from Claude's own knowledge, not from the research notes. Check each citation before you rely on it, and add your own sources on SiC/SiO<sub>2</sub> near-interface traps.

| # | Topic | Source | Identifier | Notes | Status |
|---|---|---|---|---|---|
| 44 | Gate switching mechanism | Grasser, Feil et al., Part II (entry 2): recombination-enhanced defect reactions | See #2 | From the notes | to retrieve |
| 45 | Charge trapping | T. Grasser, "Stochastic charge trapping in oxides: From random telegraph noise to bias temperature instabilities," Microelectron. Reliab. 52, 39–70, 2012 | ScienceDirect | Non-radiative multiphonon trapping; Si-based but general | to retrieve |
| 46 | Charge trapping | T. Grasser et al., "The Paradigm Shift in Understanding the Bias Temperature Instability: From Reaction–Diffusion to Switching Oxide Traps," IEEE Trans. Electron Devices 58(11), 3652, 2011 | IEEE Xplore | Si-based | to retrieve |
| 47 | Compact BTI model | G. Rzepa et al., "Comphy — A compact-physics framework for unified modeling of BTI," Microelectron. Reliab. 85, 49–65, 2018 | ScienceDirect | Framework that could host SiC trap bands | to retrieve |
| 48 | SiC defects | T. Kimoto and J. A. Cooper, *Fundamentals of Silicon Carbide Technology*, Wiley, 2014 | Book | Chapters on defects, oxidation and bipolar degradation | to retrieve |
| 49 | Bipolar | M. Skowronski and S. Ha, "Degradation of hexagonal silicon-carbide-based bipolar devices," J. Appl. Phys. 99, 011101, 2006 | AIP | Foundational REDG review, E<sub>a</sub> of 0.27 eV; also in the notes | to retrieve |
| 50 | Bipolar | Kimoto et al., review on defect engineering in SiC for high-voltage power devices, Appl. Phys. Express, 2020 | DOI 10.35848/1882-0786/abc787 | Threshold hole density 10<sup>16</sup> cm<sup>-3</sup>; from the notes | to retrieve |
