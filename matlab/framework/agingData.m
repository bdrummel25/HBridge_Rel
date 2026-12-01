function A = agingData(hist, L)
%AGINGDATA  Arrange the history of agingRun as matrices for figures and CSV files.
%
%   A = agingData(hist, degradationLaws());
%
%   Fields (nT time points, nD devices)
%     hours        nT x 1 time (h)
%     names        1 x nD device names
%     TJ, P, Tref, DVTO, DNT, KP0, RDRIFT    nT x nD (DNT in m^-2)
%     mech         struct with fields PBTI, NBTI, Off, GSI: nT x nD contribution of
%                  each mechanism to DVTO (V), with its sign. Their sum is DVTO.
%     mechNames    {'PBTI', 'NBTI', 'Off', 'GSI'}
%     pas          struct array, one element per passive quantity, with fields
%                  Part, Qty, Unit, v (nT x 1) and noise (period-to-period spread
%                  at t = 0, same unit). Empty if hist has no passive data.

nT = numel(hist);
D = reshape([hist.dev], [], nT).';                 % nT x nD struct array
A.hours = [hist.hours].';
A.names = {D(1, :).Name};
f = {'TJ', 'Tref', 'DVTO', 'DNT', 'KP0', 'RDRIFT'};
for k = 1:numel(f)
    A.(f{k}) = reshape([D.(f{k})], size(D));
end
A.P = reshape([hist.P], [], nT).';

A.mechNames = {'PBTI', 'NBTI', 'Off', 'GSI'};
dm = reshape([D.D], size(D));                      % damage states
A.mech.PBTI = lawShift(reshape([dm.pbti], size(D)), L.pbti);
A.mech.NBTI = -lawShift(reshape([dm.nbti], size(D)), L.nbti);
A.mech.Off  = -lawShift(reshape([dm.off], size(D)), L.off);
A.mech.GSI  = reshape([dm.gsi], size(D));

A.pas = struct('Part', {}, 'Qty', {}, 'Unit', {}, 'v', {}, 'noise', {});
if ~isfield(hist, 'passive') || isempty(hist(1).passive), return; end
Q = reshape([hist.passive], numel(hist(1).passive), []).';   % nT x nParts
qty  = {'Ipk', 'Irms', 'Iavg', 'Vpk', 'Pavg', 'dvdt1090'};
unit = {'A',   'A',    'A',    'V',   'W',    'V/ns'};
for j = 1:size(Q, 2)
    for m = 1:numel(qty)
        if isfield(Q(1, j), qty{m}) && ~isnan(Q(1, j).(qty{m}))
            nz = NaN;
            if isfield(Q(1, j), 'Noise'), nz = Q(1, j).Noise.(qty{m}); end
            A.pas(end+1) = struct('Part', Q(1, j).Name, 'Qty', qty{m}, 'Unit', unit{m}, ...
                                  'v', [Q(:, j).(qty{m})].', 'noise', nz); %#ok<AGROW>
        end
    end
end
end
