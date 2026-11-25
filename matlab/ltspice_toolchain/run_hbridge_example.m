%% run_hbridge_example.m
% End-to-end check of the MATLAB <-> LTspice loop on the example H-bridge:
%   MATLAB params + temperature-scaled SiC models -> LTspice batch run ->
%   waveforms and .meas back in MATLAB -> DUT stress vector -> plots.
% Requires LTspice (Windows; LTspice 24 or XVII) and MATLAB R2019b or newer.
% Run section by section (Ctrl+Enter). Figures are reused, never duplicated.

thisDir = fileparts(mfilename('fullpath'));
if isempty(thisDir), thisDir = pwd; end
addpath(thisDir);

sim = LTspiceSim(fullfile(thisDir, 'hbridge_dut.cir'));
% For your own schematic drawn in the GUI:
%   sim = LTspiceSim('C:\path\to\my_hbridge.asc');
% If LTspice isn't found automatically:
%   sim.ExePath = 'C:\Users\<you>\AppData\Local\Programs\ADI\LTspice\LTspice.exe';

%% Circuit parameters  (names must match the {PARAMS} used in the netlist/schematic)
ckt = struct();
ckt.VBUS    = 600;        % V
ckt.FSW     = 100e3;      % Hz
ckt.DT      = 100e-9;     % s   dead time
ckt.PHI_B   = 180;        % deg leg-B phase (180 = full square wave)
ckt.VSEC    = 0;          % V   secondary square-wave amplitude (0 = plain RL load)
ckt.PHI_SEC = 0;          % deg secondary phase shift
ckt.TRS     = 50e-9;      % s   secondary edge time
ckt.LLOAD   = 100e-6;     % H
ckt.RLOAD   = 1;          % Ohm
ckt.VGS_ON  = 18;         % V
ckt.VGS_OFF = -4;         % V
ckt.TRG     = 20e-9;      % s   driver edge times
ckt.TFG     = 20e-9;
ckt.RGEXT   = 5;          % Ohm external gate resistor
ckt.LG      = 10e-9;      % H   DUT gate-loop inductance
ckt.LPWR    = 10e-9;      % H   power-loop inductance per rail
ckt.LCS     = 3e-9;       % H   common-source inductance (DUT)
ckt.CDC     = 50e-6;      % F
ckt.CDC_ESR = 5e-3;       % Ohm
ckt.CDC_ESL = 10e-9;      % H
ckt.CSW     = 30e-12;     % F   switch-node stray capacitance
ckt.NPER    = 60;         % periods simulated
ckt.NSAVE   = 4;          % periods saved (steady state)
ckt.TMAX    = 5e-9;       % s   max time step

%% Device models at their junction temperatures
base = sicBaseParams();   % PLACEHOLDER values -> replace with B1505A extraction
Tj.dut = 125;             % degC (from your thermo-electric model)
Tj.ref = 60;              % degC (the other three switches)
models = {vdmosModelCard('SIC_DUT', sicDeviceAtTemp(base, Tj.dut)), ...
          vdmosModelCard('SIC_REF', sicDeviceAtTemp(base, Tj.ref))};

%% Run LTspice
res = sim.run(ckt, 'Models', models);
disp('.meas results (LTspice):');
disp(res.meas);

%% DUT stress vector
cfg = struct('fsw', ckt.FSW, 'nPeriods', ckt.NSAVE, ...
             'vgsOn', ckt.VGS_ON, 'vgsOff', ckt.VGS_OFF);
S = dutStressVector(res.raw, cfg);
disp('DUT stress vector:');
disp(S);
if isfield(res.meas, 'P_DUT_AVG')
    fprintf('Cross-check: Ptot (MATLAB) = %.2f W, P_DUT_AVG (.meas) = %.2f W\n', ...
            S.Ptot, res.meas.P_DUT_AVG);
end

%% Waveforms: last two periods
[vd, t] = res.trace('V(d_dut)');
vs = res.trace('V(s_dut)');
vg = res.trace('V(g_dut)');
id = res.trace('I(V_SENSE_DUT)');
w  = t >= t(end) - 2/ckt.FSW;
tw = (t(w) - t(find(w, 1))) * 1e6;
vdsw = vd(w) - vs(w);

fig = reuseFigure('LTspice: DUT waveforms');
tl = tiledlayout(fig, 4, 1, 'TileSpacing', 'compact');
ax = gobjects(4, 1);
ax(1) = nexttile(tl); plot(ax(1), tw, vdsw);                 ylabel(ax(1), 'V_{DS} (V)');
ax(2) = nexttile(tl); plot(ax(2), tw, id(w));                ylabel(ax(2), 'I_D (A)');
ax(3) = nexttile(tl); plot(ax(3), tw, vg(w) - vs(w));        ylabel(ax(3), 'V_{GS} (V)');
ax(4) = nexttile(tl); plot(ax(4), tw, vdsw .* id(w) / 1e3);  ylabel(ax(4), 'p (kW)');
xlabel(ax(4), 't (\mus)');
set(ax, 'XGrid', 'on', 'YGrid', 'on');
linkaxes(ax, 'x');
title(tl, sprintf('DUT, T_j = %g ^{\\circ}C, P_{tot} = %.1f W', Tj.dut, S.Ptot));

%% Optional: sweep DUT junction temperature (each run gets its own files)
TjList = [25 75 125 175];
Ptot = nan(size(TjList)); Pcond = Ptot; Psw = Ptot;
for k = 1:numel(TjList)
    mk = {vdmosModelCard('SIC_DUT', sicDeviceAtTemp(base, TjList(k))), models{2}};
    r  = sim.run(ckt, 'Models', mk, 'Name', sprintf('tj%d', TjList(k)));
    s  = dutStressVector(r.raw, cfg);
    Ptot(k) = s.Ptot; Pcond(k) = s.Pcond; Psw(k) = s.Psw;
end
fig2 = reuseFigure('LTspice: DUT loss vs Tj');
ax2 = axes(fig2);
plot(ax2, TjList, Ptot, 'o-', TjList, Pcond, 's-', TjList, Psw, '^-');
legend(ax2, 'total', 'conduction (remainder)', 'switching windows', 'Location', 'northwest');
xlabel(ax2, 'DUT T_j (^{\circ}C)'); ylabel(ax2, 'DUT loss (W)'); grid(ax2, 'on');
