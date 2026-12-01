function [dev, dt, lim] = agingStep(dev, R, L)
%AGINGSTEP  Advance all damage states by one adaptive time step.
%
%   [dev, dt, lim] = agingStep(dev, R, L)
%
%   Time-driven mechanisms: the step that moves the shift (lawShift) by
%   L.step.delta is dt = (((D + D0)^(1/n) + delta)^n - D0 - D) / R.
%   Gate switching (gsi): the state is the shift dV. The step that moves it by delta
%   is the cycle difference on the stretched-exponential curve of the present gate
%   condition, divided by the cycle rate. Near saturation this step is Inf.
%   The shortest step sets dt for all states. The step is then halved until no
%   device changes KP0 by more than L.step.delta.kp0. It is bounded by L.step.dtMin
%   and L.step.dtMax. LIM names the device and mechanism that set the step.

mech = {'pbti', 'nbti', 'off', 'hci', 'redg'};
dt = L.step.dtMax;
lim = 'dtMax';
for k = 1:numel(dev)
    for j = 1:numel(mech)
        m = mech{j};
        r = R(k).(m);
        if r <= 0, continue; end
        n = L.(m).n;
        if isfield(L.(m), 'D0'), D0 = L.(m).D0; else, D0 = 0; end
        P = (dev(k).D.(m) + D0)^(1/n);                 % lawShift + D0^(1/n)
        tj = ((P + L.step.delta.(m))^n - D0 - dev(k).D.(m)) / r;
        if tj < dt, dt = tj; lim = [dev(k).Name ' ' m]; end
    end
    if R(k).gsiF > 0 && R(k).gsiVmax > 0
        N0 = gsiShift('n', dev(k).D.gsi, R(k).gsiVmax, L.gsi);
        N1 = gsiShift('n', dev(k).D.gsi + L.step.delta.gsi, R(k).gsiVmax, L.gsi);
        if isfinite(N1)
            tj = (N1 - N0) / R(k).gsiF;
            if tj < dt, dt = tj; lim = [dev(k).Name ' gsi']; end
        end
    end
end
% The trap density moves KP0 through PBTI, NBTI and GSI together [A45]. Shorten the
% step until no device changes KP0 by more than L.step.delta.kp0.
if isfield(L.step.delta, 'kp0')
    kp = [dev.KP0];
    for it = 1:40
        trial = advance(dev, R, L, dt);
        if max(abs([trial.KP0] - kp)) <= L.step.delta.kp0 || dt <= L.step.dtMin, break; end
        dt = dt / 2;
        lim = 'KP0';
    end
end
if dt < L.step.dtMin
    dt = L.step.dtMin;
    lim = [lim ' (dtMin)'];
end
dev = advance(dev, R, L, dt);
end

function dev = advance(dev, R, L, dt)
mech = {'pbti', 'nbti', 'off', 'hci', 'redg'};
for k = 1:numel(dev)
    for j = 1:numel(mech)
        dev(k).D.(mech{j}) = dev(k).D.(mech{j}) + max(R(k).(mech{j}), 0) * dt;
    end
    if R(k).gsiF > 0 && R(k).gsiVmax > 0
        N0 = gsiShift('n', dev(k).D.gsi, R(k).gsiVmax, L.gsi);
        if isfinite(N0)
            dev(k).D.gsi = gsiShift('dv', N0 + R(k).gsiF * dt, R(k).gsiVmax, L.gsi);
        end
        % At or above the saturation of the present condition, dV stays as it is.
    end
end
dev = applyDamage(dev, L);
end
