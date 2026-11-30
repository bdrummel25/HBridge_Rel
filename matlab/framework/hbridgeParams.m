function params = hbridgeParams(ckt, dev)
%HBRIDGEPARAMS  Combine circuit settings and device states into the include-file parameters.
%
%   params = hbridgeParams(hbridgeCircuit(), deviceState());
%   res = sim.run(params);
%
%   Device fields become <FIELD>_<Name>, for example TJ_U5 and DVTO_U5. The schematic
%   passes these to the subcircuit of each instance.

devFields = {'TJ', 'DVTO', 'KP0', 'KILIM', 'DKD22', 'RDRIFT', 'RSPKG'};
params = ckt;
for k = 1:numel(dev)
    for j = 1:numel(devFields)
        v = dev(k).(devFields{j});
        if ~(isnumeric(v) && isscalar(v) && isfinite(v))
            error('hbridgeParams:value', '%s of %s must be a finite scalar.', devFields{j}, dev(k).Name);
        end
        params.([devFields{j} '_' dev(k).Name]) = v;
    end
end
if params.t_ps < 0 || params.t_ps >= (0.5*params.t_sw - params.t_dead + params.t_rf - params.t_dead)/2
    warning('hbridgeParams:tps', ['t_ps must be at least 0 and less than the start phase t_ph. ' ...
        'Otherwise the start-up does not begin in the middle of a half period.']);
end
end
