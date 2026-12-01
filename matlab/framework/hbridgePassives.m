function Q = hbridgePassives(raw, ckt)
%HBRIDGEPASSIVES  Electrical stress on the parts of the H-bridge that are not MOSFETs.
%
%   Q = hbridgePassives(res.raw, ckt);   % ckt from hbridgeCircuit (default)
%
%   Q is a struct array with one element per part or node. Each element has the
%   fields Name, Desc and the quantities below. A quantity that does not apply to a
%   part is NaN. The function uses all saved data (whole periods, see t_save).
%
%     Ipk    peak |current| (A)          Irms   RMS current (A)
%     Iavg   mean current (A)            Vpk    peak |voltage| (V)
%     Vrms   RMS voltage (V)             Vpp    peak-to-peak voltage (V)
%     Pavg   mean power (W): dissipated in a resistor or a winding, supplied by V10
%     dvdt   maximum |dV/dt| (V/ns), for the bridge nodes A and B
%     dvdt1090  mean |dV/dt| between 10 % and 90 % of the swing (V/ns), nodes A and B
%
%   The part values below are copies of the values in spice/HBridge_aging.asc. The
%   schematic sets them directly, not through matlab_params.inc. run_tests checks
%   that the two agree [A42]. The gate resistors come from ckt.RG_A and ckt.RG_B.
%   Temperature is not considered.

if nargin < 2 || isempty(ckt), ckt = hbridgeCircuit(); end
val = hbridgePassiveValues();
rg = struct('R7', ckt.RG_A, 'R8', ckt.RG_A, 'R9', ckt.RG_B, 'R10', ckt.RG_B);
[iL1, t] = ltTrace(raw, 'I(L1)');
V  = @(n) ltTrace(raw, ['V(' n ')']);
I  = @(n) ltTrace(raw, ['I(' n ')']);
span = t(end) - t(1);
avg  = @(x) trapz(t, x) / span;
rms  = @(x) sqrt(avg(x.^2));

vbus = V('vdc') - V('nbus');            % C1 and V10 sit on the source side of R2 (1 nOhm)
iR13 = I('R13');
vL2  = iR13 * val.R13;                  % L2 and R13 are in parallel
vL1  = V('a') - V('b') - vL2;           % L1 is in series with the L2 || R13 branch
iL2  = I('L2');

Q = struct('Name', {}, 'Desc', {}, 'Ipk', {}, 'Irms', {}, 'Iavg', {}, 'Vpk', {}, ...
           'Vrms', {}, 'Vpp', {}, 'Pavg', {}, 'dvdt', {}, 'dvdt1090', {});
Q(end+1) = row(t, 'L1', 'load inductor (series)', iL1, vL1, rms(iL1)^2 * val.Rser_L);
Q(end+1) = row(t, 'L2', 'load inductor (parallel to R13)', iL2, vL2, rms(iL2)^2 * val.Rser_L);
Q(end+1) = row(t, 'R13', 'load resistor', iR13, vL2, avg(vL2 .* iR13));
Q(end+1) = row(t, 'C1', 'bus capacitor', I('C1'), vbus, NaN);
Q(end+1) = row(t, 'R1', 'bus bleeder resistor', I('R1'), vbus, rms(I('R1'))^2 * val.R1);
Q(end+1) = row(t, 'R2', 'input current sense', I('R2'), NaN, NaN);
Q(end+1) = row(t, 'R11', 'negative bus to ground', I('R11'), V('nbus'), rms(I('R11'))^2 * val.R11);
Q(end+1) = row(t, 'V10', 'bus source (P = supplied power)', I('V10'), vbus, -avg(vbus .* I('V10')));
gate = {'R7', 'U5'; 'R8', 'U6'; 'R9', 'U7'; 'R10', 'U8'};
for k = 1:size(gate, 1)
    ig = I(gate{k, 1});
    Q(end+1) = row(t, gate{k, 1}, ['gate resistor of ' gate{k, 2}], ig, NaN, rms(ig)^2 * rg.(gate{k, 1})); %#ok<AGROW>
end
nodes = {'A', 'a'; 'B', 'b'};
for k = 1:size(nodes, 1)
    v = V(nodes{k, 2}) - V('nbus');
    r = row(t, nodes{k, 1}, ['switch node ' nodes{k, 1} ' (to negative bus)'], NaN, v, NaN);
    r.dvdt = max(abs(diff(v) ./ diff(t))) * 1e-9;
    r.dvdt1090 = edgeRate(t, v) * 1e-9;
    Q(end+1) = r; %#ok<AGROW>
end

end

function r = row(t, name, desc, i, v, p)
span = t(end) - t(1);
r = struct('Name', name, 'Desc', desc, 'Ipk', NaN, 'Irms', NaN, 'Iavg', NaN, ...
           'Vpk', NaN, 'Vrms', NaN, 'Vpp', NaN, 'Pavg', p, 'dvdt', NaN, 'dvdt1090', NaN);
if ~all(isnan(i))
    r.Ipk = max(abs(i)); r.Irms = sqrt(trapz(t, i.^2) / span); r.Iavg = trapz(t, i) / span;
end
if ~all(isnan(v))
    r.Vpk = max(abs(v)); r.Vrms = sqrt(trapz(t, v.^2) / span); r.Vpp = max(v) - min(v);
end
end

function s = edgeRate(t, v)
% Mean |dV/dt| of all edges, each measured between 10 % and 90 % of the swing.
lo = min(v) + 0.1 * (max(v) - min(v));
hi = min(v) + 0.9 * (max(v) - min(v));
[tl, dl] = crossings(t, v, lo);
[th, dh] = crossings(t, v, hi);
ev = sortrows([tl, dl, zeros(size(tl)); th, dh, ones(size(th))]);   % time, direction, level
rates = [];
for k = 1:size(ev, 1) - 1
    a = ev(k, :); b = ev(k + 1, :);
    rising  = a(3) == 0 && b(3) == 1 && a(2) > 0 && b(2) > 0;
    falling = a(3) == 1 && b(3) == 0 && a(2) < 0 && b(2) < 0;
    if (rising || falling) && b(1) > a(1)
        rates(end + 1) = (hi - lo) / (b(1) - a(1)); %#ok<AGROW>
    end
end
if isempty(rates), s = NaN; else, s = mean(rates); end
end

function [tc, dir] = crossings(t, v, level)
% Times (linear interpolation) and directions (+1 rising, -1 falling) at which v crosses level.
i = find((v(1:end-1) - level) .* (v(2:end) - level) < 0);
tc = t(i) + (level - v(i)) .* (t(i + 1) - t(i)) ./ (v(i + 1) - v(i));
dir = sign(v(i + 1) - v(i));
tc = tc(:); dir = dir(:);
end
