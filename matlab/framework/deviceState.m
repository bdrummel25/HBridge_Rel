function dev = deviceState()
%DEVICESTATE  State of the four MOSFETs: position, thermal path, aging parameters and damage.
%
%   dev = deviceState();
%   dev(2).Rth = 1.5;       % U6 on a good heatsink instead
%
%   This structure is the one place for device parameters. A B1505A readout or a
%   step of the aging loop changes it, and hbridgeParams writes the simulation
%   parameters to the include file. Each element is one device. The IDs in brackets
%   refer to docs/assumptions.md.
%
%   Fields written to the simulation (see HBridge_aging.lib)
%     TJ      junction temperature passed to the subcircuit TEMP parameter (degC)
%     DVTO    threshold shift added to VTO (V)
%     KP0     multiplier on the channel mobility term p0 (-)
%     KILIM   multiplier on the saturation current limit ILIM (-)
%     DKD22   shift of the body-diode knee kd22 (V)
%     RDRIFT  drain series resistance for drift-region degradation (Ohm)
%     RSPKG   added power-source package resistance (Ohm)
%   Other fields
%     DNT     density of traps charged by aging near the channel (m^-2) [A43 to A45]
%     Name    board position, which is also the instance name in the schematic
%     Role    'hot' or 'cool'
%     Rth     thermal resistance from junction to the reference point (K/W) [A10, A11]
%     Tref    temperature of the reference point (degC) [A12]
%     VTO0    pristine VTO of the subcircuit (V); the subcircuit default is 2.0
%     D       damage states of the degradation mechanisms (see degradationLaws)

names = {'U5', 'U6', 'U7', 'U8'};
role  = {'hot', 'hot', 'hot', 'hot'};            % [A13] all four at about 175 degC (2026-12-01)
rth   = [20, 20, 20, 20];                         % K/W [A10, A11]: poor cooling; run_aging sets it for TJ = 175 degC (opt.TjSet)
tref  = [25, 25, 25, 25];                         % degC [A12]: ambient
% For a hot/cool contrast, set the cool positions to ambient, for example tref = [142, 25, 25, 25].
D0 = struct('pbti', 0, 'nbti', 0, 'off', 0, 'hci', 0, 'redg', 0, 'gsi', 0);
for k = numel(names):-1:1
    dev(k) = struct('Name', names{k}, 'Role', role{k}, 'TJ', 27, 'DVTO', 0, 'DNT', 0, 'KP0', 1, ...
                    'KILIM', 1, 'DKD22', 0, 'RDRIFT', 0, 'RSPKG', 0, ...
                    'Rth', rth(k), 'Tref', tref(k), 'VTO0', 2.0, 'D', D0);
end
end
