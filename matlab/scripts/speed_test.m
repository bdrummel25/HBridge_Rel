%% speed_test.m
% Checks which simulation settings can be relaxed without changing the results.
% Runs the same circuit (pristine devices, all at TJ = 150 degC) with four
% combinations of the maximum time step t_max and the saved window
% (t_save, t_stop), and compares each with the baseline:
%   - LTspice run time
%   - the four device losses
%   - the peak load current
%   - the switch-node dV/dt (10-90 %) of both legs
%   - the mean load current in each saved period (settling)
%
% Run it twice: once with the LTspice solver set to "Alternate" and once with
% "Normal" (LTspice: Tools > Control Panel > SPICE > Default solver). The log
% file of each run states which solver it used.
%
% A case passes when every loss differs from the baseline by less than tolP, the
% peak current by less than tolI and the dV/dt by less than tolDV.
% Takes about 3 minutes with the Alternate solver.

P = setupHBridge();
sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
sim.TimeoutSec = 300;

tolP  = 0.005;          % relative, device losses
tolI  = 0.005;          % relative, peak load current
tolDV = 0.02;           % relative, switch-node dV/dt

ckt0 = hbridgeCircuit();
dev = deviceState();
for k = 1:numel(dev), dev(k).TJ = 150; end

%            name         t_max   t_save   t_stop
cases = {'baseline',    1e-9,  180e-6,  230e-6;
         'tmax5n',      5e-9,  180e-6,  230e-6;
         'short',       1e-9,   60e-6,  110e-6;
         'tmax5n_short', 5e-9,  60e-6,  110e-6};
n = size(cases, 1);
R = struct('name', cases(:, 1), 'time', NaN, 'P', NaN(1, 4), 'ILpk', NaN, ...
           'dvA', NaN, 'dvB', NaN, 'Iper', [], 'solver', '');
for i = 1:n
    ckt = ckt0;
    ckt.t_max = cases{i, 2};  ckt.t_save = cases{i, 3};  ckt.t_stop = cases{i, 4};
    fprintf('\nCase %s: t_max = %g ns, saved window %g to %g us\n', cases{i, 1}, ...
            1e9 * ckt.t_max, 1e6 * ckt.t_save, 1e6 * ckt.t_stop);
    res = sim.run(hbridgeParams(ckt, dev), 'Name', ['speed_' cases{i, 1}]);
    S = hbridgeRunSummary(res.raw, ckt.t_sw);
    Q = hbridgePassives(res.raw, ckt);
    q = @(name) Q(strcmp({Q.Name}, name));
    R(i).time = res.elapsed;
    R(i).P = [S.dev.P];
    R(i).ILpk = max(abs([S.IL1max, S.IL1min]));
    R(i).dvA = q('A').dvdt1090;
    R(i).dvB = q('B').dvdt1090;
    R(i).Iper = S.IL1meanPerPeriod;
    lg = fileread(res.files.log);
    tok = regexp(lg, 'solver\s*=\s*(\w+)', 'tokens', 'once');
    if ~isempty(tok), R(i).solver = tok{1}; end
end

%% Report
b = R(1);
fprintf('\nSolver: %s\n', R(1).solver);
fprintf('%-13s %8s %8s  %-30s %9s %9s %9s  %s\n', 'Case', 'time(s)', 'speedup', ...
        'P U5..U8 (W)', 'ILpk (A)', 'dvA', 'dvB', 'Check');
for i = 1:n
    r = R(i);
    dP  = max(abs(r.P - b.P) ./ abs(b.P));
    dI  = abs(r.ILpk - b.ILpk) / b.ILpk;
    dDV = max(abs([r.dvA - b.dvA, r.dvB - b.dvB]) ./ [b.dvA, b.dvB]);
    ok = dP <= tolP && dI <= tolI && dDV <= tolDV;
    if i == 1, word = 'reference'; elseif ok, word = 'PASS'; else, word = 'FAIL'; end
    fprintf('%-13s %8.1f %8.2f  %-30s %9.3f %9.1f %9.1f  %s', r.name, r.time, b.time / r.time, ...
            mat2str(r.P, 4), r.ILpk, r.dvA, r.dvB, word);
    if i > 1
        fprintf('  (dP %.2f %%, dI %.2f %%, dV/dt %.1f %%)', 100 * dP, 100 * dI, 100 * dDV);
    end
    fprintf('\n');
end
fprintf('\nMean load current in each saved period (A); a trend shows incomplete settling:\n');
for i = 1:n
    fprintf('  %-13s %s\n', R(i).name, mat2str(R(i).Iper, 3));
end
save(fullfile(P.results, ['speedtest_' lower(R(1).solver) '_' datestr(now, 'yymmdd_HHMM') '.mat']), ...
     'R', 'cases'); %#ok<TNOW1,DATST>
