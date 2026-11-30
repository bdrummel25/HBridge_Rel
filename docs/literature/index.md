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
| 1 | Gate switching | M. W. Feil, K. Waschneck, H. Reisinger, J. Berens, T. Aichinger, S. Prigann, G. Pobegen, P. Salmen, G. Rescher, D. Waldhoer, A. Vasilev, W. Gustin, M. Waltl, T. Grasser, "Gate Switching Instability in Silicon Carbide MOSFETs—Part I: Experimental," IEEE Trans. Electron Devices 71(7), 4210–4217, 2024 | DOI 10.1109/TED.2024.3397636 (open access) | Cycle exponent, V<sub>GS,off</sub> and undershoot dependence, E<sub>a</sub>, devices tested | See `checks.md` | **checked** |
| 2 | Gate switching | T. Grasser, M. W. Feil, K. Waschneck, H. Reisinger, J. Berens, D. Waldhoer, A. Vasilev, M. Waltl, T. Aichinger, M. Bockstedte, W. Gustin, G. Pobegen, "Gate Switching Instability in Silicon Carbide MOSFETs—Part II: Modeling," IEEE Trans. Electron Devices 71(7), 4218–4226, 2024 | DOI 10.1109/TED.2024.3397629 (open access) | Model equations and fitted parameters | See `checks.md` | **checked** |
| 3 | Gate switching | Infineon, "Guidelines for CoolSiC MOSFET gate drive voltage window," application note AN2018-09, revision 1.5 | infineon.com | Allowed V<sub>GS,off</sub> including undershoot; R<sub>DS(on)</sub> drift against cycle count | Gives R<sub>DS(on)</sub> drift, not V<sub>th</sub> in mV | **retrieved** |
| 4 | Device data | Microchip, MSC080SMB120B4N datasheet, DS00005733C, 2025 | microchip.com | All values used in the register | See `checks.md` | **checked** |
| 5 | Device data | Microchip qualification or reliability report for the MSC080SMB120B4 (HTGB, HTRB, body diode, gate switching) | Request drafted in `docs/correspondence/2026-11-30_microchip_reliability_data_request.md` | Measured drift after qualification stress | May not be public | to retrieve |
| 6 | Readout | JEDEC JEP183A, "Guidelines for measuring the threshold voltage (V<sub>T</sub>) of SiC MOSFETs," January 2023 | jedec.org (free after registration) | Preconditioning pulses, sweep, readout delay | Title confirmed: "Guidelines for Measuring the Threshold Voltage (VT) of SiC MOSFETs"; licensed copy, do not share | **checked** |
| 7 | Readout | JEDEC JEP184, "Guideline for evaluating bias temperature instability of silicon carbide metal-oxide-semiconductor devices for power electronic conversion," 2021 | jedec.org | Separation of drift, transient shift and hysteresis | Licensed copy, do not share | **retrieved** |
| 8 | Gate switching | JEDEC JEP195, gate switching stress test for SiC MOSFETs, February 2023 | jedec.org | Waveform, undershoot definition, readout | Title: "Guideline for Evaluating Gate Switching Instability of Silicon Carbide Metal-Oxide-Semiconductor Devices for Power Electronic Conversion"; licensed copy, do not share | **checked** |
| 9 | Standards | ECPE AQG 324, Annex SiC, Release 04.1/2025 | ecpe.org | HTGB, HTRB (QL-05), DGS (QL-09) and DRB (QL-10) conditions and limits | See `checks.md`. The notes used wrong test numbers. | **checked** |
| 10 | Standards | AEC-Q101 Rev E | aecouncil.com | HTGB, HTRB, H3TRB conditions; ±20 % and 5× leakage criteria | AEC-Q101 Rev E, March 1, 2021 | **checked** |

## Priority 2: sources that check or bound the constants

