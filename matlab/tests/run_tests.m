function run_tests()
%RUN_TESTS  Tests that need no LTspice: readers, parameter files and run summary.
%
%   Run from MATLAB:  run(fullfile('matlab', 'tests', 'run_tests.m'))  or call run_tests
%   with matlab/tests on the path. The tests also run in GNU Octave.
%
%   The fixtures in tests/fixtures/ltspice26 come from an LTspice 26.0.1 GUI run of
%   spice/HBridge_aging.asc with the default parameters.

here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));
addpath(fullfile(root, 'matlab'));
addpath(fullfile(root, 'matlab', 'ltspice_toolchain'));
addpath(fullfile(root, 'matlab', 'framework'));
if exist('OCTAVE_VERSION', 'builtin')
    addpath(fullfile(here, 'octave_compat'));
end
fx = fullfile(root, 'tests', 'fixtures', 'ltspice26');

tests = {@() testRaw(fx), @() testLog(fx), @() testLogMeasFail(fx), @() testSummary(fx), ...
         @() testParams(root), @() testRewriteIncludes(), @() testBuildInclude(), ...
         @() testRates(fx), @() testAgingStep(), @() testThermal(fx), @() testAgingRun(fx), ...
         @() testPassives(fx, root), @() testExport(fx)};
names = {'raw reader', 'log reader', 'log with failed .meas', 'run summary vs .meas', ...
         'parameters vs schematic', 'include rewriting', 'include builder', ...
         'damage rates', 'aging step', 'thermal loop (mock simulator)', 'aging loop (mock simulator)', ...
         'passive parts', 'aging data and export'};
nFail = 0;
for k = 1:numel(tests)
    try
        tests{k}();
        fprintf('PASS  %s\n', names{k});
    catch e
        nFail = nFail + 1;
        fprintf('FAIL  %s: %s\n', names{k}, e.message);
    end
end
fprintf('%d of %d tests passed.\n', numel(tests) - nFail, numel(tests));
if nFail > 0, error('run_tests:failed', '%d test(s) failed.', nFail); end
end

