function R = damageRates(st, dev, L)
%DAMAGERATES  Rate of each damage state of each device, dD/dt (state units per second).
%
%   R = damageRates(hbridgeStress(raw, dev), dev, degradationLaws());
%   R(k).pbti, R(k).nbti, R(k).off, R(k).hci, R(k).redg  (time-driven states)
%   R(k).gsiF (cycles/s), R(k).gsiVmin (V), R(k).gsiVmax (V)  (gate switching)
%
%   The time average covers all saved data. Each indicator mask is multiplied with
%   the integrand, so separate intervals are never joined across a gap.

for k = 1:numel(st)
    s = st(k);
    j = find(strcmp({dev.Name}, s.Name), 1);
    T = dev(j).TJ + 273.15;
    span = s.t(end) - s.t(1);
    avg = @(x) trapz(s.t, x) / span;
    arr = @(Ea) exp(-Ea / L.kB * (1/T - 1/L.T0));
    off = s.vgs < s.vt;
    r.Name = s.Name;
    r.pbti = L.pbti.A * arr(L.pbti.Ea) * avg(exp(L.pbti.gamma * s.vgs) .* (s.vgs > 0));
    r.nbti = L.nbti.A * arr(L.nbti.Ea) * avg(exp(L.nbti.gamma * abs(s.vgs)) .* (s.vgs < 0));
    r.off  = L.off.A  * arr(L.off.Ea)  * avg((max(s.vds, 0) / L.off.Vref).^L.off.m .* off);
    ov = s.vds > L.hci.VdsMin & s.id > L.hci.IdMin;
    r.hci  = L.hci.A  * arr(L.hci.Ea)  * avg(s.vds .* s.id .* ov);
    dio = s.id < -L.redg.IdMin & off & abs(s.id) > L.redg.IdTh;
    r.redg = L.redg.A * arr(L.redg.Ea) * avg(abs(s.id).^L.redg.p .* dio);
    % Gate switching: cycles per second that reach inversion and go below Vcrit.
    % The minimum Vgs includes undershoot [A41].
    r.gsiVmin = min(s.vgs);
    nOn = sum(s.vgs(1:end-1) < s.vt & s.vgs(2:end) >= s.vt);
    if r.gsiVmin < L.gsi.Vcrit
        r.gsiF = nOn / span;
    else
        r.gsiF = 0;
    end
    r.gsiVmax = L.gsi.kVmax * max(L.gsi.Vcrit - r.gsiVmin, 0);
    R(k) = r; %#ok<AGROW>
end
end
