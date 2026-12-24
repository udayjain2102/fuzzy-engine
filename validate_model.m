function rows = validate_model()
% VALIDATE_MODEL  Compare the simulator with published Edmunds track tests.
% All cars are 6-speed manuals tested by one outlet. Edmunds times 0-60 from a true
% standstill, so the simulation does too. Sources are listed in VALIDATION.md.
%
% A  UNTUNED: tyre friction = the car's published skidpad g. Nothing is fitted.
% B  ONE NUMBER TUNED ON ONE CAR: a friction coefficient chosen so the Miata's 60-0 mph
%    stop is right, then used unchanged for the GTI and M2.
% rows is a cell array: {case, car, quantity, unit, published, simulated, error %}

mph = 0.44704;  ft = 0.3048;
%        car      0-60 s  1/4 s   1/4 mph  60-0 ft
cars = {'miata',  6.3,    14.59,  93.6,    108;
        'gti',    6.5,    14.6,   99.1,    108;
        'm2',     4.3,    12.2,   117.4,   113};

rows = {};
for c = 1:size(cars,1)
    p = vehicle_params(cars{c,1});
    rows = [rows; compare('A untuned', cars(c,:), p, p.mu)]; %#ok<AGROW>
end

% Tune: stopping distance is close to proportional to 1/mu, so rescale and repeat.
p = vehicle_params('miata');
mu_tuned = p.mu;
for k = 1:5
    log = simulate_run(p, 60*mph, 0, 1, 0, mu_tuned, struct('v', 0));
    mu_tuned = mu_tuned * (log.x(end)/ft) / cars{1,5};
end
for c = 1:size(cars,1)
    p = vehicle_params(cars{c,1});
    rows = [rows; compare('B tuned mu', cars(c,:), p, mu_tuned)]; %#ok<AGROW>
end

fprintf('\n%-11s %-6s %-20s %10s %10s %8s\n', 'Case', 'Car', 'Quantity', 'Published', 'Simulated', 'Error');
for i = 1:size(rows,1)
    fprintf('%-11s %-6s %-20s %10.2f %10.2f %+7.1f%%\n', rows{i,1}, rows{i,2}, ...
        [rows{i,3} ' (' rows{i,4} ')'], rows{i,5}, rows{i,6}, rows{i,7});
end
fprintf('\nTuned friction (from the Miata stop only): mu = %.3f\n', mu_tuned);

sensitivity(cars);
end


function rows = compare(label, car, p, mu)
mph = 0.44704;  ft = 0.3048;
run  = simulate_run(p, 0, 1, 0, 0, mu, struct('x', 1320*ft));
stop = simulate_run(p, 60*mph, 0, 1, 0, mu, struct('v', 0));
t60  = run.t(find(run.v >= 60*mph, 1));
sim  = [t60, run.t(end), run.v(end)/mph, stop.x(end)/ft];
what = {'0-60 mph','s'; 'quarter mile','s'; 'quarter-mile speed','mph'; '60-0 mph stop','ft'};
rows = cell(4,7);
for i = 1:4
    published = car{i+1};
    rows(i,:) = {label, car{1}, what{i,1}, what{i,2}, published, sim(i), 100*(sim(i)/published - 1)};
end
end


function sensitivity(cars)
% How much 0-60 moves if one assumed number is wrong (case A).
mph = 0.44704;
changes = {'driveline efficiency 0.85', 'eta',        @(x) 0.85;
           'driveline efficiency 0.95', 'eta',        @(x) 0.95;
           'shift time 0.2 s',          'shift_time', @(x) 0.2;
           'shift time 0.6 s',          'shift_time', @(x) 0.6;
           'CG height -10%',            'h',          @(x) 0.9*x;
           'CG height +10%',            'h',          @(x) 1.1*x;
           'tyre friction -10%',        'mu',         @(x) 0.9*x;
           'tyre friction +10%',        'mu',         @(x) 1.1*x};
fprintf('\nChange in simulated 0-60 mph time (s) when one assumption moves\n%-28s', '');
fprintf('%8s', cars{:,1});  fprintf('\n');
base = zeros(1, size(cars,1));
for i = 0:size(changes,1)
    if i > 0, fprintf('%-28s', changes{i,1}); end
    for c = 1:size(cars,1)
        p = vehicle_params(cars{c,1});
        if i > 0, p.(changes{i,2}) = changes{i,3}(p.(changes{i,2})); end
        log = simulate_run(p, 0, 1, 0, 0, p.mu, struct('v', 60*mph));
        if i == 0, base(c) = log.t(end); else, fprintf('%+8.2f', log.t(end) - base(c)); end
    end
    if i > 0, fprintf('\n'); end
end
end