| # | Mechanism | Source | Identifier | What to check | Notes | Status |
|---|---|---|---|---|---|---|
| 11 | Gate switching | P. Salmen et al., "Gate-switching-stress test: Electrical parameter stability of SiC MOSFETs in switching operation," Microelectron. Reliab. 135, 114575, 2022 | DOI 10.1016/j.microrel.2022.114575 | Drift against cycle count, frequency independence | | to retrieve |
| 12 | Gate switching | University of Milan study of commercial SiC MOSFETs under ±5/18 V gate switching (file "oj25.pdf") | Unknown | Percent table at 1.8e11 and 7e11 cycles; device identities | Authors and venue not identified | to retrieve |
| 13 | Gate switching | D. Scholten, J. Baringhaus, D. Krebs, S. Noll, "Hypothesis to explain threshold drift due to dynamic bipolar gate stress," Mater. Sci. Forum 1090, 159–164, 2023 | DOI 10.4028/p-bt3i95 | Cycle exponent 0.25 to 0.5; critical V<sub>off</sub> | Citation confirmed from ref. 19 of entry 15 | to retrieve |
| 14 | Gate switching | "Dynamic Gate Stress: Impact of duty cycle and gate resistance on automotive grade planar-gate 1200 V SiC MOSFET," Microelectron. Reliab., 2026 | ScienceDirect S0026271426001083 | Duty-cycle and R<sub>G</sub> effects on a planar device | | to retrieve |
| 15 | Gate switching | B. D. R. Bonkoungou, R. Schnitzler, R. Gwoziecki, G. Perez, C. Leurquin, A. Ibrahim, Z. Khatir, "Modeling SiC MOSFETs threshold voltage drift: Constant and varying gate voltage stress conditions," Microelectron. Reliab. 186, 116316, 2026 | DOI 10.1016/j.microrel.2026.116316 (open access) | BTI power law plus saturating stretched exponential in cycle count; recursive equivalent-cycle method | **The search misidentified this paper.** It models gate switching stress only. It has no V<sub>DS</sub>, I<sub>D</sub> or dv/dt term and neglects temperature. See `checks.md`. | **checked** |
| 16 | Gate switching + drain | Gómez et al., "Deep Investigation on SiC MOSFET Degradation under Gate Switching Stress and Application Switching Stress," IEEE APEC 2024 | IEEE Xplore | Converter stress against gate-only stress | | to retrieve |
| 17 | Gate switching + drain | "Dynamic Threshold Voltage Drift of Silicon Carbide MOSFET With Drain Stress," IEEE Trans. Electron Devices, 2025 | IEEE Xplore | Drain-stress contribution | Authors not identified | to retrieve |
| 18 | Static BTI | Puschkarsky, Grasser, Aichinger, Gustin, Reisinger, Waschneck et al., "Review on SiC MOSFETs High-Voltage Device Reliability Focusing on Threshold Voltage Instability," IEEE Trans. Electron Devices 66, 4604, 2019 | IEEE Xplore | Time exponents, recovery, CET maps | | to retrieve |
| 19 | Static BTI | Aichinger et al., Microelectron. Reliab. 80, 68, 2018 | ScienceDirect | NBTI E<sub>a</sub> of about 1.1 eV; measure-stress-measure method | Title not confirmed; 1.1 eV attribution unconfirmed | to retrieve |
| 20 | Static BTI | Volosov et al., "Positive Bias Temperature Instability in SiC-Based Power MOSFETs," Micromachines 15, 872, 2024 | DOI 10.3390/mi15070872; open access PMC11279283 | E<sub>a</sub> of about 80 meV for the deeper-oxide component; JEP184 method | | to retrieve |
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

## Priority 4: added from a second search (2026-11-30)

These sources fill gaps in the first list. Several are open access (arXiv, TU Wien, Aalborg, NREL), so they may be quicker to get. The citation details come from search results only.

### Near-interface traps and charge-trapping physics

