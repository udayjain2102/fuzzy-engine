function scenario_test_suite(choice)
% SCENARIO TESTING SUITE - Automated vehicle performance tests
% Tests: 0-60km/h, Braking, Hill Climb, Wet Road
% scenario_test_suite asks which test to run; scenario_test_suite(5) skips the question.
% For numbers only, with no plots, use run_scenarios.

clc;
disp('╔════════════════════════════════════════════╗');
disp('║  VEHICLE PERFORMANCE TESTING SUITE         ║');
disp('║  Mechanical Engineering Project            ║');
disp('╚════════════════════════════════════════════╝');
disp(' ');
disp('Available Tests:');
disp('  1. Acceleration Test (0-60 km/h)');
disp('  2. Braking Distance Test');
disp('  3. Hill Climb Performance');
disp('  4. Wet Road Handling');
disp('  5. Run All Tests');
disp('  6. Compare Vehicle Configurations');
disp(' ');

if nargin < 1, choice = input('Select test (1-6): '); end

switch choice
    case 1
        r = run_scenarios('accel');
        plot_acceleration_data(r.accel);
    case 2
        r = run_scenarios('brake');
        plot_braking_data(r.brake);
    case 3
        r = run_scenarios('hill');
        plot_hill_data(r.hill);
    case 4
        r = run_scenarios('wet');
        plot_wet_road_data(r.wet);
    case 5
        r = run_scenarios('all');
        create_summary_plots(r);
        export_results_to_csv(r);
    case 6
        compare_vehicles();
    otherwise
        disp('Invalid selection!');
        return;
end

end


function compare_vehicles()
% Three variants of the generic car. Torque and power are scaled together.
%        name          mass  Cd    engine scale
types = {'Sports Car', 1000, 0.30, 1.25;
         'Sedan',      1200, 0.32, 1.00;
         'SUV',        1800, 0.50, 1.125};
times = zeros(1,3);
disp('Acceleration Results (0-60 km/h):');
for k = 1:3
    p = vehicle_params();
    p.m = types{k,2};  p.Cd = types{k,3};  p.torque = p.torque*types{k,4};
    log = simulate_run(p, 0, 1, 0, 0, p.mu, struct('v', 60/3.6));
    times(k) = log.t(end);
    fprintf('  %-11s %.2f s\n', types{k,1}, times(k));
end

figure('Name', 'Vehicle Comparison', 'Color', 'w');
bar(times);
set(gca, 'XTickLabel', types(:,1));
ylabel('Time to 60 km/h (seconds)');
title('Acceleration Comparison');
grid on;

end


function plot_acceleration_data(results)
figure('Name', 'Acceleration Test Results', 'Color', 'w', 'Position', [100 100 1000 600]);

subplot(2,2,1);
plot(results.time_log, results.speed_log, 'b-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Speed (km/h)');
title('Speed vs Time');
grid on;

subplot(2,2,2);
plot(results.time_log, results.accel_log, 'r-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Acceleration (m/s²)');
title('Acceleration vs Time');
grid on;

subplot(2,2,3);
plot(results.time_log, results.force_log/1000, 'g-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Net Force (kN)');
title('Net Force vs Time');
grid on;

subplot(2,2,4);
plot(results.speed_log, results.accel_log, 'm-', 'LineWidth', 2);
xlabel('Speed (km/h)'); ylabel('Acceleration (m/s²)');
title('Acceleration vs Speed');
grid on;
end

function plot_braking_data(results)
figure('Name', 'Braking Test Results', 'Color', 'w', 'Position', [100 100 1000 600]);

subplot(2,2,1);
plot(results.time_log, results.speed_log, 'b-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Speed (km/h)');
title('Speed vs Time');
grid on;

subplot(2,2,2);
plot(results.distance_log, results.speed_log, 'r-', 'LineWidth', 2);
xlabel('Distance (m)'); ylabel('Speed (km/h)');
title('Speed vs Distance');
grid on;

subplot(2,2,3);
plot(results.time_log, results.decel_log, 'g-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Deceleration (m/s²)');
title('Deceleration vs Time');
grid on;

subplot(2,2,4);
text(0.2, 0.7, sprintf('Braking Distance: %.2f m', results.braking_distance), 'FontSize', 14);
text(0.2, 0.5, sprintf('Braking Time: %.2f s', results.braking_time), 'FontSize', 14);
text(0.2, 0.3, sprintf('Avg Deceleration: %.2f m/s²', results.avg_decel), 'FontSize', 14);
axis off;
title('Summary');
end

function plot_hill_data(results)
figure('Name', 'Hill Climb Test Results', 'Color', 'w', 'Position', [100 100 1000 600]);

subplot(2,2,1);
plot(results.distance_log, results.speed_log, 'b-', 'LineWidth', 2);
xlabel('Distance (m)'); ylabel('Speed (km/h)');
title('Speed vs Distance');
grid on;

subplot(2,2,2);
plot(results.time_log, results.power_log, 'r-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Power (kW)');
title('Power Output vs Time');
grid on;

