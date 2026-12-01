%% run_aging.m
% Closed aging loop on spice/HBridge_aging.asc with the assumed values in
% docs/assumptions.md. The first iteration sets the thermal resistance to ambient
% for TJ = 150 degC (2 or 3 LTspice runs of about 5 s). Later iterations need 2 or 3 runs
% each. The run stops at 10000 h or at the first failure. Expect about 5 to 10 minutes.
%
% Every run writes a new folder results/aging_<yymmdd_HHMM>/ with
%   log.txt              the command-window output of the run
%   aging.mat            hist, dev, ckt, L
%   devices.csv          device states and the contribution of each mechanism
%   passives.csv         stress on the passive parts at each step
%   operating_point.inc  the simulation parameters at t = 0
%   figures/             fig1 to fig4 as 300 dpi PNG and vector PDF (agingFigures)

P = setupHBridge();
stamp = datestr(now, 'yymmdd_HHMM'); %#ok<TNOW1,DATST>
outDir = fullfile(P.results, ['aging_' stamp]);
if ~isfolder(outDir), mkdir(outDir); end
diary(fullfile(outDir, 'log.txt'));
fprintf('Aging run %s\nResults folder: %s\n\n', stamp, outDir);

try
    ckt = hbridgeCircuit();
    dev = deviceState();
    L   = degradationLaws();

    sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'), 'OutputDir', P.runs);
    sim.TimeoutSec = 300;   % a normal run takes about 16 s
    simFcn = @(c, d) hbridgeSimulate(sim, c, d);

    opt = struct('stop', 'first', 'maxHours', 10000, ...  % stop at the first device that fails
                 'TjSet', 150, ...      % degC at t = 0 [A12]
                 'TjSetBy', 'Rth');     % poor cooling to 25 degC ambient; Rth then held [A10]
    [hist, dev] = agingRun(simFcn, ckt, dev, L, opt);

    %% Save the data
    agingExport(outDir, hist, dev, ckt, L);
    A = agingData(hist, L);

    %% Passive parts: value at t = 0 and at the end
    fprintf('\nPassive parts: value at t = 0 and at t = %.0f h\n', A.hours(end));
    fprintf('Noise is the period-to-period spread at t = 0. A change smaller than it is not resolved.\n');
    fprintf('%-5s %-9s %12s %12s %9s %9s  %s\n', 'Part', 'Qty', 't = 0', 't = end', 'change', 'noise', 'Unit');
    for k = 1:numel(A.pas)
        a = A.pas(k).v(1);  b = A.pas(k).v(end);
        fprintf('%-5s %-9s %12.5g %12.5g %8.3f%% %8.3f%%  %s\n', A.pas(k).Part, A.pas(k).Qty, a, b, ...
                100 * (b - a) / abs(a), 100 * A.pas(k).noise / abs(a), A.pas(k).Unit);
    end

    %% Figures
    files = agingFigures(A, fullfile(outDir, 'figures'));
    fprintf('\nSaved %d figure files in %s\n', numel(files), fullfile(outDir, 'figures'));
catch err
    diary off
    rethrow(err);
end
diary off
