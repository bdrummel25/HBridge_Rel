function P = setupHBridge()
%SETUPHBRIDGE  Add the project MATLAB folders to the path and return the project folders.
%
%   P = setupHBridge();
%   sim = LTspiceSim(fullfile(P.spice, 'HBridge_aging.asc'));
%
%   Run this once per MATLAB session, or call it at the top of each script in
%   matlab/scripts/. All paths come from the location of this file, so the project
%   folder can be anywhere on the computer.

P.root    = fileparts(fileparts(mfilename('fullpath')));
P.matlab  = fullfile(P.root, 'matlab');
P.spice   = fullfile(P.root, 'spice');
P.runs    = fullfile(P.root, 'runs');
P.results = fullfile(P.root, 'results');
P.meas    = fullfile(P.root, 'measurements');
P.b1505a  = fullfile(P.meas, 'B1505A');

addpath(fullfile(P.matlab, 'ltspice_toolchain'));
addpath(fullfile(P.matlab, 'framework'));
addpath(fullfile(P.matlab, 'scripts'));

dirs = {P.runs, P.results};
for k = 1:numel(dirs)
    if ~isfolder(dirs{k}), mkdir(dirs{k}); end
end
end
