function st = hbridgeStress(raw, dev)
%HBRIDGESTRESS  Terminal waveforms of each device for the degradation laws.
%
%   st = hbridgeStress(res.raw, dev);
%
%   For each device: t (s), vds, vgs (Kelvin source, V), id (drain pin current, A,
%   positive into the drain) and vt, the threshold of the subcircuit at the
%   simulated junction temperature: vt = VTO0 + DVTO - TJ*0.5/150 (V).
%   The drain pin current includes the displacement current of the device
%   capacitances [A37].

nets = hbridgeNets();
V = @(n) ltTrace(raw, ['V(' n ')']);
[~, t] = ltTrace(raw, 'I(L1)');
for k = 1:numel(nets)
    n = nets(k);
    j = find(strcmp({dev.Name}, n.Name), 1);
    st(k).Name = n.Name; %#ok<AGROW>
    st(k).t   = t;
    st(k).vds = V(n.D) - V(n.S2);
    st(k).vgs = V(n.G) - V(n.S1);
    st(k).id  = ltTrace(raw, sprintf('Ix(%s:D)', n.Name));
    st(k).vt  = dev(j).VTO0 + dev(j).DVTO - dev(j).TJ * 0.5 / 150;
end
end
