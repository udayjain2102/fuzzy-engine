function s = vehicle_state(v0, p)
% VEHICLE_STATE  Starting state for vehicle_step: moving at v0 (m/s), wheels rolling.
s.t = 0;  s.x = 0;  s.v = v0;  s.a = 0;
s.gear = find(v0/p.r*30/pi*p.ratios <= p.rpm(end), 1);   % lowest gear under the redline
if isempty(s.gear), s.gear = numel(p.ratios); end
s.shift_left = 0;               % seconds of the current gear change remaining
s.w = [1 1]*v0/p.r;             % wheel speed, front and rear (rad/s)
s.pressure = [0 0];             % brake pressure, 0..1
s.abs_active = [false false];
s.abs_count = 0;                % number of ABS pressure releases
end
