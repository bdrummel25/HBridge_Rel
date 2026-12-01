%% sweep_rg.m
% Sweep the external gate resistance of both legs and report the switch-node
% dV/dt. The goal is the AQG 324 QL-10 dynamic reverse bias level of at least
% 50 V/ns [A05, A42]. Each run takes about 16 s.
%
% The devices are pristine and run at TJ = 175 degC. The other settings come
% from hbridgeCircuit (gate levels of each leg, V_BUS). After the sweep, set
% ckt.RG_A and ckt.RG_B in hbridgeCircuit.m to the chosen value.

P = setupHBridge();
sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
sim.TimeoutSec = 300;

rgList = [2.2, 1.5, 1.0, 0.5, 0.2, 0.05];   % Ohm; the die adds its internal 2.7 Ohm
dvdtTarget = 50;                            % V/ns
TJ = 175;                                   % degC

ckt0 = hbridgeCircuit();
dev = deviceState();
for k = 1:numel(dev), dev(k).TJ = TJ; end

n = numel(rgList);
res = struct('Rg', num2cell(rgList), 'dvdtA', NaN, 'dvdtB', NaN, 'avgA', NaN, 'avgB', NaN, 'VdsMax', NaN, ...
             'VgsMin', NaN(1, 4), 'VgsMax', NaN(1, 4), 'P', NaN(1, 4), 'IL1max', NaN);
for i = 1:n
    ckt = ckt0;
    ckt.RG_A = rgList(i);
    ckt.RG_B = rgList(i);
    fprintf('Rg = %.2f Ohm\n', rgList(i));
    out = hbridgeSimulate(sim, ckt, dev, 'rgsweep');
    q = @(name) out.passive(strcmp({out.passive.Name}, name));
    res(i).dvdtA  = q('A').dvdt;
    res(i).dvdtB  = q('B').dvdt;
    res(i).avgA   = q('A').dvdt1090;
    res(i).avgB   = q('B').dvdt1090;
    res(i).VdsMax = max([out.S.dev.VdsMax]);
    res(i).VgsMin = [out.S.dev.VgsMin];
    res(i).VgsMax = [out.S.dev.VgsMax];
    res(i).P      = out.P;
    res(i).IL1max = out.S.IL1max;
end

fprintf('\nGate resistance sweep at TJ = %g degC, V_BUS = %g V\n', TJ, ckt0.V_BUS);
fprintf('Leg A: %+g / %+g V. Leg B: %+g / %+g V.\n', ckt0.VGS_ON_A, ckt0.VGS_OFF_A, ckt0.VGS_ON_B, ckt0.VGS_OFF_B);
fprintf('Peak dV/dt is the largest step-to-step slope. 10-90 is the mean over each edge.\n');
fprintf('%6s %9s %9s %9s %9s %9s %9s %26s %26s %26s\n', 'Rg', 'peak A', 'peak B', '10-90 A', '10-90 B', 'VdsMax', 'IL1max', ...
        'VgsMin U5..U8 (V)', 'VgsMax U5..U8 (V)', 'P U5..U8 (W)');
for i = 1:n
    r = res(i);
    fprintf('%6.2f %9.1f %9.1f %9.1f %9.1f %9.1f %9.2f %26s %26s %26s\n', r.Rg, r.dvdtA, r.dvdtB, r.avgA, r.avgB, r.VdsMax, ...
            r.IL1max, mat2str(r.VgsMin, 3), mat2str(r.VgsMax, 3), mat2str(r.P, 3));
end
ok = find(min([res.avgA; res.avgB], [], 1) >= dvdtTarget, 1);     % largest Rg whose 10-90 % rate reaches the target
if isempty(ok)
    fprintf(['\nNo value reaches %g V/ns. The turn-off current then limits dV/dt, not the gate.\n' ...
             'Raise the current at turn-off (smaller L_1/L_2) or change the gate edge time t_rf.\n'], dvdtTarget);
else
    fprintf('\nThe largest Rg that reaches %g V/ns on both legs is %.2f Ohm.\n', dvdtTarget, rgList(ok));
    fprintf('Set ckt.RG_A and ckt.RG_B in hbridgeCircuit.m to this value.\n');
end
save(fullfile(P.results, ['rgsweep_' datestr(now, 'yymmdd_HHMM') '.mat']), 'res', 'ckt0', 'TJ'); %#ok<TNOW1,DATST>

fig = reuseFigure('HBridge: gate resistance sweep');
ax = axes(clf(fig));
plot(ax, rgList, [res.dvdtA], 'o-', rgList, [res.dvdtB], 's-', rgList, [res.avgA], 'o--', rgList, [res.avgB], 's--');
yline(ax, dvdtTarget, '--', 'QL-10 minimum');
xlabel(ax, 'External gate resistance R_G (\Omega)');
ylabel(ax, 'Switch-node |dV/dt| (V/ns)');
legend(ax, {'Leg A peak', 'Leg B peak', 'Leg A 10-90 %', 'Leg B 10-90 %'}, 'Location', 'best');
grid(ax, 'on');
