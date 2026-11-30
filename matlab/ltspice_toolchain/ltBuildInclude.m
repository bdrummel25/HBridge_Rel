function txt = ltBuildInclude(params, models, extra)
%LTBUILDINCLUDE  Text of the LTspice include file that LTspiceSim writes.
%
%   txt = ltBuildInclude(params)
%   txt = ltBuildInclude(params, models, extra)
%
%   Every field of PARAMS becomes one ".param NAME=value" line. A numeric value is
%   written with 12 significant digits. A char value is written as given, so it can
%   be an expression such as '{2*t_dead}'. MODELS and EXTRA are char, string or
%   cellstr lines added after the parameters.

if nargin < 2, models = {}; end
if nargin < 3, extra = {}; end
stamp = datestr(now, 'yyyy-mm-dd HH:MM:SS'); %#ok<TNOW1,DATST>
lines = {['* Written by LTspiceSim (MATLAB) ' stamp], ...
         '* MATLAB rewrites this file on every run. Change values in MATLAB, not here.'};
fn = fieldnames(params);
for k = 1:numel(fn)
    v = params.(fn{k});
    if (isnumeric(v) || islogical(v)) && isscalar(v) && isreal(v)
        if ~isfinite(v)
            error('ltBuildInclude:badParam', 'Parameter %s is not finite.', fn{k});
        end
        lines{end+1} = sprintf('.param %s=%.12g', fn{k}, double(v)); %#ok<AGROW>
    elseif ischar(v) || (isstring(v) && isscalar(v))
        lines{end+1} = sprintf('.param %s=%s', fn{k}, char(v)); %#ok<AGROW>
    else
        error('ltBuildInclude:badParam', ...
            'Parameter %s must be a real numeric scalar or a char expression.', fn{k});
    end
end
lines = [lines, toLines(models), toLines(extra)];
txt = [strjoin(lines, char(10)) char(10)];
end

function c = toLines(x)
if isempty(x)
    c = {};
elseif ischar(x)
    c = {x};
elseif isstring(x)
    c = cellstr(x(:)).';
elseif iscell(x)
    c = cellfun(@char, x(:).', 'UniformOutput', false);
else
    error('ltBuildInclude:badLines', 'Models and ExtraLines must be char, string or cellstr.');
end
end
