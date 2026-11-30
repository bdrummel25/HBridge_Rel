function [dev, dt, lim] = agingStep(dev, R, L)
%AGINGSTEP  Advance all damage states by one adaptive time step.
%
%   [dev, dt, lim] = agingStep(dev, R, L)
%
%   For each device and mechanism, the step that moves its parameter shift
%   P = D^(1/n) by L.step.delta is dt = ((P + delta)^n - D) / R. The shortest of these
%   sets dt for all states (capped at L.step.dtMax). All states then grow by R*dt.
%   LIM names the device and mechanism that set the step.

mech = fieldnames(L.step.delta);
dt = L.step.dtMax;
lim = 'dtMax';
for k = 1:numel(dev)
    for j = 1:numel(mech)
        m = mech{j};
        r = R(k).(m);
        if r <= 0, continue; end
        n = L.(m).n;
        P = dev(k).D.(m)^(1/n);
        tj = ((P + L.step.delta.(m))^n - dev(k).D.(m)) / r;
        if tj < dt
            dt = tj;
            lim = [dev(k).Name ' ' m];
        end
    end
end
for k = 1:numel(dev)
    for j = 1:numel(mech)
        dev(k).D.(mech{j}) = dev(k).D.(mech{j}) + max(R(k).(mech{j}), 0) * dt;
    end
end
dev = applyDamage(dev, L);
end
