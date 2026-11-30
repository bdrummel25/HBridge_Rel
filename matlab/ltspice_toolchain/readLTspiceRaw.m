function raw = readLTspiceRaw(rawFile)
%READLTSPICERAW  Read an LTspice .raw waveform file (binary or ASCII).
%
%   raw = readLTspiceRaw('circuit.raw')
%
%   Fields
%     .title .date .plotname .flags .command   header information
%     .varNames  {1 x nVars} names as LTspice writes them, e.g. 'time', 'V(d_dut)',
%                'I(V_sense_dut)'. Use ltTrace for case-insensitive lookup.
%     .varTypes  {1 x nVars} 'time', 'voltage', 'device_current', ...
%     .hasAxis   false for .op / .tf data (no time/frequency axis)
%     .axis      nPoints x 1 time (s), frequency (Hz) or sweep value
%     .data      nPoints x nVars (column 1 is the axis); complex for AC data
%     .nPoints   total points over all steps
%     .offset    value of the header 'Offset' line (s); already added to the time axis
%     .stepIdx   nSteps x 2 [first last] row of each .step run
%     .nSteps
%
%   Handles: UTF-16LE (LTspice XVII / 24) and 8-bit headers; normal and
%   FastAccess layouts; real (time double + float32 traces), all-double
%   (.options numdgt>6) and complex (AC) data; ASCII 'Values:' files; the negative
%   time values LTspice writes with waveform compression; stepped runs.
%   Only the first plot in the file is read.

fid = fopen(rawFile, 'r');
if fid < 0, error('readLTspiceRaw:open', 'Cannot open %s', rawFile); end
b = fread(fid, Inf, '*uint8').';
fclose(fid);
if isempty(b), error('readLTspiceRaw:empty', 'Empty raw file: %s', rawFile); end

% ---------- encoding ----------
if numel(b) >= 2 && b(1) == 255 && b(2) == 254
    isU16 = true;  b0 = 3;
elseif numel(b) >= 2 && b(2) == 0
    isU16 = true;  b0 = 1;
else
    isU16 = false; b0 = 1;
end
if isU16
    enc  = @(s) char(reshape([double(s); zeros(1, numel(s))], 1, []));
    unit = 2;
else
    enc  = @(s) s;
    unit = 1;
end
cb = char(b);

% ---------- locate data marker ----------
iB = strfind(cb, enc('Binary:'));
iV = strfind(cb, enc('Values:'));
if ~isempty(iB) && (isempty(iV) || iB(1) < iV(1))
    isBinary = true;  iM = iB(1); mLen = numel(enc('Binary:'));
elseif ~isempty(iV)
    isBinary = false; iM = iV(1); mLen = numel(enc('Values:'));
else
    error('readLTspiceRaw:format', 'No "Binary:" or "Values:" marker found in %s', rawFile);
end

hdrBytes = b(b0:iM-1);
if isU16
    hdr = native2unicode(hdrBytes, 'UTF-16LE');
else
    hdr = native2unicode(hdrBytes, 'ISO-8859-1');
end

p = iM + mLen;                              % first byte after the marker
if p <= numel(b) && b(p) == 13, p = p + unit; end   % skip exactly one line break
if p <= numel(b) && b(p) == 10, p = p + unit; end

% ---------- header ----------
hdr = strrep(hdr, char(13), '');
hl  = strsplit(hdr, char(10));
raw = struct('title', '', 'date', '', 'plotname', '', 'flags', '', 'command', '', ...
             'varNames', {{}}, 'varTypes', {{}}, 'hasAxis', true, 'axis', [], ...
             'data', [], 'nPoints', 0, 'stepIdx', zeros(0, 2), 'nSteps', 0, 'file', rawFile);
nVars = NaN; nPts = NaN; iVarHdr = numel(hl) + 1; tOffset = 0;
for i = 1:numel(hl)
    ln = hl{i};
    if startsWith(strtrim(ln), 'Variables:')
        iVarHdr = i;
        break
    end
    kv = regexp(ln, '^([^:]+):\s*(.*)$', 'tokens', 'once');
    if isempty(kv), continue; end
    switch lower(strtrim(kv{1}))
        case 'title',         raw.title    = kv{2};
        case 'date',          raw.date     = kv{2};
        case 'plotname',      raw.plotname = kv{2};
        case 'flags',         raw.flags    = kv{2};
        case 'command',       raw.command  = kv{2};
        case 'no. variables', nVars = str2double(kv{2});
        case 'no. points',    nPts  = str2double(kv{2});
        case 'offset',        tOffset = str2double(kv{2});   % start time of saved data (.tran Tstart)
    end