| # | Topic | Source | Identifier | Why it matters | Notes | Status |
|---|---|---|---|---|---|---|
| 51 | Gate switching | T. Grasser, M. Feil, K. Waschneck, H. Reisinger, J. Berens, D. Waldhoer, A. Vasilev, M. Waltl, T. Aichinger, M. Bockstedte, W. Gustin, G. Pobegen, "A Recombination-Enhanced-Defect-Reaction-Based Model for the Gate Switching Instability in SiC MOSFETs," IEEE IRPS 2024 | DOI 10.1109/IRPS48228.2024.10529465 | Conference version of the GSI model (entry 2) | | **retrieved** |
| 52 | Gate switching | M. W. Feil, dissertation on radiative and non-radiative recombination behind gate switching instability, TU Wien, 2024 | repositum.tuwien.at | Full derivation of the REDR picture; light emission linked to V<sub>th</sub> recovery | Open access; handle not confirmed | to retrieve |
| 53 | Gate switching | Aichinger, Feil, Salmen, model for drift under gate switching stress and a spectroscopy method for interface point defects, Key Eng. Mater. 947, 69 | scientific.net KEM.947.69 | Engineering form of the GSI model | Title and year not confirmed | to retrieve |
| 54 | Gate switching | M. W. Feil, M. Weger, H. Reisinger, T. Aichinger, A. Kabakow, D. Waldhör, A. C. Jakowetz, S. Prigann, G. Pobegen, W. Gustin, M. Waltl, M. Bockstedte, T. Grasser, "Time-Gated Optical Spectroscopy of Field-Effect Stimulated Recombination via Interfacial Point Defects in Fully-Processed Silicon Carbide Power MOSFETs" | arXiv 2404.13463v1 | Defect identification (donor–acceptor pair recombination, carbon-cluster-like defect) | Open access | **retrieved** |
| 55 | Interface traps | Review of interface traps and near-interface traps in 4H-SiC MOSFETs, Energies 16(4), 1771, 2023 | mdpi.com/1996-1073/16/4/1771 | Classification of interface traps, in-gap NITs and NITs aligned with the conduction band | Open access; authors not confirmed | to retrieve |
| 56 | Interface traps | P. Fiorenza, F. Giannazzo, M. Saggio, F. Roccaforte, "Identification of two trapping mechanisms responsible of the threshold voltage variation in SiO<sub>2</sub>/4H-SiC MOSFETs" | arXiv 2004.14925 | Separates interface states and near-interface oxide traps with cyclic gate stress | Open access | **retrieved** |
| 57 | Interface traps | P. Fiorenza, F. Iucolano, G. Nicotra, C. Bongiorno, I. Deretzis, A. La Magna, F. Giannazzo, M. Saggio, C. Spinella, F. Roccaforte, "Electron trapping at SiO<sub>2</sub>/4H-SiC interface probed by transient capacitance measurements and atomic resolution chemical analysis," Nanotechnology 29, 397502, 2018 | DOI 10.1088/1361-6528/aad129; arXiv 2001.04712 | Trap level near the conduction band edge | Open access | **retrieved** |
| 58 | Interface traps | P. Fiorenza, M. Zignale, M. Camalleri, L. Scalia, E. Zanetti, M. Saggio, F. Giannazzo, F. Roccaforte, "Impact of the NO annealing duration on the SiO<sub>2</sub>/4H-SiC interface properties in lateral MOSFETs: the energetic profile of the near-interface-oxide traps," Mater. Sci. Semicond. Process., 2023 | DOI 10.1016/j.mssp.2023.107866; arXiv 2410.21235 | Energy profile of NIOTs against process | Open access | **retrieved** |
| 59 | NMP modeling | Schleich et al., two-state NMP model of PBTI in SiC with defect bands, implemented in Comphy, 2019 conference paper | iue.tuwien.ac.at/pdf/ib_2019/CP2019_Schleich_1.pdf | Trap bands for electron and hole trapping; physics-based BTI | Open access; title not confirmed | to retrieve |
| 60 | NMP modeling | Tyaginov et al., 2019 conference paper on border traps in lateral 4H-SiC transistors | iue.tuwien.ac.at/pdf/ib_2019/CP2019_Tyaginov_1.pdf | Border traps needed to fit I<sub>D</sub>–V<sub>GS</sub> at low temperature | Open access; title not confirmed | to retrieve |
| 61 | NMP modeling | Vasilev et al., 2020 conference paper on NMP modeling of hysteresis in 4H-SiC transistors | iue.tuwien.ac.at/pdf/ib_2020/CP2020_Vasilev_1.pdf | Hysteresis from hole capture | Open access; title not confirmed | to retrieve |
| 62 | NMP modeling | "Physical Modeling of Charge Trapping in 4H-SiC DMOSFET Technologies," IEEE Trans. Electron Devices, 2021 | DOI 10.1109/TED.2021.3092295 | Semi-automatic extraction of defect parameters in the two-state NMP framework | Authors not confirmed | to retrieve |
| 63 | NMP modeling | Comphy framework with NMP charge trapping of electrons and holes, validated on gate leakage from 80 to 573 K, 2025 preprint | arXiv 2512.02604 | Newest version of the framework | Open access; title not confirmed | to retrieve |
| 64 | Interface traps | G. Rescher, PhD thesis on threshold-voltage instabilities in SiC MOSFETs, TU Wien | iue.tuwien.ac.at/phd/rescher | Hysteresis, hole capture, measurement methods | Open access | to retrieve |