subplot(2,2,3);
plot(results.time_log, results.speed_log, 'g-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Speed (km/h)');
title('Speed vs Time');
grid on;

subplot(2,2,4);
text(0.2, 0.7, sprintf('Climb Time: %.2f s', results.climb_time), 'FontSize', 14);
text(0.2, 0.5, sprintf('Avg Power: %.2f kW', results.avg_power), 'FontSize', 14);
text(0.2, 0.3, sprintf('Final Speed: %.2f km/h', results.final_speed), 'FontSize', 14);
axis off;
title('Summary');
end

function plot_wet_road_data(results)
figure('Name', 'Wet Road Test Results', 'Color', 'w', 'Position', [100 100 800 400]);

subplot(1,2,1);
bar([results.dry_distance, results.wet_distance]);
set(gca, 'XTickLabel', {'Dry Road', 'Wet Road'});
ylabel('Braking Distance (m)');
title('Braking Distance Comparison');
grid on;

subplot(1,2,2);
text(0.1, 0.7, sprintf('Wet Distance: %.2f m', results.wet_distance), 'FontSize', 12);
text(0.1, 0.5, sprintf('Dry Distance: %.2f m', results.dry_distance), 'FontSize', 12);
text(0.1, 0.3, sprintf('Increase: %.1f%%', results.distance_increase), 'FontSize', 12, 'Color', 'red');
axis off;
title('Summary');
end

function create_summary_plots(results_all)
figure('Name', 'Complete Test Suite Results', 'Color', 'w', 'Position', [50 50 1200 800]);

% Acceleration plot
subplot(2,3,1);
plot(results_all.accel.time_log, results_all.accel.speed_log, 'b-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Speed (km/h)');
title('Acceleration Test');
grid on;

% Braking plot
subplot(2,3,2);
plot(results_all.brake.distance_log, results_all.brake.speed_log, 'r-', 'LineWidth', 2);
xlabel('Distance (m)'); ylabel('Speed (km/h)');
title('Braking Test');
grid on;

% Hill climb plot
subplot(2,3,3);
plot(results_all.hill.time_log, results_all.hill.power_log, 'g-', 'LineWidth', 2);
xlabel('Time (s)'); ylabel('Power (kW)');
title('Hill Climb Test');
grid on;

% Comparison bars
subplot(2,3,4);
bar([results_all.accel.time_to_60]);
set(gca, 'XTickLabel', {'0-60 Time'});
ylabel('Time (s)');
title('Acceleration Performance');
grid on;

subplot(2,3,5);
bar([results_all.brake.braking_distance]);
set(gca, 'XTickLabel', {'Brake Dist'});
ylabel('Distance (m)');
title('Braking Performance');
grid on;

subplot(2,3,6);
bar([results_all.wet.dry_distance, results_all.wet.wet_distance]);
set(gca, 'XTickLabel', {'Dry', 'Wet'});
ylabel('Distance (m)');
title('Road Condition Comparison');
grid on;
end

function export_results_to_csv(results_all)
filename = sprintf('vehicle_test_results_%s.csv', datestr(now, 'yyyymmdd_HHMMSS'));

fid = fopen(filename, 'w');
fprintf(fid, 'VEHICLE PERFORMANCE TEST RESULTS\n');
fprintf(fid, 'Test Date: %s\n\n', datestr(now));

fprintf(fid, 'ACCELERATION TEST\n');
fprintf(fid, 'Time to 60 km/h,%.2f,seconds\n', results_all.accel.time_to_60);
fprintf(fid, 'Distance,%.2f,meters\n', results_all.accel.distance);
fprintf(fid, 'Average Acceleration,%.2f,m/s2\n\n', results_all.accel.avg_accel);

fprintf(fid, 'BRAKING TEST\n');
fprintf(fid, 'Braking Distance,%.2f,meters\n', results_all.brake.braking_distance);
fprintf(fid, 'Braking Time,%.2f,seconds\n', results_all.brake.braking_time);
fprintf(fid, 'Average Deceleration,%.2f,m/s2\n\n', results_all.brake.avg_decel);

fprintf(fid, 'HILL CLIMB TEST\n');
fprintf(fid, 'Climb Time,%.2f,seconds\n', results_all.hill.climb_time);
fprintf(fid, 'Average Power,%.2f,kW\n', results_all.hill.avg_power);
fprintf(fid, 'Final Speed,%.2f,km/h\n\n', results_all.hill.final_speed);

fprintf(fid, 'WET ROAD TEST\n');
fprintf(fid, 'Wet Braking Distance,%.2f,meters\n', results_all.wet.wet_distance);
fprintf(fid, 'Dry Braking Distance,%.2f,meters\n', results_all.wet.dry_distance);
fprintf(fid, 'Distance Increase,%.1f,percent\n', results_all.wet.distance_increase);

fclose(fid);

disp(' ');
disp(['✔ Results exported to: ' filename]);
end
