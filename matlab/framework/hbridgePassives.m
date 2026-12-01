function Q = hbridgePassives(raw, ckt)
%HBRIDGEPASSIVES  Electrical stress on the parts of the H-bridge that are not MOSFETs.
%
%   Q = hbridgePassives(res.raw, ckt);   % ckt from hbridgeCircuit (default)
%
%   Q is a struct array with one element per part or node. Each element has the
%   fields Name, Desc, the quantities below and Noise. A quantity that is not
%   reported for a part is NaN.
%
%     Ipk    peak |current| (A)          Irms   RMS current (A)
%     Iavg   mean current (A)            Vpk    peak |voltage| (V)
%     Pavg   mean power (W): dissipated in a resistor or a winding, supplied by V10
%     dvdt1090  mean |dV/dt| between 10 % and 90 % of the swing (V/ns), nodes A and B
%
%   Each quantity is evaluated in each saved period separately. The reported value
%   is the mean over the periods. Noise.(quantity) is the spread (max - min) over
%   the periods. It estimates the numerical noise of the value, because the
%   circuit is periodic and every period should give the same result.
%
%   D1 to D4 (Schottky diodes, if present): Irms, Iavg (forward is positive) and the
%   conduction and capacitive loss Pavg.
%
%   Quantities left out on purpose (2026-12-01):
%     - R11 (1 MOhm from the negative bus to ground). The negative bus has no other
%       path to ground, so its potential is set by the solver tolerance, not by the
%       circuit. Its values changed by up to 6 % between runs.
%     - Peak currents of C1, R2 and V10, and the peak dV/dt. They are set by one
%       time step at a switching edge. The circuit has no parasitic inductance
%       [A06], so the spikes are not physical.
%     - The bus ripple (Vpp of C1). About 0.2 V on 960 V is below the relative
%       tolerance of the solver (reltol = 0.003, about 3 V).
%     - R1 (bleeder) and the bus voltage. They are fixed by the source.
%
%   The part values are copies of the values in spice/HBridge_aging.asc. run_tests
%   checks that the two agree [A42]. The gate resistors come from ckt.RG_A and
%   ckt.RG_B. Temperature is not considered.

if nargin < 2 || isempty(ckt), ckt = hbridgeCircuit(); end
val = hbridgePassiveValues();
rg = struct('R7', ckt.RG_A, 'R8', ckt.RG_A, 'R9', ckt.RG_B, 'R10', ckt.RG_B);
[iL1, t] = ltTrace(raw, 'I(L1)');
V  = @(n) ltTrace(raw, ['V(' n ')']);
I  = @(n) ltTrace(raw, ['I(' n ')']);

nP = max(1, round((t(end) - t(1)) / ckt.t_sw));    % whole periods saved
edges = t(1) + (0:nP) * (t(end) - t(1)) / nP;

vbus = V('vdc') - V('nbus');            % C1 and V10 sit on the source side of R2 (1 nOhm)
iR13 = I('R13');
vL2  = iR13 * val.R13;                  % L2 and R13 are in parallel
vL1  = V('a') - V('b') - vL2;           % L1 is in series with the L2 || R13 branch
iL2  = I('L2');
iV10 = I('V10');

Q = emptyQ();
Q(end+1) = row(t, edges, 'L1', 'load inductor (series)', ...
    struct('Ipk', iL1, 'Irms', iL1, 'Vpk', vL1, 'Pavg', iL1.^2 * val.Rser_L));
Q(end+1) = row(t, edges, 'L2', 'load inductor (parallel to R13)', ...
    struct('Ipk', iL2, 'Irms', iL2, 'Vpk', vL2, 'Pavg', iL2.^2 * val.Rser_L));
Q(end+1) = row(t, edges, 'R13', 'load resistor', ...
    struct('Irms', iR13, 'Vpk', vL2, 'Pavg', vL2 .* iR13));
