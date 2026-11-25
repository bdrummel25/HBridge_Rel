function S = dutStressVector(raw, cfg, step)
%DUTSTRESSVECTOR  Reduce simulated DUT waveforms to a per-operating-point stress vector.
%
%   S = dutStressVector(res.raw, cfg)          % cfg.fsw is required
%   S = dutStressVector(res.raw, cfg, k)       % step k of a .step run
%
%   Uses the last cfg.nPeriods whole switching periods in the saved data, resampled
%   onto a uniform grid. This is the bridge between the microsecond SPICE timescale
%   and the hours-scale degradation models: run SPICE at an operating point, compute
%   S, and drive the degradation laws with S.
%
%   cfg fields (defaults)
%     fsw        switching frequency, Hz (required)
%     nPeriods   periods to analyze (Inf = all whole periods saved)
%     nodeD, nodeS, nodeG  DUT drain/source/gate nodes ('d_dut','s_dut','g_dut')
%     iD         drain current trace ('I(V_sense_dut)'), positive into the drain
%     vgsOn, vgsOff  nominal gate levels (V); enable overshoot outputs and set the
%                gate-event threshold to their midpoint (else midpoint of min/max)
%     vthDiode   Vgs below which 3rd-quadrant current is counted as body-diode
%                conduction (default: the gate-event threshold)
%     dtRes      resampling step, s (0.5e-9)
%     preWin     switching-energy window before the gate edge, s (10e-9)
%     swWin      switching-energy window after the gate edge, s (100e-9)
%
%   Outputs (per DUT, SI units)
%     Ptot, Psw, Pcond   average total / switching / remainder loss (W)
%     Eon, Eoff          mean energy per turn-on / turn-off window (J)
%     VdsAtTurnOn        mean Vds at the gate turn-on edge (ZVS check: ~ -Vf means ZVS)
%     IdAtTurnOff        mean Id at the gate turn-off edge (A)
%     Pdiode             loss during body-diode conduction (W)
%     QdiodePerPeriod    charge through the body diode per period (C)
%     Q3rdChPerPeriod    reverse charge through the channel (gate on) per period (C)
%     tDiodePerPeriod    body-diode conduction time per period (s)
%     VdsMax, VdsMin, VgsMax, VgsMin, VgsOvershoot, VgsUndershoot (V)
%     dVdsdtMax, dVdsdtMin (V/s), dIddtMaxAbs (A/s)
%     IdRMS, IdMax, IdMin (A), gateOnFraction, nPeriods, nTurnOn, nTurnOff

if nargin < 3 || isempty(step), step = 1; end
if ~isfield(cfg, 'fsw'), error('dutStressVector:cfg', 'cfg.fsw is required.'); end
def = struct('nPeriods', Inf, 'nodeD', 'd_dut', 'nodeS', 's_dut', 'nodeG', 'g_dut', ...
             'iD', 'I(V_sense_dut)', 'vgsOn', NaN, 'vgsOff', NaN, 'vthDiode', NaN, ...
             'dtRes', 0.5e-9, 'preWin', 10e-9, 'swWin', 100e-9);
fn = fieldnames(def);
for k = 1:numel(fn)
    if ~isfield(cfg, fn{k}), cfg.(fn{k}) = def.(fn{k}); end
end

[vd, t] = ltTrace(raw, cfg.nodeD, step);
vs = ltTrace(raw, cfg.nodeS, step);
vg = ltTrace(raw, cfg.nodeG, step);
id = ltTrace(raw, cfg.iD, step);
[t, iu] = unique(t);
vds = vd(iu) - vs(iu);
vgs = vg(iu) - vs(iu);
id  = id(iu);

% ---- analysis window: last nP whole periods, uniform grid ----
T = 1 / cfg.fsw;
nAvail = floor((t(end) - t(1)) / T * (1 + 1e-9));
nP = min(cfg.nPeriods, nAvail);
if nP < 1
    error('dutStressVector:short', 'Less than one switching period of saved data.');
end
dt = cfg.dtRes;
tu = (t(end) - nP*T : dt : t(end)).';
tu(tu < t(1)) = t(1);
vdsu = interp1(t, vds, tu, 'linear');
vgsu = interp1(t, vgs, tu, 'linear');
idu  = interp1(t, id,  tu, 'linear');
p    = vdsu .* idu;
span = tu(end) - tu(1);
N    = numel(tu);

% ---- gate events ----
if ~isnan(cfg.vgsOn) && ~isnan(cfg.vgsOff)
    vMid = (cfg.vgsOn + cfg.vgsOff) / 2;
else
    vMid = (max(vgsu) + min(vgsu)) / 2;
end
if isnan(cfg.vthDiode), cfg.vthDiode = vMid; end
on   = vgsu > vMid;
iOn  = find(~on(1:end-1) &  on(2:end)) + 1;
iOff = find( on(1:end-1) & ~on(2:end)) + 1;

np = round(cfg.preWin / dt);
nw = round(cfg.swWin / dt);
inWin = @(ix) ix(ix - np >= 1 & ix + nw <= N);     % events whose window fits entirely
winE = @(k) trapz(tu(k-np:k+nw), p(k-np:k+nw));
iOnF  = inWin(iOn);
iOffF = inWin(iOff);
EonAll  = arrayfun(winE, iOnF);
EoffAll = arrayfun(winE, iOffF);

% ---- assemble ----
S = struct();
S.Ptot  = trapz(tu, p) / span;
S.Eon   = mean(EonAll);
S.Eoff  = mean(EoffAll);
S.Psw   = (sum([S.Eon, S.Eoff], 'omitnan')) * cfg.fsw;   % one on + one off per period
S.Pcond = S.Ptot - S.Psw;
S.VdsAtTurnOn = mean(vdsu(iOn));
S.IdAtTurnOff = mean(idu(iOff));

neg   = idu < 0;
diode = neg & (vgsu < cfg.vthDiode);
ch3   = neg & ~diode;
S.Pdiode          = trapz(tu, p .* diode) / span;
S.QdiodePerPeriod = trapz(tu, -idu .* diode) / nP;
S.Q3rdChPerPeriod = trapz(tu, -idu .* ch3) / nP;
S.tDiodePerPeriod = trapz(tu, double(diode)) / nP;

S.VdsMax = max(vdsu);
S.VdsMin = min(vdsu);
S.VgsMax = max(vgsu);
S.VgsMin = min(vgsu);
S.VgsOvershoot  = S.VgsMax - cfg.vgsOn;     % NaN if vgsOn not given
S.VgsUndershoot = cfg.vgsOff - S.VgsMin;
dvdt = gradient(vdsu, dt);
S.dVdsdtMax   = max(dvdt);
S.dVdsdtMin   = min(dvdt);
S.dIddtMaxAbs = max(abs(gradient(idu, dt)));
S.IdRMS = sqrt(trapz(tu, idu.^2) / span);
S.IdMax = max(idu);
S.IdMin = min(idu);
S.gateOnFraction = mean(on);
S.nPeriods = nP;
S.nTurnOn  = numel(iOn);
S.nTurnOff = numel(iOff);
end
