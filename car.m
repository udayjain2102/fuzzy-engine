function car_builder
% CAR_BUILDER  Base Simulink model: one integrator and the longitudinal force balance.
% Constants come from vehicle_params. The car is held in 2nd gear with constant peak
% torque, so the model is only valid below the 2nd-gear redline (about 97 km/h).
% NOT RUN: written without access to Simulink. vehicle_step.m is the tested model.
model = 'full_car';


if ~bdIsLoaded(model)
    if exist([model '.slx'],'file')
        load_system(model);
    else
        new_system(model);
        save_system(model);
        load_system(model);
    end
end
open_system(model);


p = vehicle_params();
m = p.m;  g = p.g;  Cr = p.Cr;
dragGain = 0.5*p.rho*p.Cd*p.A;
max_drive = max(p.torque)*p.ratios(2)*p.eta/p.r;   % N at the road, full throttle, 2nd gear
max_brake = p.mu*m*g;                              % N, the most the tyres can give


ensureBlock([model '/Integrator'],'simulink/Continuous/Integrator');
set_param([model '/Integrator'],'LimitOutput','on',...
    'LowerSaturationLimit','0','UpperSaturationLimit','inf');   % brakes cannot reverse the car
ensureBlock([model '/v2'],'simulink/Math Operations/Product');

ensureBlock([model '/DragGain'],'simulink/Math Operations/Gain');
set_param([model '/DragGain'],'Gain',num2str(dragGain));

ensureBlock([model '/AccelGain'],'simulink/Math Operations/Gain');
set_param([model '/AccelGain'],'Gain',num2str(1/m));

ensureBlock([model '/Sum'],'simulink/Math Operations/Sum');
set_param([model '/Sum'],'Inputs','+----');   % drive - drag - roll - brake - slope

ensureBlock([model '/Scope'],'simulink/Sinks/Scope');

ensureBlock([model '/Froll'],'simulink/Sources/Constant');
set_param([model '/Froll'],'Value',num2str(m*g*Cr));

ensureBlock([model '/Slope_deg'],'simulink/Sources/Constant');
set_param([model '/Slope_deg'],'Value','5');

ensureBlock([model '/SlopeToRad'],'simulink/Math Operations/Gain');
set_param([model '/SlopeToRad'],'Gain','pi/180');

ensureBlock([model '/sin'], ...
    'simulink/Math Operations/Trigonometric Function');

ensureBlock([model '/SlopeForce'],'simulink/Math Operations/Gain');
set_param([model '/SlopeForce'],'Gain',num2str(m*g));

ensureBlock([model '/ThrottleGain'],'simulink/Math Operations/Gain');
set_param([model '/ThrottleGain'],'Gain',num2str(max_drive));

ensureBlock([model '/BrakeGain'],'simulink/Math Operations/Gain');
set_param([model '/BrakeGain'],'Gain',num2str(max_brake));

ensureBlock([model '/ThrottleStep'],        'simulink/Sources/Step');
set_param([model '/ThrottleStep'],'Time','1','After','0.6');

ensureBlock([model '/BrakeStep'],           'simulink/Sources/Step');
set_param([model '/BrakeStep'],'Time','8','After','0.7');


safe_line(model,'Integrator/1','v2/1');
safe_line(model,'Integrator/1','v2/2');   % v*v, because drag grows with speed squared
safe_line(model,'v2/1','DragGain/1');

safe_line(model,'DragGain/1','Sum/2');
safe_line(model,'Froll/1','Sum/3');

safe_line(model,'Slope_deg/1','SlopeToRad/1');
safe_line(model,'SlopeToRad/1','sin/1');
safe_line(model,'sin/1','SlopeForce/1');
safe_line(model,'SlopeForce/1','Sum/5');

safe_line(model,'Sum/1','AccelGain/1');
safe_line(model,'AccelGain/1','Integrator/1');
safe_line(model,'Integrator/1','Scope/1');

% pedals wiring
safe_line(model,'ThrottleStep/1','ThrottleGain/1');
safe_line(model,'BrakeStep/1','BrakeGain/1');

safe_line(model,'ThrottleGain/1','Sum/1');
safe_line(model,'BrakeGain/1','Sum/4');

save_system(model);

end


function ensureBlock(path,type)
    if ~isBlock(path)
        add_block(type,path,'MakeNameUnique','off');
    end
end

function ok = isBlock(path)
    try
        get_param(path,'Handle');
        ok = true;
    catch
        ok = false;
    end
end

function safe_line(model,src,dst)
    try
        add_line(model,src,dst,'autorouting','on');
    catch
        % line exists — ignore
    end
end
