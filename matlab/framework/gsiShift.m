function out = gsiShift(mode, x, Vmax, G)
%GSISHIFT  Stretched-exponential GSI curve and its inverse.
%   dV = gsiShift('dv', N, Vmax, G)   shift after N cycles
%   N  = gsiShift('n', dV, Vmax, G)   equivalent cycles for a shift dV (Inf at or
%                                     above saturation)
%   G is degradationLaws().gsi.
switch mode
    case 'dv'
        out = Vmax * (1 - exp(-(max(x, 0) / G.Nchar)^G.beta));
    case 'n'
        if Vmax <= 0 || x >= Vmax
            out = Inf;
        else
            out = G.Nchar * (-log(1 - max(x, 0) / Vmax))^(1 / G.beta);
        end
end
end
