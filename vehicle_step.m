function [s, out] = vehicle_step(s, throttle, brake, grade, mu, dt, p)
% VEHICLE_STEP  Move the car forward by dt seconds in a straight line.
%   s         state from vehicle_state (position, speed, gear, wheel speeds...)
%   throttle  0..1     brake  0..1 (braking overrides the throttle)
%   grade     road slope (rad, uphill positive)     mu  peak tyre-road friction
%   out       forces etc. at the end of the step, for dashboards and logs
%
% Every script in this project uses this function. Newton's second law:
%   m*a = drive - brake - drag - rolling - m*g*sin(grade)
% and no tyre force may exceed mu * (load on that axle).

% Small internal steps: the wheels react in milliseconds under braking.
if brake > 0, h_max = 0.001; else, h_max = 0.005; end
n = max(1, ceil(dt/h_max - 1e-9));
h = dt/n;
for k = 1:n
    [s, out] = small_step(s, throttle, brake, grade, mu, h, p);
end
end


function [s, out] = small_step(s, throttle, brake, grade, mu, h, p)
W = p.m * p.g;

% --- 1. Forces that always resist motion
F_drag  = 0.5 * p.rho * p.Cd * p.A * s.v^2;
F_roll  = p.Cr * W * cos(grade);
F_grade = W * sin(grade);
F_resist = F_drag + F_roll + F_grade;

% --- 2. Load on each axle: static share, then acceleration and slope shift load rearward
shift = p.h/p.L * (p.m*s.a + W*sin(grade));
N_front = min(max(W*cos(grade)*p.front_share - shift, 0), W*cos(grade));
N = [N_front, W*cos(grade) - N_front];
driven = 1 + strcmp(p.driven, 'rear');          % index into N: 1 front, 2 rear

m_wheels = 2*p.J_axle/p.r^2;                    % spinning wheels act like extra mass
F_drive = 0;  F_brake = 0;  slip = [0 0];  power = 0;  traction_limited = false;

if brake > 0
    % --- 3a. Braking: each axle has its own wheel speed, so slip is a real quantity
    s.shift_left = 0;
    F = [0 0];
    share = [p.brake_front_share, 1 - p.brake_front_share];
    for i = 1:2
        slip(i) = min(max((s.v - s.w(i)*p.r) / max(s.v, 0.1), 0), 1);  % 0 rolling, 1 locked

        % ABS: release when the tyre is past its peak, re-apply when it has recovered
        if p.abs_on && s.v > p.abs_min_speed
            if slip(i) > p.abs_release_slip && ~s.abs_active(i)
                s.abs_active(i) = true;
                s.abs_count = s.abs_count + 1;
            elseif slip(i) < p.abs_apply_slip
                s.abs_active(i) = false;
            end
        else
            s.abs_active(i) = false;
        end
        target = brake * ~s.abs_active(i);
        change = min(max(target - s.pressure(i), -p.pressure_rate*h), p.pressure_rate*h);
        s.pressure(i) = s.pressure(i) + change;
        T_brake = s.pressure(i) * share(i) * p.brake_capacity_g * W * p.r;

        % Tyre force from slip, and how steeply it changes with slip
        angle = p.tyre_C * atan(p.tyre_B*slip(i));
        F(i)  = mu * N(i) * sin(angle);
        slope = mu * N(i) * cos(angle) * p.tyre_C*p.tyre_B / (1 + (p.tyre_B*slip(i))^2);

        % Wheel: J*dw/dt = F*r - T_brake. The (1 + h*stiff) divisor is a linearised
        % implicit Euler step; plain Euler is unstable because the tyre is so stiff.
        stiff = max(slope, 0) * p.r^2 / (p.J_axle * max(s.v, 0.1));
        s.w(i) = s.w(i) + h*(F(i)*p.r - T_brake)/p.J_axle / (1 + h*stiff);
        s.w(i) = min(max(s.w(i), 0), s.v/p.r);
    end
    F_brake = sum(F);
    a = -(F_brake + F_resist) / p.m;
else
    s.pressure = [0 0];  s.abs_active = [false false];

    % --- 3b. Gearbox: up at the redline, down once the lower gear is well inside it
    wheel_rpm = s.v/p.r * 30/pi;
    redline = p.rpm(end);
    if s.shift_left <= 0
        if wheel_rpm*p.ratios(s.gear) > redline && s.gear < numel(p.ratios)
            s.gear = s.gear + 1;  s.shift_left = p.shift_time;
        elseif s.gear > 1 && wheel_rpm*p.ratios(s.gear-1) < 0.8*redline
            s.gear = s.gear - 1;  s.shift_left = p.shift_time;
        end
    end

    a = -F_resist / (p.m + m_wheels);           % coasting, or clutch in during a shift
    if s.shift_left > 0
        s.shift_left = s.shift_left - h;
    elseif throttle > 0 && wheel_rpm*p.ratios(s.gear) <= redline
        % --- 3c. Engine -> gearbox -> wheels
        ratio = p.ratios(s.gear);
        rpm = max(wheel_rpm*ratio, p.launch_rpm);    % clutch slips when pulling away
        clutch_slipping = rpm > wheel_rpm*ratio;
        T_engine = throttle * interp1(p.rpm, p.torque, rpm);
        F_engine = T_engine * ratio * p.eta / p.r;

        m_spin = m_wheels;                      % spinning parts the engine must speed up
        if ~clutch_slipping, m_spin = m_spin + p.J_engine*ratio^2/p.r^2; end
        a = (F_engine - F_resist) / (p.m + m_spin);
        F_drive = F_engine - m_spin*a;          % what is left at the road

        % --- 3d. Traction limit: the driven tyres can only push with mu*N
        if F_drive > mu*N(driven)
            traction_limited = true;
            F_drive = mu*N(driven);
            a = (F_drive - F_resist) / p.m;
        end
        power = F_drive * s.v;
    end
end

% --- 4. Integrate. The brakes and rolling resistance can stop the car, not reverse it.
v_new = max(s.v + a*h, 0);
if brake > 0 && v_new < 0.001, v_new = 0; end   % static friction takes over from slip
s.x = s.x + 0.5*(s.v + v_new)*h;
s.a = (v_new - s.v)/h;
s.v = v_new;
s.t = s.t + h;
if brake == 0, s.w = [1 1]*s.v/p.r; end         % no braking: wheels roll without slip

out.F_drive = F_drive;  out.F_brake = F_brake;  out.F_drag = F_drag;
out.F_roll  = F_roll;   out.F_grade = F_grade;
out.F_net   = p.m * s.a;
out.slip    = slip;                             % [front rear]
out.power   = power;                            % at the road (W)
out.rpm     = max(s.v/p.r*30/pi*p.ratios(s.gear), 1000);   % 1000 = idle, display only
out.traction_limited = traction_limited;
end
