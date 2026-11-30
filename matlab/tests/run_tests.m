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
         @() testRates(fx), @() testAgingStep(), @() testThermal(fx), @() testAgingRun(fx)};
names = {'raw reader', 'log reader', 'log with failed .meas', 'run summary vs .meas', ...
         'parameters vs schematic', 'include rewriting', 'include builder', ...
         'damage rates', 'aging step', 'thermal loop (mock simulator)', 'aging loop (mock simulator)'};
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
L = degradationLaws();
R1 = damageRates(hbridgeStress(r, dev), dev, L);
mech = {'pbti', 'nbti', 'off', 'hci', 'redg'};
for j = 1:numel(mech)
    v = [R1.(mech{j})];
    assert(all(v > 0), [mech{j} ' rate must be positive']);
    assert(max(v) / min(v) < 1.1, [mech{j} ' rates of the four devices should agree']);
end
dev(1).TJ = 75;                                  % a hotter U5 must age faster
R2 = damageRates(hbridgeStress(r, dev), dev, L);
assert(R2(1).pbti > 2 * R1(1).pbti && R2(2).pbti == R1(2).pbti, 'Arrhenius factor');
end

function testAgingStep()
L = degradationLaws();
dev = deviceState();
R = struct('Name', {dev.Name}, 'pbti', 1e-9, 'nbti', 1e-11, 'off', 1e-12, 'hci', 1e-12, 'redg', 1e-12);
R(1).pbti = 2e-9;
[dev2, dt, lim] = agingStep(dev, R, L);
assert(strcmp(lim, 'U5 pbti'), ['limit ' lim]);
assert(abs(dt - L.step.delta.pbti^3 / 2e-9) < 1e-6 * dt, 'step length');
assert(abs(dev2(1).DVTO - (L.step.delta.pbti - (1e-11*dt)^(1/3) - (1e-12*dt)^(1/3))) < 1e-12, 'DVTO');
[dev3, dt3] = agingStep(dev2, R, L);             % second step: power law makes it longer
assert(dt3 > dt && abs(dev3(1).D.pbti^(1/3) - 2*L.step.delta.pbti) < 1e-12, 'second step');
end

function testThermal(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
sim = @(ckt, dev) mockSim(r, dev);
dev = deviceState();
[dev, out, info] = thermalSolve(sim, hbridgeCircuit(), dev, struct('verbose', false));
assert(info.converged && ~info.runaway, 'thermal convergence');
Texp = [dev.Tref] + out.P .* [dev.Rth];
assert(max(abs([dev.TJ] - Texp)) < 0.2, 'fixed point');
assert(dev(1).TJ > 45 && dev(1).TJ < 52 && all([dev(2:4).TJ] < 27), 'temperatures');
end

function testAgingRun(fx)
r = readLTspiceRaw(fullfile(fx, 'HBridge_aging.raw'));
sim = @(ckt, dev) mockSim(r, dev);
[hist, dev] = agingRun(sim, hbridgeCircuit(), deviceState(), degradationLaws(), ...
                       struct('verbose', false, 'maxIter', 200));
assert(~isempty(hist(end).eol), 'the loop must reach end of life');
assert(all(diff([hist.hours]) > 0), 'time must increase');
assert(~isempty(strfind(hist(end).eol{1}, 'U5')), 'the hot device must fail first');
assert(dev(1).DVTO > dev(2).DVTO, 'the hot device must drift more');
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
