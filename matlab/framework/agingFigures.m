function files = agingFigures(A, figDir)
%AGINGFIGURES  Publication figures of an aging run (IEEE column widths).
%
%   files = agingFigures(agingData(hist, L), fullfile(outDir, 'figures'));
%
%   Draws four figures and saves each as a 300 dpi PNG and a vector PDF:
%     fig1_devices         threshold shift, trap density, relative mobility, loss
%                          and junction temperature (DNT, KP0 and RDRIFT panels
%                          only if they change)
%     fig2_mechanisms      contribution of each mechanism to DVTO, one panel per device
%     fig3_passive_change  change of each passive-part quantity from t = 0 to the end
%     fig4_passive_time    selected passive-part quantities against time
%   Each figure reuses its window (reuseFigure). Needs MATLAB R2020b or later
%   (tiledlayout, exportgraphics). The design follows the Python prototype in
%   python/prototypes/aging_figures.py.

if ~isfolder(figDir), mkdir(figDir); end
S = figStyle();
% Place t = 0 a factor of 3 before the first time point, so the axis break is
% short and the first decade starts right after it.
tp = A.hours(A.hours > 0);
if ~isempty(tp), S.t1 = min(tp); else, S.t1 = 1; end
S.T0 = S.t1 / 3;
files = {};
files = [files, fig1(A, S, figDir)];
files = [files, fig2(A, S, figDir)];
if ~isempty(A.pas)
    files = [files, fig3(A, S, figDir), fig4(A, S, figDir)];
end
end

% ------------------------------------------------------------------ style
function S = figStyle()
S.col1 = 3.5;  S.col2 = 7.16;                      % in, IEEE column widths
S.font = 'Arial';
S.fs = 8;  S.fsTick = 7;  S.fsSmall = 6.5;          % pt
S.ink  = [25 25 25] / 255;
S.ink2 = [102 102 102] / 255;
S.grid = [227 227 227] / 255;
S.legA = hex2rgb('#257de0');                       % leg A (accelerated)
S.legB = hex2rgb('#f47230');                       % leg B (reference)
S.mech = {'PBTI', hex2rgb('#6a4ce2'); 'GSI', hex2rgb('#00b894'); ...
          'NBTI', hex2rgb('#ec4647'); 'Off', hex2rgb('#f2a600')};   % palette checked for colour blindness
S.T0 = 0.1;                                        % h: where t = 0 is drawn (reset from the data)
S.t1 = 0.3;                                        % h: first time point after t = 0 (reset from the data)
S.lw = 1.2;  S.ms = 4;
end

function st = devStyle(S, name)
switch name
    case 'U5', st = struct('c', S.legA, 'ls', '-',  'mk', 'o', 'lab', 'U5 (A, high)');
    case 'U6', st = struct('c', S.legA, 'ls', '--', 'mk', 's', 'lab', 'U6 (A, low)');
    case 'U7', st = struct('c', S.legB, 'ls', '-',  'mk', 'o', 'lab', 'U7 (B, high)');
    case 'U8', st = struct('c', S.legB, 'ls', '--', 'mk', 's', 'lab', 'U8 (B, low)');
    otherwise, st = struct('c', S.ink, 'ls', '-', 'mk', 'o', 'lab', name);
end
end

function fig = newFig(name, w, h)
% Size the figure for export, and place the window so that its title bar stays
% on the screen. Each figure is offset a little to the right of the previous one.
persistent nOpen
if isempty(nOpen), nOpen = 0; end
fig = reuseFigure(name);
fig.Color = 'w';
fig.Units = 'inches';
u = get(groot, 'Units');
set(groot, 'Units', 'inches');
scr = get(groot, 'ScreenSize');                    % [left bottom width height]
set(groot, 'Units', u);
top = scr(2) + scr(4) - 0.9;                       % leave room for the title bar and the menu
left = scr(1) + 0.3 + 0.4 * mod(nOpen, 4);
bottom = max(scr(2) + 0.5, top - h);
fig.Position = [left, bottom, w, h];
nOpen = nOpen + 1;
end

function styleAxes(ax, S)
set(ax, 'FontName', S.font, 'FontSize', S.fsTick, 'Box', 'off', 'TickDir', 'out', ...
    'LineWidth', 0.6, 'XColor', S.ink2, 'YColor', S.ink2, 'YGrid', 'on', 'XGrid', 'off', ...
    'GridColor', S.grid, 'GridAlpha', 1, 'Layer', 'bottom');
ax.XLabel.Color = S.ink;  ax.YLabel.Color = S.ink;
ax.XLabel.FontSize = S.fs;  ax.YLabel.FontSize = S.fs;
ax.Title.FontSize = S.fs;  ax.Title.FontWeight = 'normal';  ax.Title.Color = S.ink;
hold(ax, 'on');
end