### Quantization of the inversion layer

| # | Topic | Source | Identifier | Why it matters | Notes | Status |
|---|---|---|---|---|---|---|
| 65 | Quantization | M. Hauck, J. Lehmeyer, G. Pobegen, H. B. Weber, M. Krieger, "An adapted method for analyzing 4H silicon carbide metal-oxide-semiconductor field-effect transistors," Communications Physics 1, 2018 | DOI 10.1038/s42005-018-0102-8 | The charge-sheet model offsets the surface potential because it ignores 2D subbands. Directly relevant to trap occupancy in inversion. | Open access | **retrieved** |
| 66 | Quantization | K. Ito, T. Kobayashi, T. Kimoto, "Anomalous conduction band fluctuation in silicon carbide metal-oxide-semiconductor structures revealed by electrical characterization of field effect transistors combined with self-consistent numerical calculations" | arXiv 1904.08574 | Interface states near E<sub>C</sub> explained by fluctuations of the 2D density of states | Open access | **retrieved** |
| 67 | Mobility | "Characterization of 4H-SiC MOSFETs Using First Principles Coulomb Scattering Mobility Modeling and Device Simulation," PhD dissertation, University of Maryland | drum.lib.umd.edu handle 1903/3347 | Coulomb scattering and D<sub>it</sub> extraction | Open access | to retrieve |

### Junction temperature and thermal impedance

| # | Topic | Source | Identifier | Why it matters | Notes | Status |
|---|---|---|---|---|---|---|
| 68 | TSEP | Y. Zhang, Y. Zhang, Z. Xu, Z. Wang, H. Wong, Z. Lu, A. Caruso, "A Guideline for Silicon Carbide MOSFET Thermal Characterization based on Source-Drain Voltage" | arXiv 2211.15174 | Body-diode TSEP, negative gate bias, Z<sub>th</sub> and structure functions | Open access | **retrieved** |
| 69 | TSEP | "Dynamic calibration: How to properly estimate junction temperature in SiC MOSFETs subject to body diode voltage shift" | vde-verlag.de proceedings 456288110 | V<sub>SD</sub> shifts after gate switching corrupt the static calibration | Venue (probably CIPS 2024) not confirmed | to retrieve |
| 70 | TSEP | J. Breuer, F. Dresel, A. Schletz, J. Klier, J. Leib, M. März, B. Eckardt, "Challenges of Junction Temperature Calibration of SiC MOSFETs for Power Cycling – a dynamic Approach," poster, CIPS 2024 | iisb.fraunhofer.de | Reversible V<sub>SD</sub> shift independent of temperature | Open access | **retrieved** |
| 71 | TSEP | Q. Zhang, W. Li, P. Zhang, "A High-accuracy Calibration Method of Transient TSEPs for Power Semiconductor Devices" | arXiv 2501.05005 | Calibration for transient measurements | Open access | **retrieved** |
| 72 | TSEP | Y. Zhang, Y. Zhang, H. Wong, S. Kalker, A. Caruso, L. Ruppert, F. Iannuzzo, R. W. de Doncker, "Figures-of-Merit Study for Thermal Transient Measurement of SiC MOSFETs," IEEE Trans. Power Electron. 39, 11583–11595, 2024 | DOI 10.1109/TPEL.2024.3382891 | A valid TSEP calibration does not guarantee a reproducible transient thermal measurement | | **retrieved** |

