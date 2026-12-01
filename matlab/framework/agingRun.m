function [hist, dev] = agingRun(simFcn, ckt, dev, L, opt)
%AGINGRUN  Closed aging loop: thermal solve, damage rates, adaptive step, repeat.
%
%   [hist, dev] = agingRun(simFcn, ckt, dev, L)
%
%   SIMFCN(ckt, dev) runs one simulation and returns a structure with fields
%   P (1 x 4 losses, W) and stress (see hbridgeStress). hbridgeSimulate is the
%   LTspice version. Each iteration:
%     1. thermalSolve finds consistent junction temperatures at the present damage;
%     2. damageRates evaluates the laws on the waveforms at those temperatures;
%     3. checkEndOfLife stops the loop if a device has reached a limit;
%     4. agingStep advances all damage states by the adaptive step.
%   HIST has one element per iteration, with the time in hours, the device states,
%   the losses, the rates, the mechanism that limited the step and, if the simulator
%   returns it, the stress on the passive parts (hbridgePassives).
%
%   opt.TjSet ([]: off). With a value (scalar or 1 x 4, degC), the first iteration
%   sets the thermal path so that the pristine device runs at TjSet.
%   opt.TjSetBy ('Rth' or 'Tref', default 'Rth'). 'Rth': Tref stays at its value
%   (ambient) and Rth = (TjSet - Tref)/P. This is a device with poor cooling, and
%   the loss sets Tj. 'Tref': Rth stays and Tref = TjSet - P*Rth (a hot plate).
%   Either value then stays
%   fixed, as a hot plate held at one setting, and Tj follows the loss.
%   opt.maxIter (60), opt.maxHours (20000: stop when the simulated time reaches this), opt.stop ('first': stop at the first device at end of life;
%   'all': stop when every device has reached a limit), opt.thermal (thermalSolve
%   options), opt.verbose (true)

if nargin < 5, opt = struct(); end
def = struct('TjSet', [], 'TjSetBy', 'Rth', 'maxIter', 60, 'maxHours', 20000, 'stop', 'first', 'thermal', struct(), 'verbose', true);
fn = fieldnames(def);
for k = 1:numel(fn)
    if ~isfield(opt, fn{k}), opt.(fn{k}) = def.(fn{k}); end
end
opt.thermal.verbose = opt.verbose;
dev = applyDamage(dev, L);
tHours = 0;
hist = struct('hours', {}, 'dev', {}, 'P', {}, 'R', {}, 'limit', {}, 'eol', {}, 'thermal', {}, ...
              'passive', {});
for m = 1:opt.maxIter
    if opt.verbose, fprintf('Iteration %d, t = %.1f h\n', m, tHours); end
    if m == 1 && ~isempty(opt.TjSet)
        [dev, out, th] = setPlate(simFcn, ckt, dev, opt);
    else
        [dev, out, th] = thermalSolve(simFcn, ckt, dev, opt.thermal);
    end
    if any(isfinite(th.gain)), opt.thermal.gain0 = th.gain; end   % start the next solve with it
    R = damageRates(out.stress, dev, L);
    eol = checkEndOfLife(dev, L);
    if th.runaway, eol{end+1} = 'thermal runaway'; end %#ok<AGROW>
    h = struct('hours', tHours, 'dev', dev, 'P', out.P, 'R', R, 'limit', '', ...
               'eol', {eol}, 'thermal', th, 'passive', passiveOf(out));
    if isEndOfLife(eol, dev, opt.stop)
        hist(end+1) = h; %#ok<AGROW>
        if opt.verbose, fprintf('End of life: %s\n', strjoin(eol, '; ')); end
        return
    end
    Ls = L;                      % the last step ends exactly at opt.maxHours
    Ls.step.dtMax = max(min(L.step.dtMax, (opt.maxHours - tHours) * 3600), L.step.dtMin);
    [dev, dt, lim] = agingStep(dev, R, Ls);
    h.limit = lim;
    hist(end+1) = h; %#ok<AGROW>
    tHours = tHours + dt / 3600;
    if tHours >= opt.maxHours - 1e-9
        if opt.verbose, fprintf('Reached opt.maxHours = %g h.\n', opt.maxHours); end
        [dev, out] = thermalSolve(simFcn, ckt, dev, opt.thermal);
        hist(end+1) = struct('hours', tHours, 'dev', dev, 'P', out.P, ...
            'R', damageRates(out.stress, dev, L), 'limit', '', 'eol', {checkEndOfLife(dev, L)}, ...
            'thermal', struct('iter', 0, 'converged', true, 'runaway', false, 'TJ', [dev.TJ]), ...
            'passive', passiveOf(out)); %#ok<AGROW>
        return
    end
    if opt.verbose
        fprintf('  step %.1f h set by %s; DVTO %s V, KP0 %s, RDRIFT %s mOhm\n', dt/3600, lim, ...
            mat2str([dev.DVTO], 3), mat2str([dev.KP0], 4), mat2str(1e3*[dev.RDRIFT], 3));
    end
end
end

function tf = isEndOfLife(eol, dev, mode)
if isempty(eol), tf = false; return; end
if strcmpi(mode, 'first'), tf = true; return; end
hit = cellfun(@(s) strtok(s), eol, 'UniformOutput', false);
tf = all(ismember({dev.Name}, hit)) || any(strcmp(eol, 'thermal runaway'));
end

function q = passiveOf(out)
if isfield(out, 'passive'), q = out.passive; else, q = []; end
end

function [dev, out, th] = setPlate(simFcn, ckt, dev, opt)
% Run once at TJ = opt.TjSet, set the thermal path for TjSet at that loss, and
% solve. Repeat while the loss changes with the new temperatures.
Tset = opt.TjSet .* ones(1, numel(dev));
for k = 1:numel(dev), dev(k).TJ = Tset(k); end
out = simFcn(ckt, dev);
for it = 1:5
    for k = 1:numel(dev)
        if strcmpi(opt.TjSetBy, 'Rth')
            dev(k).Rth = (Tset(k) - dev(k).Tref) / out.P(k);
        else
            dev(k).Tref = Tset(k) - out.P(k) * dev(k).Rth;
        end
        dev(k).TJ = Tset(k);
    end
    if opt.verbose
        fprintf('  thermal path set (%s): Tref = %s degC, Rth = %s K/W for TJ = %s degC\n', ...
                opt.TjSetBy, mat2str([dev.Tref], 4), mat2str([dev.Rth], 4), mat2str(Tset, 4));
    end
    [dev, out, th] = thermalSolve(simFcn, ckt, dev, opt.thermal);
    if max(abs([dev.TJ] - Tset)) < 0.5, return; end
end
end
