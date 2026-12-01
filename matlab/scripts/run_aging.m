%% run_aging.m
% Closed aging loop on spice/HBridge_aging.asc with the assumed values in
% docs/assumptions.md. The first iteration solves the junction temperatures (about
% 6 LTspice runs of 16 s). Later iterations need 1 run each. The run stops at
% 10000 h. Expect about 10 minutes. It also reports the stress on the passive parts.

P = setupHBridge();
ckt = hbridgeCircuit();
dev = deviceState();
L   = degradationLaws();

sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
sim.TimeoutSec = 300;   % a normal run takes about 16 s
simFcn = @(c, d) hbridgeSimulate(sim, c, d);

opt = struct('stop', 'first', 'maxHours', 10000, ...
             'TjSet', 175);   % degC: the plate is set at t = 0 for this TJ, then held [A12]
[hist, dev] = agingRun(simFcn, ckt, dev, L, opt);

stamp = datestr(now, 'yymmdd_HHMM'); %#ok<TNOW1,DATST>
save(fullfile(P.results, ['aging_' stamp '.mat']), 'hist', 'dev', 'ckt', 'L');

%% Plot the devices (log time axis)
% A log axis cannot show t = 0. The pristine point is drawn at t0 and marked in the label.
t0 = 0.1;                                            % h
h  = max([hist.hours], t0);
D  = reshape([hist.dev], numel(dev), []).';          % iterations x devices
Pw = reshape([hist.P], numel(dev), []).';
names = {dev.Name};
fig = reuseFigure('HBridge: aging');
tl = tiledlayout(fig, 5, 1, 'TileSpacing', 'compact');
ax = gobjects(5, 1);
ax(1) = nexttile(tl); semilogx(ax(1), h, reshape([D.TJ], size(D)), 'o-');      ylabel(ax(1), 'T_J (^{\circ}C)');
ax(2) = nexttile(tl); semilogx(ax(2), h, Pw, 'o-');                              ylabel(ax(2), 'P (W)');
ax(3) = nexttile(tl); semilogx(ax(3), h, reshape([D.DVTO], size(D)), 'o-');    ylabel(ax(3), '\DeltaV_{TO} (V)');
ax(4) = nexttile(tl); semilogx(ax(4), h, reshape([D.KP0], size(D)), 'o-');     ylabel(ax(4), 'KP0');
ax(5) = nexttile(tl); semilogx(ax(5), h, 1e3*reshape([D.RDRIFT], size(D)), 'o-'); ylabel(ax(5), 'R_{DRIFT} (m\Omega)');
xlabel(ax(5), sprintf('Time (h); t = 0 is drawn at %g h', t0));
legend(ax(1), names, 'Location', 'eastoutside');
set(ax, 'XGrid', 'on', 'YGrid', 'on', 'XMinorGrid', 'on');
linkaxes(ax, 'x');
xlim(ax(1), [t0, max(h)]);
title(tl, 'Aging with assumed laws (docs/assumptions.md)');

%% Passive parts: stress against time
% Each row of the table is one quantity. The plot shows the change of each
% quantity relative to its value at t = 0, so that all parts share one axis.
Q = reshape([hist.passive], numel(hist(1).passive), []).';   % iterations x parts
qty = {'Ipk', 'A'; 'Irms', 'A'; 'Vpk', 'V'; 'Vpp', 'V'; 'Pavg', 'W'; 'dvdt', 'V/ns'; 'dvdt1090', 'V/ns'};
rows = {};                  % {part, quantity, unit}
for j = 1:size(Q, 2)
    for m = 1:size(qty, 1)
        if ~isnan(Q(1, j).(qty{m, 1}))
            rows(end+1, :) = {Q(1, j).Name, qty{m, 1}, qty{m, 2}}; %#ok<SAGROW>
        end
    end
end
partIdx = @(n) find(strcmp({Q(1, :).Name}, n), 1);
series = zeros(numel(hist), size(rows, 1));
for r = 1:size(rows, 1)
    j = partIdx(rows{r, 1});
    series(:, r) = [Q(:, j).(rows{r, 2})].';
end

fprintf('\nPassive parts: value at t = 0 and at t = %.0f h\n', hist(end).hours);
fprintf('%-5s %-5s %12s %12s %9s  %s\n', 'Part', 'Qty', 't = 0', 't = end', 'change', 'Unit');
for r = 1:size(rows, 1)
    a = series(1, r); b = series(end, r);
    fprintf('%-5s %-5s %12.5g %12.5g %8.3f%%  %s\n', rows{r, 1}, rows{r, 2}, a, b, 100*(b - a)/abs(a), rows{r, 3});
end

fig2 = reuseFigure('HBridge: passive stress');
tl2 = tiledlayout(fig2, 3, 1, 'TileSpacing', 'compact');
groups = {{'L1', 'L2', 'R13'}, 'Load (L1, L2, R13)'; ...
          {'C1', 'R1', 'R2', 'R11', 'V10', 'A', 'B'}, 'Bus and switch nodes'; ...
          {'R7', 'R8', 'R9', 'R10'}, 'Gate resistors'};
ax2 = gobjects(size(groups, 1), 1);
for g = 1:size(groups, 1)
    ax2(g) = nexttile(tl2);
    sel = find(ismember(rows(:, 1), groups{g, 1}));
    rel = 100 * (series(:, sel) - series(1, sel)) ./ abs(series(1, sel));
    semilogx(ax2(g), h, rel, 'o-');
    ylabel(ax2(g), 'Change from t = 0 (%)');
    title(ax2(g), groups{g, 2});
    legend(ax2(g), strcat(rows(sel, 1), {' '}, rows(sel, 2)), 'Location', 'eastoutside');
end
xlabel(ax2(end), sprintf('Time (h); t = 0 is drawn at %g h', t0));
set(ax2, 'XGrid', 'on', 'YGrid', 'on', 'XMinorGrid', 'on');
linkaxes(ax2, 'x');
xlim(ax2(1), [t0, max(h)]);
title(tl2, 'Electrical stress on the passive parts');