Q(end+1) = row(t, edges, 'C1', 'bus capacitor', struct('Irms', I('C1')));
Q(end+1) = row(t, edges, 'R2', 'input current sense', struct('Iavg', I('R2'), 'Irms', I('R2')));
Q(end+1) = row(t, edges, 'V10', 'bus source (P = supplied power)', struct('Pavg', -vbus .* iV10));
gate = {'R7', 'U5'; 'R8', 'U6'; 'R9', 'U7'; 'R10', 'U8'};
for k = 1:size(gate, 1)
    ig = I(gate{k, 1});
    Q(end+1) = row(t, edges, gate{k, 1}, ['gate resistor of ' gate{k, 2}], ...
        struct('Irms', ig, 'Pavg', ig.^2 * rg.(gate{k, 1}))); %#ok<AGROW>
end
% Antiparallel Schottky diodes [A46]: anode net, cathode net. Skipped if the run has
% no diodes (older schematics and the test fixture).
dio = {'D1', 'a', 'vdc', 'U5'; 'D2', 'b', 'vdc', 'U7'; 'D3', 'nbus', 'a', 'U6'; 'D4', 'nbus', 'b', 'U8'};
% Since 2026-12-01 each diode is a subcircuit with its lead inductance; its forward
% current is the current into pin A, Ix(D1:A). Older runs have I(D1).
if any(strcmpi(raw.varNames, 'Ix(D1:A)')), dI = @(n) ltTrace(raw, ['Ix(' n ':A)']);
elseif any(strcmpi(raw.varNames, 'I(D1)')), dI = @(n) I(n);
else, dI = [];
end
if ~isempty(dI)
    for k = 1:size(dio, 1)
        id = dI(dio{k, 1});
        vak = V(dio{k, 2}) - V(dio{k, 3});
        Q(end+1) = row(t, edges, dio{k, 1}, ['Schottky diode across ' dio{k, 4}], ...
            struct('Irms', id, 'Iavg', id, 'Pavg', vak .* id)); %#ok<AGROW>
    end
end
nodes = {'A', 'a'; 'B', 'b'};
for k = 1:size(nodes, 1)
    v = V(nodes{k, 2}) - V('nbus');
    Q(end+1) = row(t, edges, nodes{k, 1}, ['switch node ' nodes{k, 1} ' (to negative bus)'], ...
        struct('Vpk', v, 'dvdt1090', v)); %#ok<AGROW>
end
end

% ------------------------------------------------------------------
function Q = emptyQ()
Q = struct('Name', {}, 'Desc', {}, 'Ipk', {}, 'Irms', {}, 'Iavg', {}, 'Vpk', {}, ...
           'Pavg', {}, 'dvdt1090', {}, 'Noise', {});
end

function r = row(t, edges, name, desc, w)
% w: one waveform per quantity. Each quantity is evaluated per period.
q = {'Ipk', 'Irms', 'Iavg', 'Vpk', 'Pavg', 'dvdt1090'};
r = struct('Name', name, 'Desc', desc);
nz = struct();
for k = 1:numel(q)
    r.(q{k}) = NaN;  nz.(q{k}) = NaN;
    if ~isfield(w, q{k}), continue; end
    x = w.(q{k});
    nP = numel(edges) - 1;
    per = zeros(1, nP);
    for p = 1:nP
        m = t >= edges(p) & t <= edges(p + 1);
        per(p) = metric(q{k}, t(m), x(m));
    end
    r.(q{k}) = mean(per);
    nz.(q{k}) = max(per) - min(per);
end
r.Noise = nz;
end

function y = metric(name, t, x)
span = t(end) - t(1);
switch name
    case {'Ipk', 'Vpk'}, y = max(abs(x));
    case 'Irms',         y = sqrt(trapz(t, x.^2) / span);
    case {'Iavg', 'Pavg'}, y = trapz(t, x) / span;
    case 'dvdt1090',     y = edgeRate(t, x) * 1e-9;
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
