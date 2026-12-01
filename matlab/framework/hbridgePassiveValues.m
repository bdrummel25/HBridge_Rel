function val = hbridgePassiveValues()
%HBRIDGEPASSIVEVALUES  Values of the passive parts in spice/HBridge_aging.asc [A42].
%
%   The schematic sets these values directly. If you change a value in the
%   schematic, change it here too. run_tests checks that the two agree.
%   C1 is listed for the check only.

val.R1  = 200;      % bus bleeder (Ohm)
val.R2  = 1e-9;     % input current sense (Ohm)
val.R11 = 1e6;      % negative bus to ground (Ohm)
val.R13 = 1e3;      % load resistor parallel to L2 (Ohm)
val.Rg  = 2.2;      % gate resistors R7 to R10 (Ohm)
val.C1  = 60e-6;    % bus capacitor (F)
val.Rser_L = 1e-3;  % series resistance of L1 and L2 (Ohm), SpiceLine Rser=1m
end
