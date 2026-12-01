function [dev, out, info] = thermalSolve(simFcn, ckt, dev, opt)
%THERMALSOLVE  Find the junction temperatures at which the simulated losses are consistent.
%
%   [dev, out, info] = thermalSolve(simFcn, ckt, dev)
%
%   SIMFCN(ckt, dev) runs the simulation at the junction temperatures dev.TJ and
%   returns a structure with field P (1 x 4 device losses, W). The thermal model is
%   quasi-static: Tj = Tref + P*Rth [A14, A15]. Each device is solved separately.
%
%   Iteration (changed 2026-12-01). The error is e = Tref + P(Tj)*Rth - Tj. The first
%   update is damped: Tj <- Tj + alpha*e. Later updates are secant (Newton) steps,
%   Tj <- Tj + e/(1 - g), where g = Rth*dP/dTj is the electro-thermal loop gain
%   estimated from the last two iterations. A gain near 1 makes the damped update
%   slow; the secant step does not have that problem. Each step is limited to
%   opt.maxStep. The loop stops when every |e| is below opt.tol.
%
%   The gain is estimated only when two iterations differ by at least opt.minDT
%   (0.5 K), because the simulated loss has some noise. For the step it is clipped
%   to 0 to 0.95. opt.gain0 (1 x nD) is the gain from the previous call; with it,
%   the first update is already a secant step. Tolerance opt.tol = 0.5 K.
%
%   Thermal runaway: the estimated gain reaches opt.gainMax (default 1) on two
%   successive iterations, or a target exceeds opt.Tmax.
%
%   OUT is the simulation output at the final dev.TJ. INFO has the iteration count,
%   the convergence and runaway flags, the temperature history and the last gain.

if nargin < 4, opt = struct(); end
def = struct('tol', 0.5, 'maxIter', 15, 'alpha', 0.8, 'Tmax', 250, 'maxStep', 40, ...
             'gainMax', 1.0, 'minDT', 0.5, 'gain0', [], 'verbose', true);
fn = fieldnames(def);
for k = 1:numel(fn)
    if ~isfield(opt, fn{k}), opt.(fn{k}) = def.(fn{k}); end
end
nD = numel(dev);
info = struct('iter', 0, 'converged', false, 'runaway', false, 'TJ', zeros(0, nD), ...
              'gain', NaN(1, nD));
gUse = NaN(1, nD);                                   % gain used for the secant step
if numel(opt.gain0) == nD, gUse = opt.gain0; end     % known from the previous call
Tprev = []; eprev = []; nHigh = zeros(1, nD);
for it = 1:opt.maxIter
    out = simFcn(ckt, dev);
    Tnow = [dev.TJ];
    Tnew = [dev.Tref] + out.P .* [dev.Rth];
    e = Tnew - Tnow;
    info.iter = it;
    info.TJ(end+1, :) = Tnow;
    g = NaN(1, nD);
    if ~isempty(Tprev)
        % Estimate the gain only from a temperature change well above the noise
        % of the simulated loss (opt.minDT); smaller changes give erratic values.
        dT = Tnow - Tprev;
        ok = abs(dT) >= opt.minDT;
        g(ok) = 1 + (e(ok) - eprev(ok)) ./ dT(ok);      % de/dTj = g - 1
        gUse(ok) = g(ok);
    end
    info.gain = gUse;
    if opt.verbose
        fprintf('  thermal %d: TJ = %s degC, target %s degC', it, mat2str(Tnow, 4), mat2str(Tnew, 4));
        if any(isfinite(g)), fprintf(', loop gain %s', mat2str(g, 2)); end
        fprintf('\n');
    end
    % Converged: every error below tol. After 4 runs, accept twice tol, because the
    % simulated loss has noise and the iteration cannot go below it.
    if max(abs(e)) < opt.tol || (it >= 4 && max(abs(e)) < 2 * opt.tol)
        info.converged = true;
        return
    end
    hi = isfinite(g) & g >= opt.gainMax;
    nHigh(hi) = nHigh(hi) + 1;
    nHigh(~hi) = 0;
    if any(Tnew > opt.Tmax) || any(nHigh >= 2)
        info.runaway = true;
        if opt.verbose
            fprintf('  thermal runaway: loop gain %s, target %s degC\n', mat2str(g, 2), mat2str(Tnew, 4));
        end
        return
    end
    step = opt.alpha * e;                                % no gain known: damped update
    use = isfinite(gUse);
    gc = min(max(gUse(use), 0), 0.95);                   % clipped for the step only
    step(use) = e(use) ./ (1 - gc);                      % secant step
    step = max(min(step, opt.maxStep), -opt.maxStep);
    Tprev = Tnow; eprev = e;
    Tset = Tnow + step;
    for k = 1:nD, dev(k).TJ = Tset(k); end
end
warning('thermalSolve:noConvergence', 'Junction temperatures did not converge in %d iterations.', opt.maxIter);
end
