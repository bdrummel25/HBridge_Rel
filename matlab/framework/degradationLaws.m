function L = degradationLaws()
%DEGRADATIONLAWS  Degradation laws, end-of-life limits and step settings.
%
%   L = degradationLaws();
%
%   Constants revised on 2026-11-30 from docs/literature/checks.md. They remain
%   ASSUMPTIONS [A30 to A34 and A41 in docs/assumptions.md]. Each prefactor is
%   calibrated to one published end point, named in the comment beside it. Replace
%   the constants with fits to the B1505A readout history.
%
%   Time-driven mechanisms (pbti, nbti, off, hci, redg). Each has a damage state D
%   that grows as dD/dt = R, with
%       R = A * exp(-Ea/kB * (1/Tj - 1/T0)) * < driver(t) >
%   where < > is the time average over the saved periods and T0 = 300.15 K. The
%   parameter shift is D^(1/n), so the shift follows t^(1/n) at constant stress.
%
%   Cycle-driven mechanism (gsi, gate switching instability). Its state is the
%   shift itself, dV (V). At a constant gate condition it follows the stretched
%   exponential of Bonkoungou et al. (2026):
%       dV(N) = dVmax * (1 - exp(-(N/Nchar)^beta))
%   with N the number of bipolar gate cycles. When the gate condition changes, the
%   present dV maps to an equivalent cycle count on the new curve, as in that paper.
%   GSI has no temperature factor (Feil et al. 2024, Part I).
%
%   Mechanisms, drivers and the parameter each one moves
%     pbti  exp(gamma*Vgs) while Vgs > 0                       DVTO up    [A30]
%     nbti  exp(gamma*|Vgs|) while Vgs < 0                     DVTO down  [A31]
%     off   (Vds/Vref)^m while Vgs < Vth                       DVTO down  [A32]
%     hci   Vds*Id during overlap (W); OFF by default (A = 0)  KP0 down   [A33]
%     redg  |Id|^p during body-diode conduction, only above    RDRIFT up  [A34]
%           the onset current IdTh
%     gsi   gate cycles with min(Vgs) < Vcrit                   DVTO up    [A41]

L.kB = 8.617333262e-5;      % eV/K
L.T0 = 300.15;              % K

% [A30] Static PBTI. n = 10 (time exponent 0.1): published 0.03 to 0.17; 0.1 in
% Bonkoungou 2026. Ea = 0.1 eV: published 0.01 to 0.25 eV; 80 meV for the permanent
% part (Volosov 2024). gamma has no published value. A gives 0.25 V after 1000 h of
% DC stress at +20 V and 175 degC (vendor range 0.1 to 0.3 V; Gajewski 2021).
L.pbti = struct('A', 9.9e-15, 'Ea', 0.1, 'n', 10, 'gamma', 0.1);

% [A31] Static NBTI. Ea = 0.5 eV: published 0.23 to about 1.1 eV (unconfirmed). A
% gives 0.05 V after 1000 h of DC stress at -10 V and 150 degC (three-vendor study:
% below 50 mV for trench devices).
L.nbti = struct('A', 3.6e-23, 'Ea', 0.5, 'n', 10, 'gamma', 0.1);

% [A32] Off-state drain bias. Only the negative sign is supported. No published m,
% Ea or n. A gives -0.047 V after 1000 h at 800 V and 50 % off-time, the DRB result
% for 1.2 kV devices (Microelectron. Reliab. 2026). Ea = 0.1 eV: weak temperature
% dependence suggested for hole trapping.
L.off  = struct('A', 2.9e-20, 'Ea', 0.1, 'n', 10, 'Vref', 800, 'm', 3);

% [A33] Hot carriers. No SiC law exists, and turn-off is reported to cause little
% damage (JESTPE 2019). Off by default. The driver uses the pin current [A37].
L.hci  = struct('A', 0, 'Ea', 0.1, 'n', 2, 'VdsMin', 80, 'IdMin', 0.1);

% [A34] Bipolar degradation. Onset above about 1000 A/cm^2 in commercial MOSFET body
% diodes (Palanisamy 2021). With an assumed active area of 0.1 cm^2 (not in the
% datasheet), the onset current is about 100 A. Below it the rate is zero. Ea = 0.25
% eV applies to the glide velocity above onset. Saturation is not modelled.
L.redg = struct('A', 4.6e-9, 'Ea', 0.25, 'n', 1, 'p', 2, 'IdMin', 0.05, 'IdTh', 100);

% [A41] Gate switching instability. Onset Vcrit = -3 V (Feil 2024, trench devices).
% dVmax = kVmax * (Vcrit - min Vgs), which gives 0.05 V at -5 V and 0.175 V at -10 V
% (Bonkoungou 2026, planar device at +18 V, read from Fig. 6). Nchar and beta are
% assumed; they place most of the drift between 1e10 and 1e12 cycles. The data cover
% Vgs,on of +18 to +22 V only, not +10 V.
L.gsi  = struct('Vcrit', -3, 'kVmax', 0.025, 'Nchar', 3e11, 'beta', 0.8);

% End-of-life limits [A35]
L.eol.absDVTO   = 0.4;      % V      20 % of VTO0
L.eol.minKP0    = 0.8;      % -      20 % loss of channel mobility term
L.eol.maxRDRIFT = 0.016;    % Ohm    20 % of the 80 mOhm rating at +18 V
L.eol.maxTJ     = 200;      % degC   guard only; the test runs at the datasheet maximum of 175 degC [A35]

% Step control [A36]. Each step moves the fastest parameter by delta. dtMin stops
% the very short first steps of the n = 10 power laws.
L.step.delta = struct('pbti', 0.02, 'nbti', 0.02, 'off', 0.02, 'hci', 0.01, 'redg', 0.8e-3, ...
                      'gsi', 0.005);
L.step.dtMin = 1 * 3600;    % s
L.step.dtMax = 1000 * 3600; % s
end
