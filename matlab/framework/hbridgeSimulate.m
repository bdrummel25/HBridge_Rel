function out = hbridgeSimulate(sim, ckt, dev, name)
%HBRIDGESIMULATE  One LTspice run of the H-bridge for the thermal and aging loops.
%
%   simFcn = @(ckt, dev) hbridgeSimulate(sim, ckt, dev);
%
%   Returns out.P (1 x 4 device losses, W), out.S (hbridgeRunSummary) and
%   out.stress (hbridgeStress). Every call overwrites the same run files.

if nargin < 4, name = 'aging'; end
res = sim.run(hbridgeParams(ckt, dev), 'Name', name);
out.S = hbridgeRunSummary(res.raw, ckt.t_sw);
out.P = [out.S.dev.P];
out.stress = hbridgeStress(res.raw, dev);
end
