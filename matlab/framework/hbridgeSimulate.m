function out = hbridgeSimulate(sim, ckt, dev, name)
%HBRIDGESIMULATE  One LTspice run of the H-bridge for the thermal and aging loops.
%
%   simFcn = @(ckt, dev) hbridgeSimulate(sim, ckt, dev);
%
%   Returns out.P (1 x 4 device losses, W), out.S (hbridgeRunSummary),
%   out.stress (hbridgeStress) and out.passive (hbridgePassives). Every call
%   overwrites the same run files.

if nargin < 4, name = 'aging'; end
try
    res = sim.run(hbridgeParams(ckt, dev), 'Name', name);
catch err
    % One retry with the conservative maximum time step [A49], if the run stopped
    % early or failed to converge at this parameter set.
    retryIds = {'LTspiceSim:rawIncomplete', 'LTspiceSim:incomplete', 'LTspiceSim:simError'};
    if ~any(strcmp(err.identifier, retryIds)) || ckt.t_max <= 1e-9
        rethrow(err);
    end
    fprintf(2, 'LTspice run failed (%s).\nRetrying once with t_max = 1 ns.\n', ...
            strtok(err.message, newline));
    ckt.t_max = 1e-9;
    res = sim.run(hbridgeParams(ckt, dev), 'Name', name);
end
out.S = hbridgeRunSummary(res.raw, ckt.t_sw);
out.P = [out.S.dev.P];
out.stress = hbridgeStress(res.raw, dev);
out.passive = hbridgePassives(res.raw, ckt);
end
