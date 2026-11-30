function [txt, nParam, nOther] = ltRewriteIncludes(txt, incName, incPath, srcDir)
%LTREWRITEINCLUDES  Point the include lines of a netlist at absolute paths.
%
%   [txt, nParam, nOther] = ltRewriteIncludes(txt, incName, incPath, srcDir)
%
%   A MATLAB run writes its netlist into another folder than the schematic, so
%   relative include paths no longer resolve. This function changes two kinds of
%   lines:
%     - each ".inc"/".include" line that names INCNAME is pointed at INCPATH, the
%       private include file of this run (count in NPARAM);
%     - each other ".inc"/".include"/".lib" line with a relative path is pointed at
%       the same file in SRCDIR, if that file exists (count in NOTHER). A ".lib" line
%       that names a file in the LTspice library folder does not exist in SRCDIR and
%       stays as it is.

lines = regexp(txt, '\r?\n', 'split');
eol = char(10);
if ~isempty(regexp(txt, '\r\n', 'once')), eol = [char(13) char(10)]; end
nParam = 0;
nOther = 0;
for k = 1:numel(lines)
    tok = regexp(lines{k}, '^(\s*\.(?:inc|include|lib)\s+)"?([^"]*?)"?(\s+\S.*)?\s*$', ...
                 'tokens', 'once', 'ignorecase');
    if isempty(tok), continue; end
    head = tok{1}; file = strtrim(tok{2}); tail = '';
    if numel(tok) >= 3 && ~isempty(tok{3}), tail = tok{3}; end
    isInc = isempty(regexp(head, '\.lib', 'once', 'ignorecase'));
    [~, nm, ex] = fileparts(strrep(file, '\', '/'));
    if isInc && strcmpi([nm ex], incName)
        lines{k} = [head '"' incPath '"' tail];
        nParam = nParam + 1;
    elseif ~isAbsolute(file) && isfile(fullfile(srcDir, file))
        lines{k} = [head '"' fullfile(srcDir, file) '"' tail];
        nOther = nOther + 1;
    end
end
txt = strjoin(lines, eol);
end

function tf = isAbsolute(p)
tf = ~isempty(regexp(p, '^([A-Za-z]:[\\/]|[\\/])', 'once'));
end
