function [y, x] = ltTrace(raw, name, step)
%LTTRACE  One trace from a readLTspiceRaw struct, by name (case-insensitive).
%
%   [y, t] = ltTrace(raw, 'V(d_dut)')        % first (or only) step
%   [y, t] = ltTrace(raw, 'd_dut', 3)        % bare node name -> V(d_dut), step 3
%   [y, t] = ltTrace(raw, 'I(V_sense_dut)')
%
%   x is the axis (time, frequency or sweep value); empty for .op data.

if isempty(raw)
    error('ltTrace:noData', 'No waveform data (the run produced no .raw file).');
end
if nargin < 3 || isempty(step), step = 1; end
if step < 1 || step > raw.nSteps
    error('ltTrace:step', 'Step %d requested; raw file has %d step(s).', step, raw.nSteps);
end

idx = find(strcmpi(raw.varNames, name), 1);
if isempty(idx)
    idx = find(strcmpi(raw.varNames, sprintf('V(%s)', name)), 1);
end
if isempty(idx)
    error('ltTrace:notFound', 'Trace "%s" is not in the raw file. Available: %s', ...
        name, strjoin(raw.varNames, ', '));
end

r = raw.stepIdx(step, 1):raw.stepIdx(step, 2);
y = raw.data(r, idx);
if raw.hasAxis
    x = raw.axis(r);
else
    x = [];
end
end
