function L = degradationLaws()
%DEGRADATIONLAWS  Placeholder degradation laws, end-of-life limits and step settings.
%
%   L = degradationLaws();
%
%   ALL CONSTANTS HERE ARE ASSUMPTIONS [A30 to A39 in docs/assumptions.md]. The
%   prefactors are set so that the hot device reaches end of life in a few thousand
%   hours at the assumed operating point. They have no physical source. Replace them
%   with fits to the B1505A readout history.
%
%   Each mechanism j has a damage state D_j that grows as dD_j/dt = R_j, with
%       R_j = A_j * exp(-Ea_j/kB * (1/Tj - 1/T0)) * < driver_j(t) >
%   where < > is the time average over the saved periods and T0 = 300.15 K, so A_j is
%   the rate at 27 degC for a driver average of 1. The parameter shift is
%   D_j^(1/n_j), which gives a power law in time at constant stress (n = 1 is linear).
%
%   Mechanisms, drivers and the parameter each one moves
%     pbti  positive gate bias:   exp(gamma*Vgs) while Vgs > 0        DVTO up      [A30]
%     nbti  negative gate bias:   exp(gamma*|Vgs|) while Vgs < 0      DVTO down    [A31]
%     off   off-state drain bias: (Vds/Vref)^m while Vgs < Vth, Vds>0  DVTO down    [A32]
%     hci   hot carriers:         Vds*Id during overlap (W)           KP0 down     [A33]
%     redg  bipolar degradation:  |Id|^p during body-diode conduction RDRIFT up    [A34]

L.kB = 8.617333262e-5;      % eV/K
L.T0 = 300.15;              % K

L.pbti = struct('A', 6.9e-9,  'Ea', 0.5,  'n', 3, 'gamma', 0.1);
L.nbti = struct('A', 1.6e-10, 'Ea', 0.5,  'n', 3, 'gamma', 0.1);
L.off  = struct('A', 3.5e-11, 'Ea', 0.7,  'n', 3, 'Vref', 800, 'm', 3);
L.hci  = struct('A', 8.2e-10, 'Ea', 0.1,  'n', 2, 'VdsMin', 80, 'IdMin', 0.1);
L.redg = struct('A', 4.6e-9,  'Ea', 0.25, 'n', 1, 'p', 2, 'IdMin', 0.05);

% End-of-life limits [A35]
L.eol.absDVTO   = 0.4;      % V      20 % of VTO0
L.eol.minKP0    = 0.8;      % -      20 % loss of channel mobility term
L.eol.maxRDRIFT = 0.016;    % Ohm    20 % of the 80 mOhm rating
L.eol.maxTJ     = 175;      % degC   rated maximum junction temperature

% Step control [A36]
L.step.delta = struct('pbti', 0.02, 'nbti', 0.02, 'off', 0.02, 'hci', 0.01, 'redg', 0.8e-3);
L.step.dtMax = 1000 * 3600; % s
end
