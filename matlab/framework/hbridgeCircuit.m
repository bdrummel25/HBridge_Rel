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
% Gate levels (V)
ckt.VGS_ON  = 18;      % datasheet recommends +15 to +18 V [A05]
ckt.VGS_OFF = -5;      % datasheet recommendation [A05]
% Load (H). About 15 A peak at 800 V and 100 kHz [A04]
ckt.L_1 = 100e-6;
ckt.L_2 = 33e-6;
% Transient (s)
ckt.t_stop = 200e-6;    % stop time
ckt.t_save = 180e-6;    % start of saved data
ckt.t_max  = 1e-9;      % maximum time step
end