function testRaw(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
assert(r.nPoints == 20150, 'point count');
assert(numel(r.varNames) == 53, 'variable count');
assert(abs(r.axis(1) - 180e-6) < 1e-12 && abs(r.axis(end) - 200e-6) < 1e-12, 'time offset');
il1 = ltTrace(r, 'I(L1)');
assert(abs(max(il1) - 3.72343373299) < 1e-4 && abs(min(il1) + 3.76882529259) < 1e-4, 'I(L1) extremes');
end

function testLog(fx)
lg = readLTspiceLog(fullfile(fx, 'HBridge_aging.log'), netMeas());
assert(isempty(lg.errors), ['unexpected errors: ' strjoin(lg.errors, ' | ')]);
assert(lg.completed && lg.opFound, 'completion or operating point');
assert(~isempty(strfind(lower(lg.opNote), 'source stepping')), 'operating point note');
assert(numel(lg.opWarnings) >= 11 && isempty(lg.warnings), 'singular-matrix lines should be operating-point warnings');
assert(abs(lg.meas.P_avg5 - 0.576886308055) < 1e-9, 'P_avg5');
assert(abs(lg.meas.eff - 98.8151555267) < 1e-7, 'eff');
assert(isnan(lg.meas.IL1_start) && any(strcmpi(lg.failed, 'il1_start')), 'failed measurement');
end

function testLogMeasFail(fx)
lg = readLTspiceLog(fullfile(fx, 'HBridge_aging_measfail.log'), netMeas());
assert(~isempty(lg.errors), 'a .meas syntax error must count as an error');
end

function testSummary(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
lg = readLTspiceLog(fullfile(fx, 'HBridge_aging.log'), netMeas());
S = hbridgeRunSummary(r, 10e-6);
ref = [lg.meas.P_avg5, lg.meas.P_avg6, lg.meas.P_avg7, lg.meas.P_avg8];
got = [S.dev.P];
assert(all(abs(got - ref) ./ ref < 2e-3), sprintf('device losses %s vs %s', mat2str(got, 5), mat2str(ref, 5)));
assert(abs(S.Pin - lg.meas.Pin) / lg.meas.Pin < 1e-3, 'Pin');
assert(abs(S.Pout - lg.meas.Pout) / lg.meas.Pout < 1e-3, 'Pout');
assert(abs(S.IL1mean - lg.meas.I_dc) < 1e-3, 'I_dc');
assert(S.nPeriods == 2, 'period count');
assert(all([S.dev.VdsAtTurnOn] < 0), 'ZVS at every turn-on');
end

function testParams(root)
p = hbridgeParams(hbridgeCircuit(), deviceState());
have = fieldnames(p);
% names in the default include file
inc = fileread(fullfile(root, 'spice', 'matlab_params.inc'));
incNames = regexp(inc, '(\w+)\s*=', 'tokens');
incNames = unique(cellfun(@(c) c{1}, incNames, 'UniformOutput', false));
missing = setdiff(incNames, have);
extra = setdiff(have, incNames);
assert(isempty(missing), ['missing from hbridgeParams: ' strjoin(missing, ', ')]);
assert(isempty(extra), ['not in matlab_params.inc: ' strjoin(extra, ', ')]);
% every {name} the schematic uses is either defined in it or supplied by MATLAB
asc = fileread(fullfile(root, 'spice', 'HBridge_aging.asc'));
used = regexp(asc, '\{([A-Za-z_]\w*)\}', 'tokens');
used = unique(cellfun(@(c) c{1}, used, 'UniformOutput', false));
defd = regexp(asc, '(\w+)=\{', 'tokens');
defd = unique(cellfun(@(c) c{1}, defd, 'UniformOutput', false));
undef = setdiff(used, [defd(:); have(:)]);
assert(isempty(undef), ['schematic uses undefined parameters: ' strjoin(undef, ', ')]);
end

function testRewriteIncludes()
src = tempname(); mkdir(src);
fid = fopen(fullfile(src, 'HBridge_aging.lib'), 'w'); fclose(fid);
net = sprintf(['* test\r\n.include matlab_params.inc\r\n.include HBridge_aging.lib\r\n' ...
               '.lib standard.mos\r\n.inc "C:\\abs\\x.lib"\r\n.end\r\n']);
[out, nP, nO] = ltRewriteIncludes(net, 'matlab_params.inc', fullfile('R', 'run.inc'), src);
assert(nP == 1 && nO == 1, sprintf('counts %d %d', nP, nO));
assert(~isempty(strfind(out, ['.include "' fullfile('R', 'run.inc') '"'])), 'parameter include');
assert(~isempty(strfind(out, ['.include "' fullfile(src, 'HBridge_aging.lib') '"'])), 'library include');
assert(~isempty(strfind(out, '.lib standard.mos')), 'library-folder file must stay');
assert(~isempty(strfind(out, sprintf('\r\n'))), 'line ends must stay CRLF');
delete(fullfile(src, 'HBridge_aging.lib')); rmdir(src);
end

function testBuildInclude()
txt = ltBuildInclude(struct('t_sw', 10e-6, 'TJ_U5', 125, 'expr', '{2*t_sw}'));
assert(~isempty(strfind(txt, '.param t_sw=1e-05')), 'numeric value');
assert(~isempty(strfind(txt, '.param TJ_U5=125')), 'integer value');
assert(~isempty(strfind(txt, '.param expr={2*t_sw}')), 'expression value');
end

function testRates(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
dev = deviceState();
for k = 1:4, dev(k).TJ = 27; end
L = degradationLaws();
R1 = damageRates(hbridgeStress(r, dev), dev, L);
mech = {'pbti', 'nbti', 'off'};
for j = 1:numel(mech)
    v = [R1.(mech{j})];
    assert(all(v > 0), [mech{j} ' rate must be positive']);
    assert(max(v) / min(v) < 1.1, [mech{j} ' rates of the four devices should agree']);
end
assert(all([R1.hci] == 0), 'HCI is off by default');
assert(all([R1.redg] == 0), 'REDG must be zero below the onset current');
assert(all(abs([R1.gsiF] - 1e5) < 1e3), 'one gate cycle per 10 us');
assert(all([R1.gsiVmin] < -5), 'minimum Vgs includes the undershoot');
dev(1).TJ = 150;                                 % a hotter U5 must age faster
R2 = damageRates(hbridgeStress(r, dev), dev, L);
assert(R2(1).nbti > 10 * R1(1).nbti && R2(2).nbti == R1(2).nbti, 'Arrhenius factor');
assert(R2(1).gsiVmax == R1(1).gsiVmax, 'GSI has no temperature factor');
end

function testAgingStep()
L = degradationLaws();
dev = deviceState();
R = struct('Name', {dev.Name}, 'pbti', 1e-25, 'nbti', 0, 'off', 0, 'hci', 0, 'redg', 0, ...
           'gsiF', 1e5, 'gsiVmin', -5, 'gsiVmax', 0.05);
[dev2, dt, lim] = agingStep(dev, R, L);
N1 = gsiShift('n', L.step.delta.gsi, 0.05, L.gsi);
assert(~isempty(strfind(lim, 'gsi')), ['limit ' lim]);
assert(abs(dt - max(N1 / 1e5, L.step.dtMin)) < 1e-6 * dt, 'step length');
assert(abs(dev2(1).D.gsi - gsiShift('dv', 1e5 * dt, 0.05, L.gsi)) < 1e-12, 'GSI state');
assert(abs(dev2(1).DVTO - (lawShift(1e-25 * dt, L.pbti) + dev2(1).D.gsi)) < 1e-9, 'DVTO');
% saturation: the GSI shift never exceeds its maximum
d = dev2;
for k = 1:200, d = agingStep(d, R, L); end
assert(d(1).D.gsi <= 0.05 + 1e-12 && d(1).D.gsi > 0.045, 'GSI saturation');
% a harsher gate condition maps to an equivalent cycle count and keeps the shift continuous
R2 = R; for k = 1:4, R2(k).gsiVmax = 0.1; end
d2 = agingStep(d, R2, L);
assert(d2(1).D.gsi > d(1).D.gsi && d2(1).D.gsi < 0.1, 'equivalent-cycle mapping');
end

function testThermal(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
sim = @(ckt, dev) mockSim(r, dev);
dev = contrastState();
[dev, out, info] = thermalSolve(sim, hbridgeCircuit(), dev, struct('verbose', false));
assert(info.converged && ~info.runaway, 'thermal convergence');
Texp = [dev.Tref] + out.P .* [dev.Rth];
assert(max(abs([dev.TJ] - Texp)) < 0.2, 'fixed point');
assert(dev(1).TJ > dev(1).Tref && dev(1).TJ - max([dev(2:4).TJ]) > 100, 'hot device on the plate, cool devices near ambient');
end

function testAgingRun(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
sim = @(ckt, dev) mockSim(r, dev);
[hist, dev] = agingRun(sim, hbridgeCircuit(), contrastState(), degradationLaws(), ...
                       struct('verbose', false, 'maxIter', 200, 'maxHours', 10000));
assert(all(diff([hist.hours]) > 0), 'time must increase');
assert(hist(end).hours >= 10000 || ~isempty(hist(end).eol), 'the loop must stop at maxHours or end of life');
assert(dev(1).D.pbti > dev(2).D.pbti && dev(1).D.nbti > dev(2).D.nbti, 'the hot device must accumulate more BTI damage');
assert(all([dev.DVTO] > 0), 'net threshold shift is positive');
end

function dev = contrastState()
% Device states with U5 on the hot plate and U6 to U8 at ambient, to test the contrast.
dev = deviceState();
for k = 1:4, dev(k).Rth = 1.5; end
dev(1).Tref = 142;
for k = 2:4, dev(k).Tref = 25; dev(k).Role = 'cool'; end
end

function testPassives(fx, root)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
Q = hbridgePassives(r);
q = @(n) Q(strcmp({Q.Name}, n));
assert(numel(Q) == 12, 'part count');
assert(~any(strcmp({Q.Name}, 'R11')), 'R11 is left out');
% the load current and the L1 trace agree
assert(abs(q('L1').Ipk - max(abs(ltTrace(r, 'I(L1)')))) < 0.02 * q('L1').Ipk, 'L1 peak current');
% periodic circuit: the period-to-period spread is small for the robust quantities
assert(q('L1').Noise.Irms < 0.01 * q('L1').Irms && q('R13').Noise.Pavg < 0.01 * q('R13').Pavg, 'noise estimate');
% Kirchhoff: L1 current = L2 current + R13 current
assert(abs(q('L1').Irms - sqrt(q('L2').Irms^2 + q('R13').Irms^2)) / q('L1').Irms < 0.05, 'load branch currents');
% power balance: R13 takes most of Pout
S = hbridgeRunSummary(r, 10e-6);
assert(q('R13').Pavg > 0 && q('R13').Pavg < 1.05 * S.Pout, 'R13 power');
% the bus sits near 800 V and the switch nodes swing over it
assert(abs(q('A').Vpk - 800) < 20 && q('A').dvdt1090 > 1 && q('C1').Irms > 0, 'bus and switch node');
assert(q('V10').Pavg > S.Pin, 'V10 also feeds R1');
% the values in hbridgePassiveValues match the schematic [A42]
asc = fileread(fullfile(root, 'spice', 'HBridge_aging.asc'));
val = hbridgePassiveValues();
chk = {'R1', val.R1; 'R2', val.R2; 'R11', val.R11; 'R13', val.R13; 'C1', val.C1; ...
       'R7', '{RG_A}'; 'R8', '{RG_A}'; 'R9', '{RG_B}'; 'R10', '{RG_B}'};
for k = 1:size(chk, 1)
    tok = regexp(asc, ['SYMATTR InstName ' chk{k, 1} '\s+SYMATTR Value (\S+)'], 'tokens', 'once');
    if isempty(tok)   % the Value line may come before the InstName line
        tok = regexp(asc, ['SYMATTR Value (\S+)\s+SYMATTR InstName ' chk{k, 1} '\s'], 'tokens', 'once');
    end
    assert(~isempty(tok), ['value of ' chk{k, 1} ' not found in the schematic']);
    if ischar(chk{k, 2})
        assert(strcmp(tok{1}, chk{k, 2}), sprintf('%s is %s in the schematic', chk{k, 1}, tok{1}));
    else
        v = spiceNum(tok{1});
        assert(abs(v - chk{k, 2}) <= 1e-9 * abs(chk{k, 2}), sprintf('%s is %s in the schematic', chk{k, 1}, tok{1}));
    end
end
end

function testExport(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
Q = hbridgePassives(r);
sim = @(ckt, dev) setfield(mockSim(r, dev), 'passive', Q); %#ok<SFLD>
L = degradationLaws();
ckt = hbridgeCircuit();
[hist, dev] = agingRun(sim, ckt, deviceState(), L, struct('verbose', false, 'maxHours', 1000));
A = agingData(hist, L);
nT = numel(hist);
assert(isequal(size(A.DVTO), [nT, 4]) && numel(A.hours) == nT, 'matrix sizes');
sumMech = A.mech.PBTI + A.mech.NBTI + A.mech.Off + A.mech.GSI;
assert(max(abs(sumMech(:) - A.DVTO(:))) < 1e-12, 'the mechanism contributions add up to DVTO');
assert(numel(A.pas) > 20 && numel(A.pas(1).v) == nT, 'passive series');
out = fullfile(tempdir, sprintf('hbridge_export_%d', round(1e6 * rand)));
agingExport(out, hist, dev, ckt, L);
for f = {'aging.mat', 'devices.csv', 'passives.csv', 'operating_point.inc'}
    assert(isfile(fullfile(out, f{1})), ['missing ' f{1}]);
end
M = dlmread(fullfile(out, 'devices.csv'), ',', 1, 0);
assert(isequal(size(M), [nT, 1 + 4 * 11]), 'devices.csv size');
assert(max(abs(M(:, 5) - A.DVTO(:, 1))) < 1e-8, 'devices.csv DVTO of U5');
inc = fileread(fullfile(out, 'operating_point.inc'));
assert(~isempty(strfind(inc, '.param V_BUS=960')), 'operating point');
rmdir(out, 's');
end

function v = spiceNum(s)
% Value of a SPICE number with a suffix, for example 60u, 1Meg, 2.2, 1n.
tok = regexp(lower(s), '^([-+0-9.e]+)(meg|[fpnumk]?)', 'tokens', 'once');
mult = struct('f', 1e-15, 'p', 1e-12, 'n', 1e-9, 'u', 1e-6, 'm', 1e-3, 'k', 1e3, 'meg', 1e6);
v = str2double(tok{1});
if ~isempty(tok{2}), v = v * mult.(tok{2}); end
end

function out = mockSim(r, dev)
% Stand-in for hbridgeSimulate: the fixture waveforms, with losses that rise with TJ.
out.P = 0.577 * (1 + 0.004 * ([dev.TJ] - 27));
out.stress = hbridgeStress(r, dev);
end

function net = netMeas()
% .meas definitions of spice/HBridge_aging.asc, as the netlist lists them
names = {'P_avg5', 'P_avg6', 'P_avg7', 'P_avg8', 'Pin', 'Pout', 'eff', 'Power_Loss', ...
         'I_dc', 'IL1_start', 'IL1_end', 'IL1_max', 'IL1_min'};
net = strjoin(cellfun(@(n) ['.meas TRAN ' n ' AVG x'], names, 'UniformOutput', false), char(10));
end
