function tf = contains(str, pat, varargin)
%CONTAINS  Octave-only stand-in for the MATLAB built-in. Test use only.
%   Supports char or cellstr STR, char or cellstr PAT, and 'IgnoreCase'.
ic = numel(varargin) >= 2 && strcmpi(varargin{1}, 'IgnoreCase') && varargin{2};
if ~iscell(pat), pat = {pat}; end
one = @(s) any(cellfun(@(p) ~isempty(strfind(lower_if(s, ic), lower_if(p, ic))), pat));
if iscell(str)
    tf = cellfun(one, str);
else
    tf = one(str);
end
end

function s = lower_if(s, ic)
if ic, s = lower(s); end
end
