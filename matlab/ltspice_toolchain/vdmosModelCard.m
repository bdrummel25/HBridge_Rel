function card = vdmosModelCard(name, p)
%VDMOSMODELCARD  LTspice ".model NAME VDMOS(...)" text from a parameter struct.
%
%   card = vdmosModelCard('SIC_DUT', sicDeviceAtTemp(sicBaseParams(), 125));
%
%   Every numeric field of P becomes NAME=value; field names must be valid VDMOS
%   parameter names. Long cards are split over '+' continuation lines.

fn = fieldnames(p);
keep = cellfun(@(f) isnumeric(p.(f)) && isscalar(p.(f)), fn);
fn = fn(keep);
parts = cellfun(@(f) sprintf('%s=%.10g', f, p.(f)), fn, 'UniformOutput', false);
lines = {sprintf('.model %s VDMOS(', name)};
for i = 1:6:numel(parts)
    lines{end+1} = ['+ ' strjoin(parts(i:min(i+5, end)).', ' ')]; %#ok<AGROW>
end
lines{end+1} = '+ )';
card = strjoin(lines, newline);
end
