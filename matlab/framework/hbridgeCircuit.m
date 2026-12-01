function ckt = hbridgeCircuit()
%HBRIDGECIRCUIT  Default circuit, gate-drive and transient settings of spice/HBridge_aging.asc.
%
%   ckt = hbridgeCircuit();
%   ckt.t_dead = 0.3e-6;
%
%   The field names are the .param names that the schematic uses. hbridgeParams
%   combines this structure with the device states into the include file values.

ckt = struct();
% Timing (s)
ckt.t_sw   = 10e-6;     % switching period
ckt.t_dead = 0.25e-6;   % dead time at each edge
ckt.t_ps   = 0;         % delay of leg B (phase shift); keep below the start phase t_ph
ckt.t_rf   = 10e-9;     % gate-source rise and fall time
% Gate drive of leg A (U5, U6) and leg B (U7, U8) [A05]
% Leg A is accelerated. Leg B stays at the datasheet recommendation (+15 to +18 V
% on, -5 V off) as the reference. Absolute maximum: +21 / -10 V.
ckt.VGS_ON_A  = 20;     % V
ckt.VGS_OFF_A = -8;     % V
ckt.VGS_ON_B  = 18;     % V
ckt.VGS_OFF_B = -5;     % V
ckt.RG_A = 2.2;         % external gate resistor of U5 and U6 (Ohm); sweep_rg.m sets the dV/dt
ckt.RG_B = 2.2;         % external gate resistor of U7 and U8 (Ohm)
% Antiparallel SiC Schottky diodes D1 to D4 (VS-3C20ET12S2L-M3) [A46, A47]. Removed from
% the schematic on 2026-12-01 (to-do 3.17); these values are unused until they return.
ckt.TJ_SBD = 100;       % junction temperature of the diodes (degC); assumed, not solved
ckt.LPKG_SBD = 5e-9;    % lead inductance of each diode package (H); assumed D2PAK value
% DC bus (V) [A01]. 0.8 of the rated 1200 V, as in HTRB (AQG 324 QL-05).
ckt.V_BUS = 960;
% Load (H). About 15 A peak at 800 V and 100 kHz [A04]
ckt.L_1 = 100e-6;
ckt.L_2 = 33e-6;
% Transient (s)
% Chosen with speed_test.m on 2026-12-01 [A49]: against 1 ns and 180-230 us, the
% losses changed by <= 0.08 %, the peak current by 0.16 % and dV/dt by 0.4 %, and a
% run took 4.9 s instead of 21.8 s (150 degC, no Schottky diodes).
ckt.t_stop = 110e-6;    % stop time: 5 saved periods, for the period-to-period noise estimate
ckt.t_save = 60e-6;     % start of saved data (settling after the 20 us start-up ramp)
ckt.t_max  = 2e-9;      % maximum time step (2 ns since 2026-12-01: 5 ns resolved the 10-90 % dV/dt poorly)
end
