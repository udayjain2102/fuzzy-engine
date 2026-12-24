function results = run_scenarios(which, p)
% RUN_SCENARIOS  Run the driving tests with no menus, prompts or plots.
%   results = run_scenarios()          all four: .accel .brake .hill .wet
%   results = run_scenarios('brake')   just one
%   results = run_scenarios('all', p)  another car, e.g. p = vehicle_params('m2')
if nargin < 1, which = 'all'; end
if nargin < 2, p = vehicle_params(); end
mu_wet = 0.5;                       % peak friction on wet asphalt
kmh = 1/3.6;
want = @(name) any(strcmp(which, {'all', name}));
if ~any(strcmp(which, {'all','accel','brake','hill','wet'}))
    error('Unknown scenario "%s". Use all, accel, brake, hill or wet.', which);
end

if want('accel')
    log = simulate_run(p, 0, 1, 0, 0, p.mu, struct('v', 60*kmh));
    r = common(log, 'Acceleration Test (0-60 km/h)');
    r.time_to_60 = log.t(end);
    r.distance   = log.x(end);
    r.avg_accel  = log.v(end)/log.t(end);
    r.max_accel  = max(log.a);
    r.force_log  = p.m*log.a;
    fprintf('0-60 km/h: %.2f s in %.1f m (average %.2f m/s^2)\n', r.time_to_60, r.distance, r.avg_accel);
    results.accel = r;
end

if want('brake') || want('wet')
    dry = stop_from_50(p, p.mu, 'Braking Distance Test');
end
if want('brake')
    fprintf('50-0 km/h dry (mu = %.2f): %.2f m in %.2f s, average %.2f g, %d ABS releases\n', ...
        p.mu, dry.braking_distance, dry.braking_time, dry.avg_decel/p.g, dry.abs_interventions);
    results.brake = dry;
end

if want('hill')
    log = simulate_run(p, 10, 1, 0, 15, p.mu, struct('x', 100));
    r = common(log, 'Hill Climb Test (15 deg, 100 m)');
    r.completed   = log.finished;
    r.climb_time  = log.t(end);
    r.final_speed = log.v(end)/kmh;
    r.avg_speed   = log.x(end)/log.t(end)/kmh;
    r.power_log   = log.power/1000;             % kW at the road
    r.avg_power   = mean(r.power_log);
    r.max_power   = max(r.power_log);
    if r.completed
        fprintf('15 deg hill, 100 m from 36 km/h: %.2f s, leaves at %.1f km/h, average %.1f kW\n', ...
            r.climb_time, r.final_speed, r.avg_power);
    else
        fprintf('15 deg hill: did NOT finish, reached %.1f m\n', log.x(end));
    end
    results.hill = r;
end

if want('wet')
    r = stop_from_50(p, mu_wet, 'Wet Road Braking Test');
    r.wet_distance = r.braking_distance;
    r.dry_distance = dry.braking_distance;
    r.distance_increase = 100*(r.wet_distance/r.dry_distance - 1);
    fprintf('50-0 km/h wet (mu = %.2f): %.2f m, %.0f%% longer than dry, %d ABS releases\n', ...
        mu_wet, r.wet_distance, r.distance_increase, r.abs_interventions);
    results.wet = r;
end
end


function r = stop_from_50(p, mu, name)
log = simulate_run(p, 50/3.6, 0, 1, 0, mu, struct('v', 0));
r = common(log, name);
r.initial_speed     = 50;
r.braking_time      = log.t(end);
r.braking_distance  = log.x(end);
r.avg_decel         = (50/3.6)/log.t(end);
r.max_decel         = max(-log.a);
r.abs_interventions = log.abs_count;
r.decel_log         = -log.a;
r.slip_log          = log.slip_front;
end


function r = common(log, name)
r.test_name    = name;
r.time_log     = log.t;
r.distance_log = log.x;
r.speed_log    = log.v*3.6;                     % km/h
r.accel_log    = log.a;
end
