function p = vehicle_params(name)
% VEHICLE_PARAMS  The one place where car data lives. SI units throughout.
%   p = vehicle_params()          generic 1200 kg compact sedan (used by all demos)
%   p = vehicle_params('miata')   2016 Mazda MX-5 Miata, 6-speed manual
%   p = vehicle_params('gti')     2022 VW Golf GTI, 6-speed manual
%   p = vehicle_params('m2')      2025 BMW M2, 6-speed manual
%
% [P] = published by the maker or the road test   [T] = third-party listing
% [A] = assumed.  VALIDATION.md gives the source of every value.

if nargin < 1, name = 'sedan'; end

% ---------- values shared by every car ----------
p.g    = 9.81;      % gravity (m/s^2)
p.rho  = 1.225;     % air density, sea level 15 C (kg/m^3)
p.Cr   = 0.015;     % rolling resistance coefficient [A]
p.eta  = 0.90;      % driveline efficiency [A]
p.J_axle   = 2.0;   % spin inertia of the two wheels on one axle (kg m^2) [A]
p.J_engine = 0.15;  % engine + flywheel inertia (kg m^2) [A]
p.launch_rpm = 3600;% clutch slips to hold this speed off the line; Miata [P], others [A]
p.shift_time = 0.4; % no drive force while changing gear (s) [A]

% Tyre curve: mu(slip) = mu_peak * sin(C*atan(B*slip)), a short "Magic Formula".
% These B and C put the peak at 12% slip and a locked wheel at 78% of the peak [A]
p.tyre_B = 14;
p.tyre_C = 1.5;

% Brakes: at full pedal the hardware could ask for 1.5 g, so tyres are the limit [A]
p.brake_capacity_g = 1.5;
p.brake_front_share = 0.70;  % [A]
p.pressure_rate = 10;    % brake pressure change, full-scale per second [A]
p.abs_on = true;
p.abs_release_slip = 0.15;  % ABS lets pressure off above this slip...
p.abs_apply_slip   = 0.10;  % ...and puts it back below this slip [A]
p.abs_min_speed = 1.5;      % ABS switches off near standstill (m/s) [A]

driver = 80;        % driver + test gear added to the published car weight (kg) [A]
lb = 0.45359237;  lbft = 1.3558179;  hp = 745.69987;

switch lower(name)
    case 'sedan'
        % Mass, Cd, area, Cr, wheel radius and wheelbase are the project's original
        % numbers. Engine and gears are typical of a 1.6 L compact, not one real car.
        p.name = 'Generic compact sedan';
        p.m = 1200;  p.Cd = 0.32;  p.A = 2.2;
        p.r = 0.30;  p.L = 2.7;    p.h = 0.55;
        p.front_share = 0.60;      p.driven = 'front';
        p.ratios = [3.45 1.95 1.30 0.97 0.78] * 3.9;   % gearbox * final drive
        [p.rpm, p.torque] = engine_curve(160, 4000, 4400, 90e3, 6000, 6500);
        p.mu = 0.90;               % dry asphalt, ordinary tyres

    case 'miata'
        p.name = '2016 Mazda MX-5 Miata (manual)';
        p.m = 2309*lb + driver;                        % Edmunds scales [P]
        p.Cd = 0.35;                                   % estimate [T]; Mazda leaves it blank
        p.A = 0.86 * 1.735 * 1.240;                    % 0.86*width*height [A]
        p.r = rolling_radius(205, 45, 17);             % 205/45R17, Club trim [P]
        p.L = 2.309;  p.h = 0.38*1.240;                % wheelbase [P], CG = 38% of height [A]
        p.front_share = 0.53;  p.driven = 'rear';      % [P]
        p.ratios = [5.087 2.991 2.035 1.594 1.286 1.000] * 2.866;              % [P]
        [p.rpm, p.torque] = engine_curve(148*lbft, 4600, 4600, 155*hp, 6000, 6800); % [P]
        p.mu = 0.90;                                   % Edmunds skidpad, g [P]

    case 'gti'
        p.name = '2022 VW Golf GTI (manual)';
        p.m = 3192*lb + driver;                        % Edmunds scales [P]
        p.Cd = 0.31;                                   % Carfolio [T]
        p.A = 0.86 * 1.789 * 1.463;                    % 0.86*width*height [A]
        p.r = rolling_radius(225, 40, 18);             % S/SE size; test car's size not stated [A]
        p.L = 2.631;  p.h = 0.38*1.463;                % wheelbase [T]; height unsourced [A]
        p.front_share = 0.62;  p.driven = 'front';     % share [T]
        p.ratios = [[3.77 2.09 1.48 1.09]*3.45, [1.10 0.91]*2.76];  % finals [P], gears [T]
        corner = 241*hp / (273*lbft) * 30/pi;          % rpm where torque and power limits meet
        [p.rpm, p.torque] = engine_curve(273*lbft, 1750, corner, 241*hp, 5000, 6500); % [P]; redline [T]
        p.mu = 0.96;                                   % Edmunds skidpad, g [P]

    case 'm2'
        p.name = '2025 BMW M2 (manual)';
        p.m = 3748*lb + driver;                        % Edmunds scales [P]
        p.Cd = 0.34;  p.A = 2.28;                      % BMW [P]
        p.r = rolling_radius(285, 30, 20);             % driven (rear) tyre, BMW [P]
        p.L = 2.747;  p.h = 0.38*1.403;                % BMW [P], CG = 38% of height [A]
        p.front_share = 0.521;  p.driven = 'rear';     % share [T]
        p.ratios = [4.110 2.315 1.542 1.179 1.000 0.846] * 3.462;              % BMW [P]
        [p.rpm, p.torque] = engine_curve(550, 2650, 6130, 353e3, 6250, 7200);  % BMW [P]; redline [T]
        p.J_engine = 0.20;                             % bigger six-cylinder engine [A]
        p.mu = 1.07;                                   % Edmunds skidpad, g [P]

    otherwise
        error('Unknown vehicle "%s". Use sedan, miata, gti or m2.', name);
end
end


function [rpm, torque] = engine_curve(T_max, rpm_lo, rpm_hi, P_max, rpm_P, redline)
% Full-throttle torque built only from the published peaks: rises to T_max at rpm_lo,
% stays flat to rpm_hi, falls to the peak-power point, then holds power to the redline.
% The start of the curve, 60% of T_max at 1000 rpm, is an assumption.
w = pi/30;                                  % rpm -> rad/s
rpm    = [1000,      rpm_lo, rpm_hi, rpm_P,           redline];
torque = [0.6*T_max, T_max,  T_max,  P_max/(rpm_P*w), P_max/(redline*w)];
[rpm, keep] = unique(rpm);                  % rpm_lo = rpm_hi for a single torque peak
torque = torque(keep);
end


function r = rolling_radius(width_mm, aspect, rim_in)
% Tyre radius from its size code; 0.97 allows for the tyre squashing under load [A]
r = 0.97 * (rim_in*25.4/2 + width_mm*aspect/100) / 1000;
end
