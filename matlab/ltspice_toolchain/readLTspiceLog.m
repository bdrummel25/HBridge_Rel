function lg = readLTspiceLog(logFile, netText)
%READLTSPICELOG  Parse an LTspice .log: .meas results, .step values, warnings, errors.
%
%   lg = readLTspiceLog('circuit.log')
%   lg = readLTspiceLog('circuit.log', netlistText)   % recommended (LTspiceSim does this)
%
%   Passing the netlist text lets the parser know which lines are .meas results and
%   which measurements are WHEN-type (whose value is the time printed after "AT").
%
%   Fields
%     .meas       struct, one field per measurement: scalar, or 1 x nSteps vector
%                 when the netlist uses .step (NaN where a step failed)
%     .measText   the raw text LTspice printed for each measurement
%     .failed     names of measurements LTspice reported as FAIL'ed
%     .steps      struct array of .step parameter values (empty if not stepped)
%     .nSteps
%     .warnings   cellstr of warning-like log lines
%     .errors     cellstr of fatal-looking log lines
%     .completed  true if the log reports a total elapsed time
%     .opFound    false if LTspice reports that no method found the operating point
%     .opNote     the log line that names the method that found the operating point
%     .opWarnings convergence messages of the operating-point search when the search
%                 succeeded (these are not repeated in .warnings)
%     .text       full log text

if nargin < 2, netText = ''; end
fid = fopen(logFile, 'r');
if fid < 0, error('readLTspiceLog:open', 'Cannot open %s', logFile); end
b = fread(fid, Inf, '*uint8').';
fclose(fid);
txt = decodeBytes(b);
txt = strrep(txt, char(13), '');
L = strsplit(txt, char(10));

lg = struct('meas', struct(), 'measText', struct(), 'failed', {{}}, 'steps', [], ...
            'nSteps', 1, 'warnings', {{}}, 'errors', {{}}, 'completed', false, ...
            'opFound', true, 'opNote', '', 'opWarnings', {{}}, 'text', txt);

[defNames, defWhen] = measDefs(netText);
haveDefs = ~isempty(defNames);

% ---------- .step values ----------
stepCell = {};
for k = 1:numel(L)
    tok = regexp(L{k}, '^\s*\.step\s+(.*)$', 'tokens', 'once', 'ignorecase');
    if isempty(tok), continue; end
    pr = regexp(tok{1}, '([A-Za-z_]\w*)\s*=\s*(\S+)', 'tokens');
    st = struct();
    for j = 1:numel(pr)
        v = str2double(pr{j}{2});
        if isnan(v), v = pr{j}{2}; end
        st.(matlab.lang.makeValidName(pr{j}{1})) = v;
    end
    stepCell{end+1} = st; %#ok<AGROW>
end
if ~isempty(stepCell)
    try
        lg.steps = [stepCell{:}];
    catch
        lg.steps = stepCell;
    end
    lg.nSteps = numel(stepCell);
end

% ---------- measurements ----------
numPat = '([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)';
k = 1;
while k <= numel(L)
    ln = L{k};

    % stepped: "Measurement: name" + header row + one row per step
    tok = regexp(ln, '^\s*Measurement:\s*(\S+)\s*$', 'tokens', 'once');
    if ~isempty(tok)
        name   = tok{1};
        isWhen = whenFlag(name, defNames, defWhen);
        hdr = {};
        if k + 1 <= numel(L), hdr = regexp(strtrim(L{k+1}), '\t+', 'split'); end
        atCol = find(strcmpi(hdr, 'AT'), 1);
        stepNo = []; vals = []; txts = {};
        j = k + 2;
        while j <= numel(L)
            row = strtrim(L{j});
            if isempty(row) || startsWith(row, 'Measurement'), break; end
            f = regexp(row, '\s+', 'split');
            sn = str2double(f{1});
            if isnan(sn) || sn < 1 || sn ~= round(sn), break; end
            if isWhen && ~isempty(atCol) && numel(f) >= atCol
                c = atCol;
            elseif isWhen
                c = numel(f);           % WHEN result (a time) is the last column
            else
                c = 2;
            end
            stepNo(end+1) = sn; %#ok<AGROW>
            if numel(f) >= c
                vals(end+1) = str2double(f{c}); txts{end+1} = f{c}; %#ok<AGROW>
            else
                vals(end+1) = NaN; txts{end+1} = ''; %#ok<AGROW>
            end
            j = j + 1;
        end
        v = nan(1, max([lg.nSteps, stepNo]));
        v(stepNo) = vals;
        fld = fieldFor(name, defNames);
        lg.meas.(fld) = v;
        lg.measText.(fld) = txts;
        k = j;
        continue
    end

    % failed measurement
    tok = regexp(ln, '^\s*Measurement\s+"?([^"\s]+)"?\s+FAIL', 'tokens', 'once', 'ignorecase');
    if ~isempty(tok)
        fld = fieldFor(tok{1}, defNames);
        lg.meas.(fld) = NaN;
        lg.measText.(fld) = strtrim(ln);
        lg.failed{end+1} = tok{1};
        k = k + 1;
        continue
    end

    % "name: EXPR=value FROM a TO b"   or   "name: v(x)=level AT t" (WHEN)
    tok = regexp(ln, '^\s*([A-Za-z_]\w*)\s*:\s*(\S.*)$', 'tokens', 'once');
    if ~isempty(tok) && isMeasName(tok{1}, tok{2}, defNames, haveDefs)
        rest = tok{2};
        if whenFlag(tok{1}, defNames, defWhen)
            vt = regexp(rest, ['\s[Aa][Tt]\s+' numPat], 'tokens', 'once');
        else
            vt = regexp(rest, ['=\s*' numPat], 'tokens', 'once');
        end
        val = NaN;
        if ~isempty(vt), val = str2double(vt{1}); end
        fld = fieldFor(tok{1}, defNames);
        lg.meas.(fld) = val;
        lg.measText.(fld) = strtrim(rest);
        k = k + 1;
        continue
    end

    % "name=value" (PARAM measurements, TRIG/TARG)
    tok = regexp(ln, ['^\s*([A-Za-z_]\w*)\s*=\s*' numPat], 'tokens', 'once');
    if ~isempty(tok) && isMeasName(tok{1}, '=', defNames, haveDefs)
        fld = fieldFor(tok{1}, defNames);
        lg.meas.(fld) = str2double(tok{2});
        lg.measText.(fld) = strtrim(ln);
    end
    k = k + 1;