end
if isnan(nVars) || isnan(nPts)
    error('readLTspiceRaw:format', 'Header lacks "No. Variables"/"No. Points": %s', rawFile);
end
names = cell(1, nVars); types = cell(1, nVars); nFound = 0;
for i = iVarHdr+1:numel(hl)
    ln = strtrim(hl{i});
    if isempty(ln), continue; end
    f = regexp(ln, '\s+', 'split');
    if numel(f) < 2 || isnan(str2double(f{1})), continue; end
    nFound = nFound + 1;
    if nFound > nVars, break; end
    names{nFound} = f{2};
    if numel(f) >= 3, types{nFound} = f{3}; else, types{nFound} = ''; end
end
if nFound < nVars
    error('readLTspiceRaw:format', 'Expected %d variables, found %d in %s', nVars, nFound, rawFile);
end
raw.varNames = names;
raw.varTypes = types;

flags     = lower(raw.flags);
isComplex = contains(flags, 'complex');
isDouble  = contains(flags, 'double');
isFast    = contains(flags, 'fastaccess');
pn        = lower(raw.plotname);
hasAxis   = ~(contains(pn, 'operating point') || contains(pn, 'transfer function') || ...
              contains(pn, 'integrated noise'));
raw.hasAxis = hasAxis;

% ---------- data ----------
if isBinary
    if isComplex
        bpv = 16 * ones(1, nVars);
    elseif isDouble
        bpv = 8 * ones(1, nVars);
    else
        bpv = 4 * ones(1, nVars);
        if hasAxis, bpv(1) = 8; end
    end
    bpp = sum(bpv);
    d = b(p:end);
    nAvail = floor(numel(d) / bpp);
    if nAvail < nPts
        warning('readLTspiceRaw:truncated', ...
            'Header says %d points but only %d are present (run aborted?). Reading %d.', ...
            nPts, nAvail, nAvail);
        nPts = nAvail;
    end
    d = d(1:bpp*nPts);
    if isComplex
        data = complex(zeros(nPts, nVars));
    else
        data = zeros(nPts, nVars);
    end
    if ~isFast
        M = reshape(d, bpp, nPts);
        off = 0;
        for v = 1:nVars
            rows = off + (1:bpv(v));
            off  = off + bpv(v);
            data(:, v) = decodeCol(reshape(M(rows, :), [], 1), bpv(v));
        end
    else
        off = 0;
        for v = 1:nVars
            nb  = bpv(v) * nPts;
            data(:, v) = decodeCol(d(off+1:off+nb).', bpv(v));
            off = off + nb;
        end
    end
else
    if isU16
        txt = native2unicode(b(p:end), 'UTF-16LE');
    else
        txt = native2unicode(b(p:end), 'ISO-8859-1');
    end
    tok = regexp(txt, '\S+', 'match');
    per = nVars + 1;                         % point index + values
    nAvail = floor(numel(tok) / per);
    nPts = min(nPts, nAvail);
    tok = reshape(tok(1:per*nPts), per, nPts);
    if isComplex
        data = complex(zeros(nPts, nVars));
        for v = 1:nVars
            ri = regexp(tok(v+1, :), ',', 'split');
            data(:, v) = cellfun(@(c) complex(str2double(c{1}), str2double(c{end})), ri).';
        end
    else
        data = str2double(tok(2:end, :)).';
    end
end

if hasAxis
    if isComplex
        data(:, 1) = real(data(:, 1));
    elseif strcmpi(names{1}, 'time')
        data(:, 1) = abs(data(:, 1));   % LTspice flags some compressed points with a negative time
        if ~isnan(tOffset), data(:, 1) = data(:, 1) + tOffset; end   % LTspice 26 stores time relative to Offset
    end
end

raw.data    = data;
raw.nPoints = nPts;
raw.offset  = tOffset;
if hasAxis, raw.axis = real(data(:, 1)); end

% ---------- steps ----------
if nPts == 0
    raw.stepIdx = zeros(0, 2);
elseif hasAxis && contains(flags, 'stepped') && nPts > 1
    ax = raw.axis;
    s = [1; find(diff(ax) < 0) + 1];         % axis restarts at each new step
    if numel(s) > nPts / 2                   % descending sweep: fall back to first value
        s = find(ax == ax(1));
        s = s([true; diff(s) > 1]);
    end
    raw.stepIdx = [s, [s(2:end) - 1; nPts]];
else
    raw.stepIdx = [1, nPts];
end
raw.nSteps = size(raw.stepIdx, 1);
end

function x = decodeCol(col, nb)
switch nb
    case 4
        x = double(typecast(col, 'single'));
    case 8
        x = typecast(col, 'double');
    case 16
        y = typecast(col, 'double');
        x = complex(y(1:2:end), y(2:2:end));
end
end
