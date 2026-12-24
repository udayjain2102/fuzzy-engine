function drivetrain_builder
% DRIVETRAIN_BUILDER  Replace car.m's single drive-force gain with torque * gearing.
% Run car first. NOT RUN: written without access to Simulink.

model = 'full_car';
open_system(model);

p = vehicle_params();
set_param([model '/ThrottleGain'],'Gain','1');     % pedal 0..1, torque comes next

ensureBlock([model '/EngineGain'],'simulink/Math Operations/Gain');
set_param([model '/EngineGain'],'Gain',num2str(max(p.torque)));

unwire(model,'ThrottleGain/1','Sum/1');
safe_line(model,'ThrottleGain/1','EngineGain/1');


ensureBlock([model '/GearGain'],'simulink/Math Operations/Gain');
set_param([model '/GearGain'],'Gain',num2str(p.ratios(2)*p.eta/p.r));

safe_line(model,'EngineGain/1','GearGain/1');


safe_line(model,'GearGain/1','Sum/1');

save_system(model);

end


function ensureBlock(path,type)
    try
        get_param(path,'Handle');
    catch
        add_block(type,path,'MakeNameUnique','off');
    end
end

function safe_line(model,src,dst)
    try
        add_line(model,src,dst,'autorouting','on');
    catch
    end
end

function unwire(model,src,dst)
    try, delete_line(model,src,dst);
    catch, end
end