function logTimeAxis(ax, S, tmax)
% Log time axis that also shows t = 0, drawn at S.T0 behind a break mark.
ax.XScale = 'log';
ax.XLim = [S.T0 * 0.8, tmax * 1.25];
dec = 10 .^ (ceil(log10(2 * S.T0)):floor(log10(tmax)));     % decades clear of the "0" label
ax.XTick = [S.T0, dec];
ax.XTickLabel = [{'0'}, arrayfun(@(v) sprintf('%g', v), dec, 'UniformOutput', false)];
ax.XMinorTick = 'on';
base = 10 .^ (floor(log10(S.t1)):floor(log10(tmax)));
minor = reshape((2:9).' * base, 1, []);
ax.XAxis.MinorTickValues = minor(minor >= S.t1 * 0.99 & minor < ax.XLim(2));
end

function breakMarks(ax, S)
% Two short slanted lines on the time axis between t = 0 and the first time point.
% Call after the y limits are final.
ax.YLim = ax.YLim;                                 % freeze
y0 = ax.YLim(1);  dy = 0.025 * diff(ax.YLim);
xb = sqrt(S.T0 * S.t1);                            % halfway on the log axis
for dx = [-0.06, 0.06]
    x = xb * 10^dx;
    line(ax, [x / 1.06, x * 1.06], [y0 - dy, y0 + dy], 'Color', S.ink2, 'LineWidth', 0.6, ...
         'Clipping', 'off', 'HandleVisibility', 'off');
end
end

function h = plotT(ax, S, t, y, c, ls, mk, mfc, lw)
% The line starts at the first t > 0. The value at t = 0 is a separate marker,
% so no line crosses the axis break.
pos = t > 0;
h = plot(ax, t(pos), y(pos), 'Color', c, 'LineStyle', ls, 'LineWidth', lw, ...
         'Marker', mk, 'MarkerSize', S.ms, 'MarkerFaceColor', mfc);
if strcmp(mk, 'none'), mk0 = 'o'; mf0 = c; else, mk0 = mk; mf0 = mfc; end
plot(ax, S.T0, y(find(~pos, 1)), 'LineStyle', 'none', 'Marker', mk0, 'MarkerSize', S.ms, ...
     'LineWidth', lw, 'Color', c, 'MarkerFaceColor', mf0, 'HandleVisibility', 'off');
end

function letter(ax, S, s)
text(ax, -0.16, 1.04, ['(' s ')'], 'Units', 'normalized', 'FontName', S.font, ...
     'FontSize', S.fs, 'FontWeight', 'bold', 'Color', S.ink, 'VerticalAlignment', 'bottom');
end

function f = saveFig(fig, figDir, name)
f = {fullfile(figDir, [name '.png']), fullfile(figDir, [name '.pdf'])};
exportgraphics(fig, f{1}, 'Resolution', 300, 'BackgroundColor', 'white');
exportgraphics(fig, f{2}, 'ContentType', 'vector', 'BackgroundColor', 'white');
end

function c = hex2rgb(h)
c = sscanf(h(2:end), '%2x').' / 255;
end

% ------------------------------------------------------------------ figure 1
function f = fig1(A, S, figDir)
t = A.hours;  tmax = max(t);
rows = {'DVTO', '\DeltaV_{TO} (V)', 1; 'DNT', '\DeltaN_t (10^{11} cm^{-2})', 1e-15; ...
        'KP0', 'KP0 (relative mobility)', 1; 'P', 'Loss P (W)', 1; 'TJ', 'T_j (\circC)', 1; ...
        'RDRIFT', 'R_{DRIFT} (m\Omega)', 1e3};
keep = true(size(rows, 1), 1);
for r = [2, 3, 6]                                  % only if they change
    v = A.(rows{r, 1});
    keep(r) = max(abs(v(:) - v(1))) > 1e-9;
end
rows = rows(keep, :);
n = size(rows, 1);
fig = newFig('HBridge: fig1 devices', S.col1, 1.2 + 1.25 * n);
tl = tiledlayout(fig, n, 1, 'TileSpacing', 'normal', 'Padding', 'compact');
ax = gobjects(n, 1);
for r = 1:n
    ax(r) = nexttile(tl);
    styleAxes(ax(r), S);
    v = A.(rows{r, 1}) * rows{r, 3};
    for j = 1:numel(A.names)
        st = devStyle(S, A.names{j});
        h = plotT(ax(r), S, t, v(:, j), st.c, st.ls, st.mk, 'w', S.lw);
        h.DisplayName = st.lab;
    end
    ylabel(ax(r), rows{r, 2});
    lo = min(v(:));  hi = max(v(:));  pad = 0.08 * max(hi - lo, 1e-6 * max(abs(hi), 1));
    ax(r).YLim = [lo - pad, hi + pad];             % keep markers off the axis edges
    logTimeAxis(ax(r), S, tmax);
    if r < n, ax(r).XTickLabel = {}; end
    letter(ax(r), S, char('a' + r - 1));
end
yline(ax(1), 0.4, ':', 'end-of-life limit 0.4 V', 'Color', S.ink2, 'LineWidth', 0.6, ...
      'FontSize', S.fsSmall, 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');
ax(1).YLim = [min(0, min(A.DVTO(:))), max(0.45, 1.1 * max(A.DVTO(:)))];
iT = find(strcmp(rows(:, 1), 'TJ'));
ax(iT).YLim = [floor(min(A.TJ(:)) - 1), ceil(max(A.TJ(:)) + 1)];
for r = 1:n, breakMarks(ax(r), S); end
xlabel(ax(n), 'Stress time (h)');
lg = legend(ax(1));
lg.NumColumns = 2;  lg.Box = 'off';  lg.FontSize = S.fsTick;  lg.TextColor = S.ink;
lg.Layout.Tile = 'north';
linkaxes(ax, 'x');
f = saveFig(fig, figDir, 'fig1_devices');
end

% ------------------------------------------------------------------ figure 2
function f = fig2(A, S, figDir)
t = A.hours;  tmax = max(t);
nD = numel(A.names);
fig = newFig('HBridge: fig2 mechanisms', S.col2, 2.0 + 2.0 * ceil(nD / 2));
tl = tiledlayout(fig, ceil(nD / 2), 2, 'TileSpacing', 'normal', 'Padding', 'compact');
allv = [A.DVTO(:); A.mech.PBTI(:); A.mech.NBTI(:); A.mech.Off(:); A.mech.GSI(:)];
yl = [min(allv), max(allv)];
yl = yl + [-0.08, 0.08] * diff(yl);
ax = gobjects(nD, 1);
for j = 1:nD
    ax(j) = nexttile(tl);
    styleAxes(ax(j), S);
    yline(ax(j), 0, 'Color', S.ink2, 'LineWidth', 0.6, 'HandleVisibility', 'off');
    ends = zeros(0, 1);  labs = {};  cols = zeros(0, 3);
    for m = 1:size(S.mech, 1)
        v = A.mech.(S.mech{m, 1})(:, j);
        h = plotT(ax(j), S, t, v, S.mech{m, 2}, '-', 'none', S.mech{m, 2}, S.lw);
        h.DisplayName = mechLabel(S.mech{m, 1});
        ends(end+1, 1) = v(end); labs{end+1} = mechLabel(S.mech{m, 1}); cols(end+1, :) = S.mech{m, 2}; %#ok<AGROW>
    end
    h = plotT(ax(j), S, t, A.DVTO(:, j), S.ink, '-', 'none', S.ink, 1.8);
    h.DisplayName = 'Net';
    ends(end+1, 1) = A.DVTO(end, j); labs{end+1} = 'Net'; cols(end+1, :) = S.ink; %#ok<AGROW>
    logTimeAxis(ax(j), S, tmax);
    ax(j).XLim(2) = tmax * 20;                     % room for the direct labels inside the axes
    ax(j).YLim = yl;
    directLabels(ax(j), S, tmax, ends, labs, cols);
    breakMarks(ax(j), S);
    st = devStyle(S, A.names{j});
    title(ax(j), st.lab, 'HorizontalAlignment', 'left', 'Units', 'normalized', 'Position', [0, 1.0, 0]);
    if mod(j, 2) == 1, ylabel(ax(j), 'Contribution to \DeltaV_{TO} (V)'); end
    if j > nD - 2, xlabel(ax(j), 'Stress time (h)'); else, ax(j).XTickLabel = {}; end
    letter(ax(j), S, char('a' + j - 1));
end
lg = legend(ax(1));
lg.NumColumns = 5;  lg.Box = 'off';  lg.FontSize = S.fsTick;  lg.TextColor = S.ink;
lg.Layout.Tile = 'north';
linkaxes(ax, 'xy');
f = saveFig(fig, figDir, 'fig2_mechanisms');
end

function s = mechLabel(k)
if strcmp(k, 'Off'), s = 'Off-state'; else, s = k; end
end

function directLabels(ax, S, tmax, ends, labs, cols)
% Labels at the right end of each line, spread so that they do not overlap.
[ys, idx] = sort(ends);
gap = 0.075 * diff(ax.YLim);
yl = ys;
for k = 2:numel(yl), yl(k) = max(yl(k), yl(k-1) + gap); end
xl = tmax * 1.8;
for k = 1:numel(idx)
    i = idx(k);
    line(ax, [tmax, xl / 1.08], [ys(k), yl(k)], 'Color', cols(i, :), 'LineWidth', 0.6, ...
         'Clipping', 'off', 'HandleVisibility', 'off');
    text(ax, xl, yl(k), labs{i}, 'FontName', S.font, 'FontSize', S.fsTick, 'Color', S.ink, ...
         'VerticalAlignment', 'middle', 'Clipping', 'on');
end
end

% ------------------------------------------------------------------ figure 3
function f = fig3(A, S, figDir)
% Dot: change from t = 0 to the end. Grey bar: +- the period-to-period noise at
% t = 0. A dot inside its bar is a change that the simulation does not resolve.
qn = struct('Ipk', 'peak current', 'Irms', 'RMS current', 'Iavg', 'mean current', ...
            'Vpk', 'peak voltage', 'Pavg', 'power', 'dvdt1090', 'dV/dt (10-90 %)');
n = numel(A.pas);
chg = zeros(n, 1);  nz = zeros(n, 1);  lab = cell(n, 1);
for k = 1:n
    v = A.pas(k).v;
    chg(k) = 100 * (v(end) - v(1)) / abs(v(1));
    nz(k) = 100 * A.pas(k).noise / abs(v(1));
    lab{k} = sprintf('%s %s', A.pas(k).Part, qn.(A.pas(k).Qty));
end
ok = isfinite(chg);
chg = chg(ok);  nz = nz(ok);  lab = lab(ok);
nz(~isfinite(nz)) = 0;
[chg, i] = sort(chg);  nz = nz(i);  lab = lab(i);
n = numel(chg);
fig = newFig('HBridge: fig3 passive change', S.col1, 0.7 + 0.17 * n);
ax = axes(fig);
styleAxes(ax, S);
y = (1:n).';
lim = max([1.3 * max(abs(chg)); 1.3 * max(nz); 1e-3]);
for k = 1:n
    if nz(k) > 0
        patch(ax, [-nz(k), nz(k), nz(k), -nz(k)], y(k) + [-0.3, -0.3, 0.3, 0.3], S.grid, ...
              'EdgeColor', 'none');
    end
end
xline(ax, 0, 'Color', S.ink2, 'LineWidth', 0.6);
plot(ax, chg, y, 'o', 'MarkerSize', 4.5, 'MarkerFaceColor', S.legA, 'MarkerEdgeColor', 'w');
for k = 1:n
    if chg(k) >= 0, ha = 'left'; dx = 0.04 * lim; else, ha = 'right'; dx = -0.04 * lim; end
    text(ax, chg(k) + dx, y(k), sprintf('%+.3f', chg(k)), 'HorizontalAlignment', ha, ...
         'FontName', S.font, 'FontSize', S.fsSmall, 'Color', S.ink2);
end
set(ax, 'YTick', y, 'YTickLabel', lab, 'YLim', [0.4, n + 0.6], 'XLim', [-lim, lim], ...
    'YGrid', 'off', 'XGrid', 'on', 'TickLabelInterpreter', 'none');
xlabel(ax, sprintf('Change from t = 0 to %g h (%%)', max(A.hours)));
f = saveFig(fig, figDir, 'fig3_passive_change');
end

% ------------------------------------------------------------------ figure 4
function f = fig4(A, S, figDir)
sel = {'L1', 'Ipk', 'L1 peak current'; 'C1', 'Irms', 'C1 RMS current'; ...
       'R13', 'Pavg', 'R13 power'; 'A', 'dvdt1090', 'Switch node A dV/dt (10-90 %)'};
t = A.hours;  tmax = max(t);
fig = newFig('HBridge: fig4 passive time', S.col2, 3.8);
tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'normal', 'Padding', 'compact');
ax = gobjects(4, 1);
for k = 1:4
    ax(k) = nexttile(tl);
    styleAxes(ax(k), S);
    i = find(strcmp({A.pas.Part}, sel{k, 1}) & strcmp({A.pas.Qty}, sel{k, 2}), 1);
    if isempty(i), continue; end
    v = A.pas(i).v;
    plotT(ax(k), S, t, v, S.ink, '-', 'o', 'w', S.lw);
    title(ax(k), sel{k, 3}, 'HorizontalAlignment', 'left', 'Units', 'normalized', 'Position', [0, 1.0, 0]);
    ylabel(ax(k), A.pas(i).Unit);
    span = max(abs(v(1)) * 0.01, 1.5 * (max(v) - min(v)));    % at least +-0.5 % of the value
    ax(k).YLim = v(1) + [-0.5, 0.5] * span;
    logTimeAxis(ax(k), S, tmax);
    breakMarks(ax(k), S);
    if k > 2, xlabel(ax(k), 'Stress time (h)'); else, ax(k).XTickLabel = {}; end
    letter(ax(k), S, char('a' + k - 1));
end
f = saveFig(fig, figDir, 'fig4_passive_time');
end
