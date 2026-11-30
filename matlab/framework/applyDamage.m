function dev = applyDamage(dev, L)
%APPLYDAMAGE  Set the aging parameters of each device from its damage states.
%   DVTO = Dpbti^(1/n) - Dnbti^(1/n) - Doff^(1/n) + Dgsi,  KP0 = 1 - Dhci^(1/n),
%   RDRIFT = Dredg^(1/n). See degradationLaws.
for k = 1:numel(dev)
    D = dev(k).D;
    dev(k).DVTO = D.pbti^(1/L.pbti.n) - D.nbti^(1/L.nbti.n) - D.off^(1/L.off.n) + D.gsi;
    dev(k).KP0 = max(1 - D.hci^(1/L.hci.n), 0.05);
    dev(k).RDRIFT = D.redg^(1/L.redg.n);
end
end
