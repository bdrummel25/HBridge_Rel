function dev = deviceState()
%DEVICESTATE  State of the four MOSFETs: position, junction temperature and aging parameters.
%
%   dev = deviceState();
%   dev(1).TJ   = 125;      % U5 runs hot
%   dev(1).DVTO = 0.12;     % measured threshold shift of U5
%
%   This structure is the one place for device parameters. A B1505A readout or a
%   step of the aging loop changes it, and hbridgeParams writes it to the include
%   file. Each element is one device. The default values give pristine devices at
%   27 degC.
%
%   Fields
%     Name    board position, which is also the instance name in the schematic
%     Role    'hot', 'cool' or '' (not used by the simulation)
%     TJ      junction temperature passed to the subcircuit TEMP parameter (degC)
%     DVTO    threshold shift added to VTO (V)
%     KP0     multiplier on the channel mobility term p0 (-)
%     KILIM   multiplier on the saturation current limit ILIM (-)
%     DKD22   shift of the body-diode knee kd22 (V)
%     RDRIFT  drain series resistance for drift-region degradation (Ohm)
%     RSPKG   added power-source package resistance (Ohm)

names = {'U5', 'U6', 'U7', 'U8'};
for k = numel(names):-1:1
    dev(k) = struct('Name', names{k}, 'Role', '', 'TJ', 27, 'DVTO', 0, 'KP0', 1, ...
                    'KILIM', 1, 'DKD22', 0, 'RDRIFT', 0, 'RSPKG', 0);
end
end
