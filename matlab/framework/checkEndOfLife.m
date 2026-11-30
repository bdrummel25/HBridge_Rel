function msg = checkEndOfLife(dev, L)
%CHECKENDOFLIFE  Names of the end-of-life limits that each device has reached [A35].
%   msg is a cellstr; empty means no device has reached a limit.
msg = {};
for k = 1:numel(dev)
    d = dev(k);
    if abs(d.DVTO) >= L.eol.absDVTO, msg{end+1} = sprintf('%s |DVTO| = %.3f V', d.Name, abs(d.DVTO)); end %#ok<AGROW>
    if d.KP0 <= L.eol.minKP0, msg{end+1} = sprintf('%s KP0 = %.3f', d.Name, d.KP0); end %#ok<AGROW>
    if d.RDRIFT >= L.eol.maxRDRIFT, msg{end+1} = sprintf('%s RDRIFT = %.1f mOhm', d.Name, 1e3*d.RDRIFT); end %#ok<AGROW>
    if d.TJ >= L.eol.maxTJ, msg{end+1} = sprintf('%s TJ = %.1f degC', d.Name, d.TJ); end %#ok<AGROW>
end
end
