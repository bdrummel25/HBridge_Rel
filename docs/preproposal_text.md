# OE pre-proposal text (drafts as of November 2026)

These drafts are the last versions discussed with Claude. Brian may have edited them in the submitted form, and the submitted form is authoritative.

## Section 3: Overview of technical approach (1,000-character limit)

Grid storage power conversion systems (PCS) increasingly rely on wide-bandgap (WBG) SiC MOSFETs, whose degradation differs from silicon and lacks field history, making handbook lifetime estimates unreliable. This project will demonstrate a modular framework that predicts converter lifetime from measured component degradation. A top-down failure modes, mechanisms, and effects analysis of a dual active bridge PCS under grid duty cycles, informed by field data and utility input, will rank failure mechanisms by criticality and knowledge gap to set module priorities. This FY, an H-bridge test setup and a validated, temperature-dependent SPICE model of it will be built, and accelerated aging of its four 1.2 kV SiC MOSFETs will begin, with periodic measurements tracking device degradation. Supporting OE's reliable, affordable grid mission, this work lets utilities and storage operators plan maintenance, quantify how dispatch affects equipment life, and set procurement requirements.

Two edits were suggested and not yet confirmed. The first replaces "increasingly rely on" with "are moving toward." The second either drops the FMMEA or adds it as an objective, because the objectives below do not include it.

## Technical goals

1. Demonstrate a modular, extensible framework that predicts the lifetime of grid-storage power conversion systems from the measured degradation of their components, their interactions, and actual operating conditions.
2. Establish validated degradation models for wide-bandgap power devices under grid-relevant converter stress, where field reliability history is lacking.

## Objectives

1. Build and commission an H-bridge test setup for accelerated aging of SiC MOSFETs, with access for periodic in-situ device characterization.
2. Demonstrate a temperature-dependent SPICE model, including parasitics, that accurately reproduces the measured waveforms of the experimental H-bridge.
3. Begin accelerated aging of the four 1.2 kV SiC MOSFETs in the H-bridge.
4. Demonstrate tracking of device degradation through periodic measurement of key performance parameters.

## 6B: Impact Area (Utilization)

Expanding storage into new use cases and locations depends on reliable power conversion systems (PCS). In PV plants, where long-term field records exist, inverters account for 33% of corrective maintenance records across 880 U.S. sites [1]; comparable public data for storage PCS are scarce. Converter wear depends on how a system is used: under primary frequency regulation, converter wear was low because of low power utilization [2], so more demanding services cannot be assumed equally benign. Existing lifetime estimates for storage PCS rely on models developed for silicon IGBT modules [2], yet PCS designs are moving toward SiC MOSFETs, whose degradation differs and lacks field history. This work is a first step toward predicting PCS lifetime from measured SiC device degradation under realistic operating conditions, supporting OE's aim to facilitate "the safe installation and operation of energy storage in more locations" [3].

[1] T. Gunda et al., "A Machine Learning Evaluation of Maintenance Records for Common Failure Modes in PV Inverters," IEEE Access, vol. 8, pp. 211610–211620, 2020.
[2] M. Stecca et al., "Lifetime Estimation of Grid-Connected Battery Storage and Power Electronics Inverter Providing Primary Frequency Regulation," IEEE Open J. Ind. Electron. Soc., vol. 2, pp. 240–251, 2021.
[3] U.S. DOE, Electricity FY 2027 Congressional Justification, Vol. 3.

The claims were checked against their sources. Two findings shaped the text. The EPRI BESS incident database covers only safety incidents and does not separate PCS failures, so it was dropped. Altitude raises the rate of sudden cosmic-ray burnout, which is not a degradation mechanism, so the altitude claim was dropped.

## 6C: Benefits and value added

**Utilities and storage owners/operators:** This work gives utilities and storage operators new data linking converter operating conditions to SiC MOSFET degradation, along with a validated simulation method for estimating the electrical and thermal stress a PCS places on its devices under a given operating profile. Together, these give owners an early technical basis to:
- assess the equipment-life cost of offering a particular grid service or siting storage in a demanding location;
- plan condition-based maintenance rather than relying on fixed schedules or run-to-failure;
- set evidence-based reliability requirements in PCS procurement and warranty agreements.

## Decision point (end of Q2)

Begin aging under the planned conditions only if the commissioned H-bridge holds the hot-running SiC MOSFET at least [50] °C above the other three devices and the SPICE model reproduces its measured switching energy and peak V_DS within [15]%. If either criterion fails, revise the thermal design, bus voltage or gate-drive conditions before aging starts.

## Milestone (end of Q4)

Complete [four] periodic readouts on all four SiC MOSFETs in the H-bridge, and update the SPICE model with the measured parameters after each readout. Show that the hot-running MOSFET's parameter drift exceeds the measurement repeatability determined from an unstressed control device, and that its drift differs from that of the three cooler devices.

## Deliverable

An H-bridge test setup prototype and documented protocol for in-circuit accelerated aging and degradation tracking of SiC MOSFETs, with a validated SPICE model of the setup.

The bracketed values are placeholders.