end

% ---------- warnings / errors ----------
% Convergence messages during the operating-point search (singular matrix, failed
% Gmin or source stepping) are warnings when LTspice later reports that it found the
% operating point. They are errors only when no method succeeded.
lowTxt = lower(txt);
lg.opFound = ~isempty(strfind(lowTxt, 'succeeded in finding the operating point')) || ...
             isempty(strfind(lowTxt, 'failed to find operating point'));
lg.opNote = '';
measLower = lower(defNames);
fatalPat = ['((^|\W)error|time ?step too small|aborted|can''t find|cannot find|not found|' ...
            'could not open|unknown subcircuit|undefined)'];
opPat    = '(singular matrix|failed to find operating point|stepping failed|early termination)';
warnPat  = '(warning|unknown|questionable|ignor|floating|not converge|less than two connections)';
for k = 1:numel(L)
    ln = strtrim(L{k});
    if isempty(ln), continue; end
    lnl = lower(ln);
    if ~isempty(strfind(lnl, 'total elapsed time')), lg.completed = true; continue; end
    if ~isempty(strfind(lnl, 'succeeded in finding the operating point')), lg.opNote = ln; continue; end
    if startsWith(lnl, 'circuit:') || startsWith(lnl, '.step') || startsWith(lnl, 'measurement')
        continue
    end
    nm = regexp(lnl, '^([a-z_]\w*)\s*[:=]', 'tokens', 'once');
    if ~isempty(nm) && any(strcmp(nm{1}, measLower)), continue; end
    if ~isempty(regexp(lnl, opPat, 'once'))
        if lg.opFound
            lg.opWarnings{end+1} = ln;
        else
            lg.errors{end+1} = ln;
        end
    elseif ~isempty(regexp(lnl, fatalPat, 'once'))
        lg.errors{end+1} = ln;
    elseif ~isempty(regexp(lnl, warnPat, 'once'))
        lg.warnings{end+1} = ln;
    end
end
if ~lg.opFound
    lg.errors{end+1} = 'LTspice did not find the DC operating point.';
end
end

% ======================================================================
function txt = decodeBytes(b)
if numel(b) >= 2 && b(1) == 255 && b(2) == 254
    txt = native2unicode(b(3:end), 'UTF-16LE');
elseif numel(b) >= 2 && b(2) == 0
    txt = native2unicode(b, 'UTF-16LE');
else
    txt = native2unicode(b, 'ISO-8859-1');
end
end

function [names, isWhen] = measDefs(netText)
% .meas names (original case) and whether each is WHEN-type (value = time)
names = {};
isWhen = false(1, 0);
if isempty(netText), return; end
nl = strsplit(strrep(netText, char(13), ''), char(10));
for k = 1:numel(nl)
    tok = regexp(nl{k}, '^\s*\.meas(?:ure)?\s+(.*)$', 'tokens', 'once', 'ignorecase');
    if isempty(tok), continue; end
    w = regexp(strtrim(tok{1}), '\s+', 'split');
    if any(strcmpi(w{1}, {'tran', 'ac', 'dc', 'noise', 'tf', 'op'})) && numel(w) >= 2
        nm = w{2};
    else
        nm = w{1};
    end
    body = upper(tok{1});
    names{end+1} = nm; %#ok<AGROW>
    isWhen(end+1) = ~isempty(regexp(body, '(^|\W)WHEN(\W|$)', 'once')) && ...
                    isempty(regexp(body, '(^|\W)(FIND|DERIV)(\W|$)', 'once')); %#ok<AGROW>
end
end

function tf = whenFlag(name, defNames, defWhen)
i = find(strcmpi(defNames, name), 1);
tf = ~isempty(i) && defWhen(i);
end

function tf = isMeasName(name, rest, defNames, haveDefs)
if haveDefs
    tf = any(strcmpi(defNames, name));
else
    skip = {'circuit', 'date', 'warning', 'error', 'files', 'start', 'tnom', 'temp', 'method', ...
            'totiter', 'traniter', 'tranpoints', 'accept', 'rejected', 'matrix', 'fillins', ...
            'solver', 'thread', 'gmin', 'reltol', 'abstol', 'vntol', 'trtol', 'chgtol', 'options'};
    tf = contains(rest, '=') && ~any(strcmpi(name, skip));
end
end

function fld = fieldFor(name, defNames)
i = find(strcmpi(defNames, name), 1);
if ~isempty(i), name = defNames{i}; end
fld = matlab.lang.makeValidName(name);
end
