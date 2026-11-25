function p = sicDeviceAtTemp(b, Tj_C)
%SICDEVICEATTEMP  VDMOS parameters at junction temperature Tj_C (degC).
%
%   p = sicDeviceAtTemp(sicBaseParams(), 125);
%   card = vdmosModelCard('SIC_DUT', p);
%
%   Temperature dependence is applied HERE, in MATLAB, and LTspice runs at
%   .temp 27 = Tnom so its built-in VDMOS temperature scaling is inactive. Reasons:
%     - each switch can sit at its own Tj (DUT hot, the other three cooler);
%     - the scaling laws are yours to choose: replace the simple forms below with
%       your thermo-electric model (keep the same output fields);
%     - LTspice's built-in VDMOS temperature forms were written for Si and do not
%       capture SiC channel behavior well.
%   Tj is constant within one transient run, consistent with the quasi-static
%   approach (simulate a few periods at an operating point, extract stresses).

kB = 8.617333262e-5;                 % eV/K
T  = Tj_C + 273.15;
T0 = b.T0_C + 273.15;
r  = T / T0;
dT = T - T0;

p = struct();
p.Vto       = b.Vto + b.dVto_dT * dT;
p.Kp        = b.Kp * r^b.Kp_Texp;
p.Lambda    = b.Lambda;
p.mtriode   = b.mtriode;
p.ksubthres = b.ksubthres * r;
p.Rd        = b.Rd * r^b.Rd_Texp;
p.Rs        = b.Rs * (1 + b.Rs_TC * dT);
p.Rg        = b.Rg * (1 + b.Rg_TC * dT);
Idss        = b.Idss * exp(-(b.Idss_Ea / kB) * (1/T - 1/T0));
p.Rds       = b.VdssRef / Idss;
p.Cgs       = b.Cgs;
p.Cgdmax    = b.Cgdmax;
p.Cgdmin    = b.Cgdmin;
p.a         = b.a;
p.Cjo       = b.Cjo;
p.m         = b.m;
p.Vj        = b.Vj;
% standard SPICE junction scaling: Is(T) = Is*(T/T0)^(Xti/N)*exp((T/T0-1)*Eg/(N*k*T))
p.Is        = b.Is * r^(b.Xti / b.N) * exp((r - 1) * b.Eg / (b.N * kB * T));
p.N         = b.N;
p.Rb        = b.Rb * r^b.Rb_Texp;
p.tt        = b.tt;
p.BV        = b.BV;
end