### Lifetime frameworks with aging feedback

| # | Topic | Source | Identifier | Why it matters | Notes | Status |
|---|---|---|---|---|---|---|
| 73 | Framework | Ceccarelli, Kotecha, Bahman, Iannuzzo, Mantooth, "Mission-Profile-Based Lifetime Prediction for a SiC MOSFET Power Module Using a Multi-Step Condition-Mapping Simulation Strategy," IEEE Trans. Power Electron. 34(10), 9698–9708, 2019 | DOI 10.1109/TPEL.2019.2893636 | Condition mapping (loss look-up tables) to cover long mission profiles quickly | Accepted version | **retrieved** |
| 74 | Framework | L. Ceccarelli, A. S. Bahman, F. Iannuzzo, "Impact of device aging in the compact electro-thermal modeling of SiC power MOSFETs," Microelectron. Reliab. 100–101, 113336, 2019 | ScienceDirect S0026271419304068 | Prescribed aging (+10 % and +20 % V<sub>T</sub>, solder voids) in an electro-thermal model. The aging is imposed, not derived from stress. | The thesis lists the co-author as Kotecha; the paper lists Bahman | **retrieved** |
| 75 | Framework | L. Ceccarelli, "Advanced Modeling of SiC Power MOSFETs aimed to the Reliability Evaluation of Power Modules," PhD thesis, Aalborg University, 2019 | vbn.aau.dk/files/549509445 | Collects 73 and 74; PSpice and LTspice compact models | Open access | **checked** |
| 76 | Framework | S. Chakraborty, M. M. Hasan, P. McGahan, D.-D. Tran, T. Geury, P. Davari, F. Blaabjerg, M. El Baghdadi, O. Hegazy, "Real-Life Mission Profile-Oriented Lifetime Estimation of a SiC Interleaved Bidirectional HV DC/DC Converter for Electric Vehicle Drivetrains," IEEE J. Emerg. Sel. Topics Power Electron. 10(5), 5142–5167, 2022 | DOI 10.1109/JESTPE.2021.3083198 | Mission-profile lifetime of a SiC DC/DC converter (package wear-out) | Accepted version | **retrieved** |
| 77 | Framework | NREL reports on accelerated aging of SiC MOSFETs under energy profiles | nrel.gov/docs/fy18osti/70550.pdf and 71331.pdf | DOE lab work on V<sub>th</sub> shift under storage-like profiles | Open access; titles not confirmed | to retrieve |

### Measurement methods on the B1505A

| # | Topic | Source | Identifier | Why it matters | Notes | Status |
|---|---|---|---|---|---|---|
| 78 | Readout | Keysight, "SiC MOSFET BTI-Vth Measurement for JEP184," application note 3123-1051 | keysight.com | JEP184 tests built into EasyEXPERT group+ on the B1505A | Some regions need a sign-up form | to retrieve |
| 79 | Readout | Keysight, "SiC MOSFET Vth Measurement for JEP183," application note 3122-2072 | keysight.com | JEP183 V<sub>th</sub> methods on the B1505A | | to retrieve |

### From the bibliography of entry 15 (gate switching modeling)

