function agingExport(outDir, hist, dev, ckt, L)
%AGINGEXPORT  Save the data of an aging run in its results folder.
%
%   agingExport(outDir, hist, dev, ckt, L)
%
%   Writes these files into outDir:
%     aging.mat              hist, dev, ckt, L
%     devices.csv            time and, for each device, TJ, Tref, P, DVTO, the four
%                            DVTO contributions, DNT (cm^-2), KP0 and RDRIFT
%     passives.csv           time and every passive-part quantity (hbridgePassives)
%     operating_point.inc    the include-file parameters of the first step (t = 0)

if ~isfolder(outDir), mkdir(outDir); end
save(fullfile(outDir, 'aging.mat'), 'hist', 'dev', 'ckt', 'L');
A = agingData(hist, L);

% devices.csv
hdr = {'hours'};
M = A.hours;
for j = 1:numel(A.names)
    n = A.names{j};
    cols = {A.TJ(:, j), A.Tref(:, j), A.P(:, j), A.DVTO(:, j), A.mech.PBTI(:, j), ...
            A.mech.NBTI(:, j), A.mech.Off(:, j), A.mech.GSI(:, j), 1e-4 * A.DNT(:, j), A.KP0(:, j), A.RDRIFT(:, j)};
    hdr = [hdr, strcat({'TJ_degC_', 'Tref_degC_', 'P_W_', 'DVTO_V_', 'PBTI_V_', 'NBTI_V_', ...
                        'Off_V_', 'GSI_V_', 'DNT_cm2_', 'KP0_', 'RDRIFT_Ohm_'}, n)]; %#ok<AGROW>
    M = [M, cols{:}]; %#ok<AGROW>
end
writeCsv(fullfile(outDir, 'devices.csv'), hdr, M);

% passives.csv
if ~isempty(A.pas)
    hdr = [{'hours'}, arrayfun(@(p) sprintf('%s_%s_%s', p.Part, p.Qty, strrep(p.Unit, '/', 'per')), ...
                               A.pas, 'UniformOutput', false)];
    writeCsv(fullfile(outDir, 'passives.csv'), hdr, [A.hours, [A.pas.v]]);
end

% operating point at t = 0
fid = fopen(fullfile(outDir, 'operating_point.inc'), 'w');
fprintf(fid, '%s', ltBuildInclude(hbridgeParams(ckt, hist(1).dev)));
fclose(fid);
end

function writeCsv(file, hdr, M)
fid = fopen(file, 'w');
if fid < 0, error('agingExport:open', 'Cannot write %s', file); end
fprintf(fid, '%s\n', strjoin(hdr, ','));
fmt = [strjoin(repmat({'%.10g'}, 1, size(M, 2)), ','), '\n'];
fprintf(fid, fmt, M.');
fclose(fid);
end
