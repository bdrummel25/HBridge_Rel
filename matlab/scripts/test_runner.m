%% test_runner.m
% End-to-end test of the MATLAB -> LTspice -> MATLAB loop on spice/HBridge_aging.asc.
%   1. Writes the default parameters to the include file.
%   2. Netlists the schematic, runs LTspice in batch mode, and reads the .raw and .log.
%   3. Compares the values that MATLAB calculates from the .raw file with the .meas
%      values from the .log. The old GUI reference (2026-11-30) used the old operating
%      point (+10 V, 250 uH), so it is printed for information only.
%   4. Plots the load current and the U6 waveforms.
% Save the schematic in the GUI before you run this script.

P = setupHBridge();

ckt = hbridgeCircuit();
dev = deviceState();
params = hbridgeParams(ckt, dev);

sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
% If LTspice is not found automatically, set the path here:
% sim.ExePath = fullfile(getenv('LOCALAPPDATA'), 'Programs', 'ADI', 'LTspice', 'LTspice.exe');

res = sim.run(params, 'Name', 'test');
S = hbridgeRunSummary(res.raw, ckt.t_sw);

%% Compare
% Reference: LTspice 26.0.1 GUI run at the OLD operating point. Information only.
ref = struct('P_avg5', 0.576886308055, 'P_avg6', 0.576488634615, 'P_avg7', 0.576488933187, ...
             'P_avg8', 0.576861047002, 'Pin', 192.628546054, 'Pout', 190.346197372, ...
             'I_dc', -0.0225861631912);
mine = struct('P_avg5', S.dev(1).P, 'P_avg6', S.dev(2).P, 'P_avg7', S.dev(3).P, ...
              'P_avg8', S.dev(4).P, 'Pin', S.Pin, 'Pout', S.Pout, 'I_dc', S.IL1mean);
fn = fieldnames(ref);
fprintf('\n%-8s %14s %14s %14s  %s\n', 'Value', '.meas (batch)', 'MATLAB (.raw)', 'old reference', 'Check');
nBad = 0;
for k = 1:numel(fn)
    m = res.meas.(fn{k});
    tol = max(2e-3 * abs(m), 2e-3);         % relative, with a floor for I_dc near 0
    ok = abs(mine.(fn{k}) - m) <= tol;
    nBad = nBad + ~ok;
    if ok, word = 'PASS'; else, word = 'FAIL'; end
    fprintf('%-8s %14.6g %14.6g %14.6g  %s\n', fn{k}, m, mine.(fn{k}), ref.(fn{k}), word);
end
fprintf('Mean I(L1) in each period: %s A\n', mat2str(S.IL1meanPerPeriod, 4));
fprintf('Elapsed LTspice time: %.1f s. Files: %s\n', res.elapsed, res.files.raw);
if nBad == 0
    fprintf('All checks passed.\n');
else
    warning('test_runner:mismatch', '%d check(s) failed. Send runs\\%s and the printed table.', ...
            nBad, 'HBridge_aging_mlrun_test.log');
end

%% Plot
[il1, t] = res.trace('I(L1)');
vab = res.trace('V(a)') - res.trace('V(b)');
vds = res.trace('V(a)') - res.trace('V(nbus)');
vgs = res.trace('V(g6)') - res.trace('V(s6)');
id  = res.trace('Ix(U6:D)');
tu = (t - t(1)) * 1e6;

fig = reuseFigure('HBridge: test run');
tl = tiledlayout(fig, 4, 1, 'TileSpacing', 'compact');
ax = gobjects(4, 1);
ax(1) = nexttile(tl); plot(ax(1), tu, il1); ylabel(ax(1), 'I(L1) (A)');
ax(2) = nexttile(tl); plot(ax(2), tu, vds, tu, vab); ylabel(ax(2), 'V (V)');
legend(ax(2), 'V_{DS} U6', 'V(A,B)', 'Location', 'eastoutside');
ax(3) = nexttile(tl); plot(ax(3), tu, id); ylabel(ax(3), 'I_D U6 (A)');
ax(4) = nexttile(tl); plot(ax(4), tu, vgs); ylabel(ax(4), 'V_{GS} U6 (V)');
xlabel(ax(4), 't - t_{save} (\mus)');
set(ax, 'XGrid', 'on', 'YGrid', 'on');
linkaxes(ax, 'x');
title(tl, sprintf('Batch run: P_{U6} = %.3f W, I_{dc} = %.3f A', S.dev(2).P, S.IL1mean));