| # | Topic | Source | Identifier | Why it matters | Status |
|---|---|---|---|---|---|
| 80 | Gate switching | M. Zerarka et al., "New reliability model for power SiC MOSFET technologies under static and dynamic gate stress," Microelectron. Reliab. 150, 115190, 2023 | DOI 10.1016/j.microrel.2023.115190 | Arrhenius-based GSS model; the notes cite it for a stress-dependent time exponent | to retrieve |
| 81 | Gate switching | C. Chen et al., "Degradation dependency analysis and modeling of 1700 V planar-gate SiC MOSFETs under gate switching instability," IEEE Trans. Power Electron. 40(2), 3566–3577, 2025 | DOI 10.1109/TPEL.2024.3490172 | GSI model for planar devices | to retrieve |
| 82 | Gate switching | J. R. Garcia-Mere, A. A. Gomez, J. Roig-Guitart, J. Rodriguez, A. Rodriguez, "Aging modeling and simulation of the gate switching instability degradation in SiC MOSFETs," IEEE APEC 2024, 653–658 | IEEE Xplore | GSI aging inside a circuit simulation | to retrieve |
| 83 | Gate switching | H. Jiang, X. Zhong, G. Qiu, L. Tang, X. Qi, L. Ran, "Dynamic gate stress induced threshold voltage drift of silicon carbide MOSFET," IEEE Electron Device Lett. 41(9), 1284–1287, 2020 | DOI 10.1109/LED.2020.3007626 | Early dynamic gate stress data | to retrieve |
| 84 | Gate switching | H. Jiang et al., "A physical explanation of threshold voltage drift of SiC MOSFET induced by gate switching," IEEE Trans. Power Electron. 37(8), 8830–8834, 2022 | DOI 10.1109/TPEL.2022.3161678 | Field-enhancement mechanism, which competes with the REDR picture | to retrieve |
| 85 | Gate switching | P. Salmen, M. W. Feil, K. Waschneck, H. Reisinger, G. Rescher, T. Aichinger, "A new test procedure to realistically estimate end-of-life electrical parameter stability of SiC MOSFETs in switching operation," IEEE IRPS 2021 | DOI 10.1109/IRPS46558.2021.9405207 | Test procedure behind the AQG 324 DGS test | to retrieve |
| 86 | Gate switching | D. B. Habersat, A. J. Lelis, "AC-stress degradation and its anneal in SiC MOSFETs," IEEE Trans. Electron Devices 69(9), 5068–5073, 2022 | DOI 10.1109/TED.2022.3190815 | GSS damage anneals at 300 °C under negative DC overstress | to retrieve |
| 87 | Gate switching | R. Boldyrjew-Mast, C. Herrmann, X. Liu, X. Li, T. Basler, "Influence of the gate switching instability induced threshold voltage drift on the hard switching behavior of 1.2 kV SiC MOSFETs," IEEE IRPS 2025 | DOI 10.1109/IRPS48204.2025.10983112 | Effect of GSI drift on switching losses, which is the feedback that this project's loop models | to retrieve |
| 88 | Charge trapping | C. Schleich, "Modeling of Defect Related Reliability Phenomena in SiC Power-MOSFETs," PhD dissertation, TU Wien, 2022 | iue.tuwien.ac.at/phd/schleich | NMP and Comphy modeling of SiC BTI | to retrieve |
| 89 | Compact model | B. D. R. Bonkoungou, R. Gwoziecki, G. Perez, L. Sterna, Z. Khatir, "Optimized semi-physical EKV model for simulation of SiC MOSFETs," Microelectron. Reliab. 171, 115780, 2025 | DOI 10.1016/j.microrel.2025.115780 | Compact model that could host the drift model | to retrieve |

### Added by Brian (2026-11-30)

| # | Topic | Source | Identifier | Why it matters | Status |
|---|---|---|---|---|---|
| 90 | Dynamic R<sub>DS,on</sub> | Z. Wang, Y. Song, "Frequency-Dependent Physical Mechanisms and Modeling of Dynamic ON-Resistance in SiC MOSFETs," IEEE J. Electron Devices Soc., 2026 | DOI 10.1109/JEDS.2026.3710181 | Frequency dependence of the on-resistance during switching | **retrieved** |
| 91 | Circuit aging simulation | B. Tudor, J. Wang, Z. Chen, R. Tan, W. Liu, F. Lee, "An accurate MOSFET aging model for 28 nm integrated circuit simulation," Microelectron. Reliab. 52, 1565–1570, 2012 | ScienceDirect | Aging inside a circuit simulator (Si CMOS); method reference for the closed loop | **retrieved** |

