%% run_aging.m
% Closed aging loop on spice/HBridge_aging.asc with the assumed values in
% docs/assumptions.md. Each iteration solves the junction temperatures (about 3
% LTspice runs of 20 s) and then advances the damage. Expect 30 to 60 minutes.

P = setupHBridge();
ckt = hbridgeCircuit();
dev = deviceState();
L   = degradationLaws();

sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
sim.TimeoutSec = 300;   % a normal run takes about 16 s
simFcn = @(c, d) hbridgeSimulate(sim, c, d);

[hist, dev] = agingRun(simFcn, ckt, dev, L, struct('stop', 'first'));

stamp = datestr(now, 'yymmdd_HHMM'); %#ok<TNOW1,DATST>
save(fullfile(P.results, ['aging_' stamp '.mat']), 'hist', 'dev', 'ckt', 'L');

%% Plot
h  = [hist.hours];
D  = reshape([hist.dev], numel(dev), []).';          % iterations x devices
Pw = reshape([hist.P], numel(dev), []).';
names = {dev.Name};
fig = reuseFigure('HBridge: aging');
tl = tiledlayout(fig, 5, 1, 'TileSpacing', 'compact');
ax = gobjects(5, 1);
ax(1) = nexttile(tl); plot(ax(1), h, reshape([D.TJ], size(D)), 'o-');      ylabel(ax(1), 'T_J (^{\circ}C)');
ax(2) = nexttile(tl); plot(ax(2), h, Pw, 'o-');                              ylabel(ax(2), 'P (W)');
ax(3) = nexttile(tl); plot(ax(3), h, reshape([D.DVTO], size(D)), 'o-');    ylabel(ax(3), '\DeltaV_{TO} (V)');
ax(4) = nexttile(tl); plot(ax(4), h, reshape([D.KP0], size(D)), 'o-');     ylabel(ax(4), 'KP0');
ax(5) = nexttile(tl); plot(ax(5), h, 1e3*reshape([D.RDRIFT], size(D)), 'o-'); ylabel(ax(5), 'R_{DRIFT} (m\Omega)');
xlabel(ax(5), 'Time (h)');
legend(ax(1), names, 'Location', 'eastoutside');
set(ax, 'XGrid', 'on', 'YGrid', 'on');
linkaxes(ax, 'x');
title(tl, 'Aging with assumed laws (docs/assumptions.md)');
