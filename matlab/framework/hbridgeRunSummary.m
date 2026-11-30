function S = hbridgeRunSummary(raw, tsw, vthSplit)
%HBRIDGERUNSUMMARY  Load current, losses, ZVS and diode conduction from an HBridge_aging run.
%
%   S = hbridgeRunSummary(res.raw, ckt.t_sw);
%
%   The function uses all saved data. Run LTspice with t_save at a whole number of
%   periods before t_stop. VTHSPLIT (default 2 V) is the gate-source voltage below
%   which reverse drain current counts as body-diode current.
%
%   Output fields
%     tStart, tEnd, nPeriods       saved window (s) and whole periods in it
%     IL1mean, IL1max, IL1min      load current (A)
%     IL1meanPerPeriod             mean load current of each period (A); a drift shows
%                                  that the circuit is not in steady state
%     Pin, Pout                    as the .meas lines in the schematic (W)
%     dev(k)                       one element per device with Name, P (W, includes
%                                  gate-drive power), VdsMax, VdsMin, VgsMax, VgsMin,
%                                  IdMax, IdMin, tDiode (s per period), Qdiode (C per
%                                  period), tRevChannel (s per period), VdsAtTurnOn and
%                                  IdAtTurnOn (vectors, one value per turn-on event),
%                                  IdAtTurnOff (vector)

if nargin < 3 || isempty(vthSplit), vthSplit = 2.0; end
nets = struct('Name', {'U5', 'U6', 'U7', 'U8'}, ...
              'D',  {'vdc', 'a', 'vdc', 'b'}, 'G', {'g5', 'g6', 'g7', 'g8'}, ...
              'S1', {'s5', 's6', 's7', 's8'}, 'S2', {'a', 'nbus', 'b', 'nbus'});

[il1, t] = ltTrace(raw, 'I(L1)');
V = @(n) ltTrace(raw, ['V(' n ')']);
S.tStart = t(1);
S.tEnd = t(end);
S.nPeriods = round((t(end) - t(1)) / tsw);
S.IL1mean = avgOf(t, il1, true(size(t)));
S.IL1max = max(il1);
S.IL1min = min(il1);
S.IL1meanPerPeriod = zeros(1, S.nPeriods);
for k = 1:S.nPeriods
    m = t >= t(1) + (k-1)*tsw & t <= t(1) + k*tsw;
    S.IL1meanPerPeriod(k) = avgOf(t, il1, m);
end
vab = V('a') - V('b');
S.Pin = avgOf(t, V('vdc') .* ltTrace(raw, 'I(R2)'), true(size(t)));
S.Pout = avgOf(t, -vab .* il1, true(size(t)));

for k = 1:numel(nets)
    n = nets(k);
    pin = {'D', 'G', 'S1', 'S2'};
    p = zeros(size(t));
    I = cell(1, 4);
    for j = 1:4
        I{j} = ltTrace(raw, sprintf('Ix(%s:%s)', n.Name, pin{j}));
        p = p + V(n.(pin{j})) .* I{j};
    end
    vds = V(n.D) - V(n.S2);
    vgs = V(n.G) - V(n.S1);
    id = I{1};
    diode = id < -0.05 & vgs < vthSplit;
    ch3 = id < -0.05 & vgs >= vthSplit;
    iOn = find(vgs(1:end-1) < vthSplit & vgs(2:end) >= vthSplit);
    iOff = find(vgs(1:end-1) >= vthSplit & vgs(2:end) < vthSplit);
    d = struct();
    d.Name = n.Name;
    d.P = avgOf(t, p, true(size(t)));
    d.VdsMax = max(vds);  d.VdsMin = min(vds);
    d.VgsMax = max(vgs);  d.VgsMin = min(vgs);
    d.IdMax = max(id);    d.IdMin = min(id);
    d.tDiode = trapz(t, double(diode)) / S.nPeriods;
    d.Qdiode = trapz(t, -id .* diode) / S.nPeriods;
    d.tRevChannel = trapz(t, double(ch3)) / S.nPeriods;
    d.VdsAtTurnOn = vds(iOn).';
    d.IdAtTurnOn = id(iOn).';
    d.IdAtTurnOff = id(iOff).';
    S.dev(k) = d;
end
end

function a = avgOf(t, x, m)
tm = t(m);
a = trapz(tm, x(m)) / (tm(end) - tm(1));
end
