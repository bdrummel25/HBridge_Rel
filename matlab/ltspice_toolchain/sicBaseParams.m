function b = sicBaseParams()
%SICBASEPARAMS  PLACEHOLDER parameter set for a generic 1.2 kV, ~80 mOhm-class SiC MOSFET.
%
%   Not a specific part. These numbers only make the example run with plausible
%   waveforms. Replace them with values extracted from your B1505A data (and update
%   them after each readout). sicDeviceAtTemp maps this set to a VDMOS model card at
%   a given junction temperature.
%
%   Mapping to the parameters you track
%     Vth            -> Vto (+ ksubthres for the subthreshold region)
%     peak gm        -> Kp, mtriode, Rs (source degeneration caps gm)
%     Rds,on         -> Kp, Vto (channel) + Rd (drift/substrate) + Rs
%     off-state Idss -> Rds (linear shunt = VdssRef/Idss; crude, mainly a bookkeeping hook)
%     body diode Vf  -> Is, N, Rb
%   Note: VDMOS Vto is a model threshold, not the Vth at a current criterion that the
%   B1505A reports; fit Vto/Kp/ksubthres to the measured transfer curve rather than
%   copying Vth across.

b.T0_C      = 25;        % degC   reference temperature of every value below

% --- channel ---
b.Vto       = 2.8;       % V
b.dVto_dT   = -6e-3;     % V/K
b.Kp        = 2.0;       % A/V^2
b.Kp_Texp   = 0;         % Kp ~ (T/T0)^Kp_Texp. SiC channel mobility is interface-limited and
                         % often rises with T; fit the sign and size from data.
b.Lambda    = 5e-3;      % 1/V
b.mtriode   = 1.0;
b.ksubthres = 0.12;      % V      subthreshold slope parameter at T0 (scaled ~T)

% --- resistances ---
b.Rd        = 40e-3;     % Ohm    drift + substrate
b.Rd_Texp   = 2.4;       %        Rd ~ (T/T0)^Rd_Texp
b.Rs        = 5e-3;      % Ohm    source metallization + bond wires
b.Rs_TC     = 3.9e-3;    % 1/K    linear TC
b.Rg        = 6;         % Ohm    internal gate resistance
b.Rg_TC     = 0;         % 1/K

% --- off-state leakage (as a shunt resistance) ---
b.Idss      = 1e-6;      % A      at VdssRef and T0
b.VdssRef   = 1200;      % V
b.Idss_Ea   = 0.3;       % eV     Arrhenius activation of Idss

% --- capacitances ---
b.Cgs       = 1.2e-9;    % F
b.Cgdmax    = 0.4e-9;    % F
b.Cgdmin    = 6e-12;     % F
b.a         = 0.5;       %        VDMOS Cgd shape parameter
b.Cjo       = 1.0e-9;    % F      drain-source (body diode) junction capacitance at 0 V
b.m         = 0.5;
b.Vj        = 2.5;       % V

% --- body diode ---
b.Is        = 1.6e-33;   % A      at T0  (with N = 1.5: ~3.0 V junction drop at 10 A)
b.N         = 1.5;
b.Eg        = 3.26;      % eV     used only for the Is(T) scaling in MATLAB
b.Xti       = 3;
b.Rb        = 80e-3;     % Ohm    diode series resistance
b.Rb_Texp   = 1;         %        Rb ~ (T/T0)^Rb_Texp
b.tt        = 10e-9;     % s      transit time (sets Qrr)
b.BV        = 1500;      % V
end
