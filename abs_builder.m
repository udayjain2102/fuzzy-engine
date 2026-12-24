function abs_builder
% ABS_BUILDER  Ideal ABS: the brakes can ask for more than the tyres can give, and the
% saturation block holds the force at the friction limit. Real wheel slip needs a wheel
% speed state; that version is in vehicle_step.m.
% Run car first. NOT RUN: written without access to Simulink.

model = 'full_car';
open_system(model);

p = vehicle_params();
set_param([model '/BrakeGain'],'Gain',num2str(p.brake_capacity_g*p.m*p.g));

ensureBlock([model '/ABSLimit'],'simulink/Discontinuities/Saturation');
set_param([model '/ABSLimit'],'LowerLimit','0','UpperLimit',num2str(p.mu*p.m*p.g));

unwire(model,'BrakeGain/1','Sum/4');
safe_line(model,'BrakeGain/1','ABSLimit/1');
safe_line(model,'ABSLimit/1','Sum/4');

save_system(model);

end



function ensureBlock(path,type)
    try, get_param(path,'Handle');
    catch, add_block(type,path,'MakeNameUnique','off');
    end
end

function safe_line(model,src,dst)
    try, add_line(model,src,dst,'autorouting','on');
    catch, end
end

function unwire(model,src,dst)
    try, delete_line(model,src,dst);
    catch, end
end
