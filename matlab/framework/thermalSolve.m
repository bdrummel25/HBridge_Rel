function [dev, out, info] = thermalSolve(simFcn, ckt, dev, opt)
%THERMALSOLVE  Find the junction temperatures at which the simulated losses are consistent.
%
%   [dev, out, info] = thermalSolve(simFcn, ckt, dev)
%
%   SIMFCN(ckt, dev) runs the simulation at the junction temperatures dev.TJ and
%   returns a structure with field P (1 x 4 device losses, W). The thermal model is
%   quasi-static: Tj = Tref + P*Rth [A14, A15]. The update is damped:
%   TJ <- TJ + alpha*(Tref + P*Rth - TJ). The loop stops when every change is below
%   opt.tol, or when a junction exceeds opt.Tmax (thermal runaway).
%
%   OUT is the simulation output at the final dev.TJ. INFO has the iteration count,
%   the convergence flag, the runaway flag and the temperature history.

if nargin < 4, opt = struct(); end
def = struct('tol', 0.2, 'maxIter', 8, 'alpha', 0.8, 'Tmax', 250, 'verbose', true);
fn = fieldnames(def);
for k = 1:numel(fn)
    if ~isfield(opt, fn{k}), opt.(fn{k}) = def.(fn{k}); end
end
info = struct('iter', 0, 'converged', false, 'runaway', false, 'TJ', zeros(0, numel(dev)));
for it = 1:opt.maxIter
    out = simFcn(ckt, dev);
    Tnow = [dev.TJ];
    Tnew = [dev.Tref] + out.P .* [dev.Rth];
    info.iter = it;
    info.TJ(end+1, :) = Tnow;
    if opt.verbose
        fprintf('  thermal %d: TJ = %s degC, target %s degC\n', it, mat2str(Tnow, 4), mat2str(Tnew, 4));
    end
    if max(abs(Tnew - Tnow)) < opt.tol
        info.converged = true;
        return
    end
    if any(Tnew > opt.Tmax)
        info.runaway = true;
        return
    end
    Tset = Tnow + opt.alpha * (Tnew - Tnow);
    for k = 1:numel(dev), dev(k).TJ = Tset(k); end
end
warning('thermalSolve:noConvergence', 'Junction temperatures did not converge in %d iterations.', opt.maxIter);
end
