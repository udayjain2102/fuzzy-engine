function log = simulate_run(p, v0, throttle, brake, grade_deg, mu, stop_at, dt)
% SIMULATE_RUN  Hold the pedals still and log until a stop condition or 120 s.
%   stop_at.v  stop when this speed is reached (m/s; 0 = standstill)
%   stop_at.x  stop when this distance is reached (m)
% log holds column vectors t, x, v, a, gear, slip_front and the forces, plus
% log.finished (false if it timed out or stalled) and log.abs_count.
if nargin < 8, dt = 0.005; if brake > 0, dt = 0.001; end, end
s = vehicle_state(v0, p);
speeding_up = isfield(stop_at, 'v') && stop_at.v > v0;
n_max = ceil(120/dt);
names = {'t','x','v','a','gear','slip_front','F_drive','F_brake','F_drag','F_roll','F_grade','power'};
data = zeros(n_max, numel(names));
log.finished = false;
for i = 1:n_max
    [s, o] = vehicle_step(s, throttle, brake, grade_deg*pi/180, mu, dt, p);
    data(i,:) = [s.t, s.x, s.v, s.a, s.gear, o.slip(1), ...
                 o.F_drive, o.F_brake, o.F_drag, o.F_roll, o.F_grade, o.power];
    reached_v = isfield(stop_at,'v') && ((speeding_up && s.v >= stop_at.v) || (~speeding_up && s.v <= stop_at.v));
    reached_x = isfield(stop_at,'x') && s.x >= stop_at.x;
    if reached_v || reached_x, log.finished = true; break; end
    if s.v <= 0 && throttle == 0, break; end
end
for j = 1:numel(names), log.(names{j}) = data(1:i,j); end
log.abs_count = s.abs_count;
end
