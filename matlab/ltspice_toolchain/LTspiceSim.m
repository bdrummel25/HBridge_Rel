classdef LTspiceSim < handle
%LTSPICESIM  Drive LTspice from MATLAB while keeping the schematic editable in the GUI.
%
%   sim = LTspiceSim('my_hbridge.asc');                 % or a .net / .cir netlist
%   res = sim.run(params, 'Models', modelCards);        % params: struct of .param values
%
%   How it works
%     1. MATLAB writes every field of PARAMS as a ".param NAME=value" line, plus any
%        model cards, into an include file next to the schematic (default
%        matlab_params.inc). The schematic must contain the SPICE directive
%            .include matlab_params.inc
%        and must NOT define those parameters itself. Because the GUI reads the same
%        include, pressing Run in the GUI simulates exactly the state MATLAB last wrote.
%     2. If the source is an .asc, LTspice is called with -netlist to turn the SAVED
%        schematic into a netlist (save in the GUI before running from MATLAB).
%     3. The netlist is copied to <name>_mlrun[_<Name>].net, pointed at its own copy
%        of the include, and run in batch mode (-b). The GUI's own .raw/.log are
%        never touched. Open <name>_mlrun.raw in the GUI waveform viewer if you want
%        to look at a MATLAB run there.
%     4. The .raw (waveforms) and .log (.meas results, .step values, warnings,
%        errors) are read back.
%
%   Name-value options for run()
%     'Models'      char or cellstr of model cards / extra netlist text (e.g. from
%                   vdmosModelCard) written into the include after the .params
%     'ExtraLines'  char or cellstr of any other lines for the include
%     'Name'        suffix for this run's files, e.g. 'tj125' -> <name>_mlrun_tj125.*
%
%   Result struct
%     .raw       waveforms (see readLTspiceRaw)
%     .log       parsed log (see readLTspiceLog)
%     .meas      .meas results; vectors over steps if the netlist uses .step
%     .trace     function handle: [y, t] = res.trace('V(d_dut)', step)
%     .files     paths of the files used by this run
%     .elapsed   wall-clock seconds for the LTspice run
%     .params, .models   what was written to the include
%
%   Properties you may set
%     ExePath      LTspice executable (auto-detected on Windows/macOS)
%     IncludeName  include file name the schematic references
%     RunTag       file-name tag for MATLAB runs (default 'mlrun')
%     TimeoutSec   kill LTspice after this many seconds (Windows/.NET path only)
%     Verbose      print progress and LTspice warnings

    properties
        SourceFile  char = ''
        ExePath     char = ''
        IncludeName char = 'matlab_params.inc'
        RunTag      char = 'mlrun'
        TimeoutSec  (1,1) double  = 900
        Verbose     (1,1) logical = true
    end

    properties (SetAccess = private)
        LastResult = []
    end

    methods
        function obj = LTspiceSim(sourceFile, varargin)
            if nargin < 1
                error('LTspiceSim:args', 'Usage: sim = LTspiceSim(''circuit.asc'')');
            end
            sf = char(sourceFile);
            if ~isfile(sf)
                error('LTspiceSim:noFile', 'Source file not found: %s', sf);
            end
            d = dir(sf);
            obj.SourceFile = fullfile(d(1).folder, d(1).name);
            for k = 1:2:numel(varargin)
                obj.(varargin{k}) = varargin{k+1};
            end
            if isempty(obj.ExePath)
                obj.ExePath = LTspiceSim.findExe();
                if isempty(obj.ExePath)
                    warning('LTspiceSim:noExe', ['LTspice executable not found automatically. ' ...
                        'Set it with  sim.ExePath = ''C:\\...\\LTspice.exe''']);
                end
            end
        end

        function res = run(obj, params, varargin)
            ip = inputParser;
            ip.FunctionName = 'LTspiceSim.run';
            addParameter(ip, 'Models', {});
            addParameter(ip, 'ExtraLines', {});
            addParameter(ip, 'Name', '');
            parse(ip, varargin{:});
            opt = ip.Results;
            if nargin < 2 || isempty(params), params = struct(); end

            [srcDir, srcBase, srcExt] = fileparts(obj.SourceFile);
            runBase = [srcBase '_' obj.RunTag];
            if ~isempty(opt.Name), runBase = [runBase '_' char(opt.Name)]; end
            f.source    = obj.SourceFile;
            f.sharedInc = fullfile(srcDir, obj.IncludeName);
            f.inc       = fullfile(srcDir, [runBase '.inc']);
            f.net       = fullfile(srcDir, [runBase '.net']);
            f.raw       = fullfile(srcDir, [runBase '.raw']);
            f.log       = fullfile(srcDir, [runBase '.log']);

            % 1) include files (shared one for the GUI, private one for this run)
            incText = LTspiceSim.buildInclude(params, opt.Models, opt.ExtraLines);
            LTspiceSim.writeAscii(f.sharedInc, incText);
            LTspiceSim.writeAscii(f.inc, incText);

            % 2) netlist, redirected to this run's include
            [netText, enc] = obj.getNetlist(srcDir, srcBase, srcExt);
            [netText, nHit] = LTspiceSim.redirectInclude(netText, obj.IncludeName, f.inc);
            if nHit == 0
                error('LTspiceSim:noInclude', ['The netlist has no ".include %s" line, so the ' ...
                    'MATLAB parameters would be ignored. Add that SPICE directive to the schematic.'], ...
                    obj.IncludeName);
            end
            LTspiceSim.writeBytes(f.net, LTspiceSim.encodeText(netText, enc));

            % remove stale outputs so an LTspice failure can't hand back old data
            stale = {f.raw, f.log, fullfile(srcDir, [runBase '.op.raw'])};
            for k = 1:numel(stale)
                if isfile(stale{k}), delete(stale{k}); end
            end

            % 3) run
            if obj.Verbose, fprintf('LTspice: running %s ... ', [runBase '.net']); end
            t0 = tic;
            obj.launch(sprintf('-b "%s"', f.net), srcDir);
            res.elapsed = toc(t0);
            if obj.Verbose, fprintf('done (%.1f s)\n', res.elapsed); end

            % 4) read back
            if ~isfile(f.log)
                error('LTspiceSim:noLog', ['LTspice wrote no log (%s). Check ExePath, and that ' ...
                    'the netlist simulates when opened in the GUI.'], f.log);
            end
            lg = readLTspiceLog(f.log, netText);
            if ~isempty(lg.errors)
                error('LTspiceSim:simError', 'LTspice reported errors:\n  %s\nFull log: %s', ...
                    strjoin(lg.errors, '\n  '), f.log);
            end
            if obj.Verbose && ~isempty(lg.warnings)
                warning('LTspiceSim:simWarning', 'LTspice warnings (see %s):\n  %s', ...
                    f.log, strjoin(lg.warnings, '\n  '));
            end
            if obj.Verbose && ~lg.completed
                warning('LTspiceSim:incomplete', 'Log does not report completion: %s', f.log);
            end

            raw = [];
            if isfile(f.raw)
                raw = readLTspiceRaw(f.raw);
                if lg.nSteps > 1 && raw.nSteps ~= lg.nSteps
                    warning('LTspiceSim:steps', ['Log lists %d steps but %d were found in the raw ' ...
                        'file; check raw.stepIdx before using per-step data.'], lg.nSteps, raw.nSteps);
                end
            end

            res.raw    = raw;
            res.log    = lg;
            res.meas   = lg.meas;
            res.trace  = @(name, varargin) ltTrace(raw, name, varargin{:});
            res.files  = f;
            res.params = params;
            res.models = opt.Models;
            obj.LastResult = res;
        end
    end

    methods (Access = private)
        function [txt, enc] = getNetlist(obj, srcDir, srcBase, srcExt)
            if strcmpi(srcExt, '.asc')
                netFile = fullfile(srcDir, [srcBase '.net']);
                tStart = now;
                obj.launch(sprintf('-netlist "%s"', obj.SourceFile), srcDir);
                d = dir(netFile);
                if isempty(d) || d(1).datenum < tStart - 5/86400
                    error('LTspiceSim:netlist', ['LTspice did not produce a fresh netlist (%s). ' ...
                        'Make sure the schematic is saved and opens without errors in the GUI.'], netFile);
                end
            else
                netFile = obj.SourceFile;
            end
            [txt, enc] = LTspiceSim.decodeText(LTspiceSim.readBytes(netFile));
        end

        function launch(obj, args, workDir)
            if isempty(obj.ExePath) || ~isfile(obj.ExePath)
                error('LTspiceSim:noExe', ['LTspice executable not found (%s). Set ' ...
                    'sim.ExePath to LTspice.exe (LTspice 24) or XVIIx64.exe (LTspice XVII).'], obj.ExePath);
            end
            if ispc && NET.isNETSupported
                % .NET process: waits for completion and supports a timeout
                psi = System.Diagnostics.ProcessStartInfo(obj.ExePath, args);
                psi.UseShellExecute  = false;
                psi.CreateNoWindow   = true;
                psi.WorkingDirectory = workDir;
                proc = System.Diagnostics.Process.Start(psi);
                finished = proc.WaitForExit(int32(round(1000*obj.TimeoutSec)));
                if ~finished
                    try, proc.Kill(); catch, end
                    error('LTspiceSim:timeout', 'LTspice exceeded %g s and was stopped.', obj.TimeoutSec);
                end
            else
                cmd = sprintf('"%s" %s', obj.ExePath, args);
                if ispc, cmd = ['"' cmd '"']; end   % cmd.exe strips one pair of outer quotes
                system(cmd);
            end
            % LTspice's exit code is not a reliable success flag; the log is checked instead.
        end
    end

    methods (Static)
        function exe = findExe()
            c = {};
            if ispc
                la   = getenv('LOCALAPPDATA');
                pf   = getenv('ProgramFiles');
                pf86 = getenv('ProgramFiles(x86)');
                c = {fullfile(la,   'Programs', 'ADI', 'LTspice', 'LTspice.exe'), ...   % LTspice 24 (per-user)
                     fullfile(pf,   'ADI', 'LTspice', 'LTspice.exe'), ...               % LTspice 24 (all users)
                     fullfile(pf,   'LTC', 'LTspiceXVII', 'XVIIx64.exe'), ...
                     fullfile(pf86, 'LTC', 'LTspiceXVII', 'XVIIx86.exe'), ...
                     fullfile(pf86, 'LTC', 'LTspiceIV', 'scad3.exe')};
            elseif ismac
                c = {'/Applications/LTspice.app/Contents/MacOS/LTspice'};
            end
            exe = '';
            for k = 1:numel(c)
                if ~isempty(c{k}) && isfile(c{k})
                    exe = c{k};
                    return
                end
            end
        end

        function txt = buildInclude(params, models, extra)
            stamp = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
            lines = {['* Written by LTspiceSim (MATLAB) ' stamp], ...
                     '* Overwritten on every MATLAB run: change values in MATLAB, not here.'};
            fn = fieldnames(params);
            for k = 1:numel(fn)
                v = params.(fn{k});
                if (isnumeric(v) || islogical(v)) && isscalar(v) && isreal(v)
                    lines{end+1} = sprintf('.param %s=%.12g', fn{k}, double(v)); %#ok<AGROW>
                elseif ischar(v) || (isstring(v) && isscalar(v))
                    lines{end+1} = sprintf('.param %s=%s', fn{k}, char(v)); %#ok<AGROW>
                else
                    error('LTspiceSim:badParam', ...
                        'Parameter %s must be a real numeric scalar or a char expression.', fn{k});
                end
            end
            lines = [lines, LTspiceSim.toLines(models), LTspiceSim.toLines(extra)];
            txt = [strjoin(lines, newline) newline];
        end

        function [txt, n] = redirectInclude(txt, incName, newPath)
            pat = ['^([ \t]*\.inc(?:lude)?[ \t]+)"?[^\r\n"]*?' ...
                   regexptranslate('escape', incName) '"?([ \t]*\r?)$'];
            n = numel(regexp(txt, pat, 'start', 'lineanchors', 'ignorecase'));
            rep = ['$1"' strrep(newPath, '\', '\\') '"$2'];
            txt = regexprep(txt, pat, rep, 'lineanchors', 'ignorecase');
        end

        function [txt, enc] = decodeText(b)
            b = b(:).';
            if numel(b) >= 2 && b(1) == 255 && b(2) == 254
                enc = 'UTF-16LE-BOM';
                txt = native2unicode(b(3:end), 'UTF-16LE');
            elseif numel(b) >= 2 && b(2) == 0
                enc = 'UTF-16LE';
                txt = native2unicode(b, 'UTF-16LE');
            else
                enc = 'ISO-8859-1';   % byte-transparent: round-trips UTF-8 and ANSI unchanged
                txt = native2unicode(b, 'ISO-8859-1');
            end
        end

        function b = encodeText(txt, enc)
            switch enc
                case 'UTF-16LE-BOM'
                    b = [uint8([255 254]), unicode2native(txt, 'UTF-16LE')];
                case 'UTF-16LE'
                    b = unicode2native(txt, 'UTF-16LE');
                otherwise
                    b = unicode2native(txt, 'ISO-8859-1');
            end
        end

        function b = readBytes(file)
            fid = fopen(file, 'r');
            if fid < 0, error('LTspiceSim:read', 'Cannot open %s', file); end
            b = fread(fid, Inf, '*uint8').';
            fclose(fid);
        end

        function writeBytes(file, b)
            fid = fopen(file, 'w');
            if fid < 0, error('LTspiceSim:write', 'Cannot write %s', file); end
            fwrite(fid, b, 'uint8');
            fclose(fid);
        end

        function writeAscii(file, txt)
            LTspiceSim.writeBytes(file, unicode2native(txt, 'ISO-8859-1'));
        end
    end

    methods (Static, Access = private)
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
                error('LTspiceSim:badLines', 'Models/ExtraLines must be char, string or cellstr.');
            end
        end
    end
end
