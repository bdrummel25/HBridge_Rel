function dev = applyDamage(dev, L)
%APPLYDAMAGE  Set the aging parameters of each device from its damage states.
%   vP = Dpbti^(1/n), vN = Dnbti^(1/n), vO = Doff^(1/n), vG = Dgsi
%   DVTO   = vP - vN - vO + vG
%   DNT    = (wBT*(vP + vN) + vG) * Cox/q      added charged traps (m^-2) [A43 to A45]
%   KP0    = (1 - Dhci^(1/n)) / (1 + fC*DNT/Nt0)
%   RDRIFT = Dredg^(1/n)
%   See degradationLaws.
T = L.trap;
for k = 1:numel(dev)
    D = dev(k).D;
    vP = D.pbti^(1/L.pbti.n);
    vN = D.nbti^(1/L.nbti.n);
    vO = D.off^(1/L.off.n);
    vG = D.gsi;
    dev(k).DVTO = vP - vN - vO + vG;
    dev(k).DNT = (T.wBT * (vP + vN) + vG) * T.Cox / T.q;
    dev(k).KP0 = max((1 - D.hci^(1/L.hci.n)) / (1 + T.fC * dev(k).DNT / T.Nt0), 0.05);
    dev(k).RDRIFT = D.redg^(1/L.redg.n);
end
end
