function test_vehicle_model()
% TEST_VEHICLE_MODEL  Checks the physics against answers worked out by hand.
% Run:  octave-cli --eval test_vehicle_model      (or type its name in MATLAB)
% Stops with an error, and a non-zero exit code, at the first failure.

p = vehicle_params();
g = p.g;  W = p.m*g;
bare = p;  bare.Cd = 0;  bare.Cr = 0;           % no drag or rolling, for hand formulas
bare.pressure_rate = 1e6;                       % brakes that bite instantly
m_wheels = 2*p.J_axle/p.r^2;
v0 = 100/3.6;
stop = struct('v', 0);

% 1. Gentle braking: d = v^2/(2a). 20% pedal of 1.5 g hardware is 0.3*W at the wheels,
%    and it has to slow the wheels as well as the car.
%    Uses a 0.25 ms step: the implicit wheel update adds an error that shrinks with the step.
log = simulate_run(bare, v0/2, 0, 0.2, 0, p.mu, stop, 0.00025);
a = 0.3*W/(p.m + m_wheels);
near('gentle stop distance', log.x(end), (v0/2)^2/(2*a), 0.01);
check('no ABS in a gentle stop', log.abs_count == 0);

% 2. Locked wheels: d = v^2/(2*mu_slide*g)
locked = bare;  locked.abs_on = false;
log_locked = simulate_run(locked, v0, 0, 1, 0, p.mu, stop);
mu_slide = p.mu * sin(p.tyre_C*atan(p.tyre_B));
near('locked-wheel stop distance', log_locked.x(end), v0^2/(2*mu_slide*g), 0.01);
check('wheel really locks', log_locked.slip_front(round(end/2)) > 0.99);

% 3. ABS: cannot beat d = v^2/(2*mu*g), must beat locked wheels, on dry and wet roads
for mu = [p.mu 0.5]
    log = simulate_run(bare, v0, 0, 1, 0, mu, stop);
    best = v0^2/(2*mu*g);
    lock = simulate_run(locked, v0, 0, 1, 0, mu, stop);
    check(sprintf('ABS stop at mu %.1f: %.1f m, between %.1f and %.1f', mu, log.x(end), ...
        best, lock.x(end)), log.x(end) > best && log.x(end) < lock.x(end));
    check('ABS keeps the wheel turning above 5 m/s', max(log.slip_front(log.v > 5)) < 0.5);
    check('brake force never exceeds mu*W', max(log.F_brake) <= mu*W*(1 + 1e-9));
end

% 4. Traction-limited launch with load transfer: a = mu*g*share/(1 -+ mu*h/L)
strong = bare;  strong.torque = 20*p.torque;
strong.driven = 'rear';
log = simulate_run(strong, 0, 1, 0, 0, p.mu, struct('x', 2));
near('rear-drive launch', log.a(end), p.mu*g*(1-p.front_share)/(1 - p.mu*p.h/p.L), 0.001);
strong.driven = 'front';
log = simulate_run(strong, 0, 1, 0, 0, p.mu, struct('x', 2));
near('front-drive launch', log.a(end), p.mu*g*p.front_share/(1 + p.mu*p.h/p.L), 0.001);

% 5. Coasting: x = M/(2k) * ln((k*v0^2 + R)/(k*v1^2 + R))
log = simulate_run(p, v0, 0, 0, 0, p.mu, struct('v', v0/2));
k = 0.5*p.rho*p.Cd*p.A;  R = p.Cr*W;  v1 = log.v(end);
near('coast-down distance', log.x(end), (p.m + m_wheels)/(2*k)*log_ratio(k,R,v0,v1), 0.001);

% 6. Top speed: engine power * efficiency = (drag + rolling) * v
v_top = fzero(@(v) 90e3*p.eta - (k*v^2 + R)*v, [20 100]);
one_gear = p;  one_gear.ratios = 6250*pi/30*p.r/v_top;   % inside the constant-power range
s = vehicle_step(vehicle_state(0.98*v_top, one_gear), 1, 0, 0, p.mu, 60, one_gear);
near('top speed', s.v, v_top, 0.002);

% 7. Energy: work done = kinetic energy gained + losses
log = simulate_run(p, 0, 1, 0, 5, p.mu, struct('v', v0));
v_mid = ([0; log.v(1:end-1)] + log.v)/2;  dt = diff([0; log.t]);
work = sum(log.F_drive .* v_mid .* dt);
loss = sum((log.F_drag + log.F_roll + log.F_grade) .* v_mid .* dt);
near('energy uphill at full throttle', work, 0.5*p.m*log.v(end)^2 + loss, 0.005);
check('power at the road <= engine power * efficiency', max(log.power) <= 90e3*p.eta*1.001);
log = simulate_run(p, v0, 0, 1, 0, p.mu, stop);
v_mid = ([v0; log.v(1:end-1)] + log.v)/2;  dt = diff([0; log.t]);
heat = sum((log.F_brake + log.F_drag + log.F_roll) .* v_mid .* dt);
near('energy in an ABS stop', heat, 0.5*p.m*v0^2, 0.005);

% 8. The answer must not depend on the time step
coarse = simulate_run(p, v0, 0, 1, 0, p.mu, stop, 0.001);
fine   = simulate_run(p, v0, 0, 1, 0, p.mu, stop, 0.00025);
near('stop distance, 1 ms vs 0.25 ms', coarse.x(end), fine.x(end), 0.005);
a1 = simulate_run(p, 0, 1, 0, 0, p.mu, struct('v', v0), 0.005);
a2 = simulate_run(p, 0, 1, 0, 0, p.mu, struct('v', v0), 0.001);
near('0-100 km/h, 5 ms vs 1 ms', a1.t(end), a2.t(end), 0.005);

% 9. A parked car stays parked
s = vehicle_step(vehicle_state(0, p), 0, 1, 10*pi/180, p.mu, 1, p);
check('brakes hold the car on a 10 deg hill', s.v == 0 && s.x == 0);

% 10. The non-interactive scenarios all finish, with believable numbers.
%     (The original code gave 0.01 s, 0.00 m and 9893 km/h here.)
r = run_scenarios();
check('0-60 km/h takes 3 to 8 s', r.accel.time_to_60 > 3 && r.accel.time_to_60 < 8);
check('50-0 km/h takes 10 to 15 m', r.brake.braking_distance > 10 && r.brake.braking_distance < 15);
check('hill climb finishes under 100 km/h', r.hill.completed && r.hill.final_speed < 100);
near('wet/dry stopping ratio follows 1/mu', r.wet.wet_distance/r.wet.dry_distance, p.mu/0.5, 0.05);

fprintf('\nALL TESTS PASSED\n');
end


function y = log_ratio(k, R, v0, v1)
y = log((k*v0^2 + R)/(k*v1^2 + R));
end


function near(name, got, expected, tol)
check(sprintf('%s: %.4g, expected %.4g (%+.2f%%)', name, got, expected, 100*(got/expected - 1)), ...
    abs(got/expected - 1) <= tol);
end


function check(name, ok)
if ~ok, error('FAILED  %s', name); end
fprintf('ok  %s\n', name);
end
