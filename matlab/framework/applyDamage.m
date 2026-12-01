function dev = applyDamage(dev, L)
%APPLYDAMAGE  Set the aging parameters of each device from its damage states.
%   vP, vN, vO = lawShift of the pbti, nbti and off states ((D+D0)^(1/n) - D0^(1/n)); vG = Dgsi
%   DVTO   = vP - vN - vO + vG
%   DNT    = (wBT*(vP + vN) + vG) * Cox/q      added charged traps (m^-2) [A43 to A45]
%   KP0    = (1 - Dhci^(1/n)) / (1 + fC*DNT/Nt0)
%   RDRIFT = Dredg^(1/n)
%   See degradationLaws.
T = L.trap;
for k = 1:numel(dev)
    D = dev(k).D;
    vP = lawShift(D.pbti, L.pbti);
    vN = lawShift(D.nbti, L.nbti);
    vO = lawShift(D.off, L.off);
    vG = D.gsi;
    dev(k).DVTO = vP - vN - vO + vG;
    dev(k).DNT = (T.wBT * (vP + vN) + vG) * T.Cox / T.q;
    dev(k).KP0 = max((1 - D.hci^(1/L.hci.n)) / (1 + T.fC * dev(k).DNT / T.Nt0), 0.05);
    dev(k).RDRIFT = D.redg^(1/L.redg.n);
end
end
