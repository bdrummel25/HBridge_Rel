function fig = reuseFigure(name)
%REUSEFIGURE  Return the figure with this name, cleared; create it only if it doesn't exist.
%   Re-running a script redraws in the same window instead of piling up new ones.
fig = findobj(groot, 'Type', 'figure', 'Name', name);
if isempty(fig)
    fig = figure('Name', name, 'NumberTitle', 'off');
else
    fig = fig(1);
    clf(fig);
end
end
