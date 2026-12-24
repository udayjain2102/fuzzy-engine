function animate_car_3d()
% ANIMATE_CAR_3D - 3D animation of a 20 s drive up a 5 degree slope
% Throttle 60% from 1 s, brake 70% from 8 s. Uses vehicle_step.m; no Simulink needed.

disp(' Starting manual simulation with animation...');

% Get initial conditions and parameters
p = vehicle_params();
state = vehicle_state(0, p);
stopTime = 20;
dt = 0.02;  % time step
time = 0:dt:stopTime;
N = length(time);

% Initialize arrays
position = zeros(N,1);
speed = zeros(N,1);
accel = zeros(N,1);

% Create 3D figure first
fig = figure('Name', '3D Car Animation - Live', 'Color', 'w', 'Position', [100 100 1200 700]);
ax = axes('Parent', fig);
hold on; grid on; axis equal;
view(3);
xlabel('X Position (m)', 'FontSize', 12); 
ylabel('Y (m)', 'FontSize', 12); 
zlabel('Z (m)', 'FontSize', 12);
set(ax, 'Color', [0.7 0.9 1]);

% Draw road
roadX = [0 600 600 0];
roadY = [-2 -2 6 6];
roadZ = [0 0 0 0];
patch(roadX, roadY, roadZ, [0.3 0.3 0.3], 'EdgeColor', 'none');

% Road lines
for x = 0:10:600
    plot3([x x], [2 2], [0.05 0.05], 'y--', 'LineWidth', 2);
end

% Car dimensions
carLength = 4;
carWidth = 2;
carHeight = 1.5;
wheelRadius = 0.4;

% Create car body
carVerts = [0 0 wheelRadius; carLength 0 wheelRadius; 
            carLength carWidth wheelRadius; 0 carWidth wheelRadius;
            0 0 wheelRadius+carHeight; carLength 0 wheelRadius+carHeight;
            carLength carWidth wheelRadius+carHeight; 0 carWidth wheelRadius+carHeight];
carFaces = [1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8; 1 2 3 4; 5 6 7 8];
carBody = patch('Vertices', carVerts, 'Faces', carFaces, ...
                'FaceColor', 'red', 'EdgeColor', 'k', 'LineWidth', 2);

% Create wheels
theta = linspace(0, 2*pi, 20);
wheelX = wheelRadius * cos(theta);
wheelY = wheelRadius * sin(theta) * 0.3;
wheelZ = wheelRadius * sin(theta);

wheel1 = patch(wheelX*0+0.8, wheelY+0.5, wheelZ+wheelRadius, 'black', 'EdgeColor', 'none');
wheel2 = patch(wheelX*0+carLength-0.8, wheelY+0.5, wheelZ+wheelRadius, 'black', 'EdgeColor', 'none');
wheel3 = patch(wheelX*0+0.8, wheelY+carWidth-0.5, wheelZ+wheelRadius, 'black', 'EdgeColor', 'none');
wheel4 = patch(wheelX*0+carLength-0.8, wheelY+carWidth-0.5, wheelZ+wheelRadius, 'black', 'EdgeColor', 'none');

xlim([0 50]); ylim([-2 6]); zlim([0 3]);

slope_rad = 5 * pi/180;

% Simple simulation loop with live animation
updateInterval = 10; % Update display every N steps
for i = 2:N
    t = time(i);
    
    % Throttle and brake inputs (step functions)
    if t < 1
        throttle = 0;
    else
        throttle = 0.6;
    end
    
    if t < 8
        brake = 0;
    else
        brake = 0.7;
    end
    
    % Physics: one shared function
    state = vehicle_step(state, throttle, brake, slope_rad, p.mu, dt, p);
    accel(i) = state.a;
    speed(i) = state.v;
    position(i) = state.x;
    
    % Update animation every few steps
    if mod(i, updateInterval) == 0
        pos = position(i);
        spd = speed(i);
        
        % Update car body
        newVerts = carVerts;
        newVerts(:,1) = newVerts(:,1) + pos;
        set(carBody, 'Vertices', newVerts);
        
        % Update wheels
        set(wheel1, 'XData', wheelX + pos + 0.8);
        set(wheel2, 'XData', wheelX + pos + carLength - 0.8);
        set(wheel3, 'XData', wheelX + pos + 0.8);
        set(wheel4, 'XData', wheelX + pos + carLength - 0.8);
        
        % Update camera
        xlim([pos-5, pos+45]);
        
        % Update title
        title(sprintf('Time: %.1fs | Speed: %.1f m/s (%.1f km/h)', ...
                      t, spd, spd*3.6), 'FontSize', 14, 'FontWeight', 'bold');
        
        drawnow;
    end
end

title(' Simulation Complete!', 'FontSize', 16, 'Color', 'green', 'FontWeight', 'bold');
disp('✔ Animation complete!');
disp(['Final position: ' num2str(position(end)) ' m']);
disp(['Final speed: ' num2str(speed(end)) ' m/s']);
end
