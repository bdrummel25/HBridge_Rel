function nets = hbridgeNets()
%HBRIDGENETS  Net names at the four pins of each MOSFET in spice/HBridge_aging.asc.
%   D drain, G gate, S1 Kelvin source, S2 power source. Names are lower case, as in
%   the .raw file.
nets = struct('Name', {'U5', 'U6', 'U7', 'U8'}, ...
              'D',  {'vdc', 'a', 'vdc', 'b'}, 'G', {'g5', 'g6', 'g7', 'g8'}, ...
              'S1', {'s5', 's6', 's7', 's8'}, 'S2', {'a', 'nbus', 'b', 'nbus'});
end
