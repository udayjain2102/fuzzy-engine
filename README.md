# Vehicle Dynamics Simulator

A MATLAB simulator of a car accelerating, braking and climbing in a straight line. It models the engine and gears, tyre grip with load transfer, aerodynamic drag, rolling resistance, road slope and a wheel-slip ABS, and it is compared with published road tests of three production cars.

Every script uses the same two files: `vehicle_params.m` holds the car data and `vehicle_step.m` holds the physics.

## Run

In MATLAB or GNU Octave, from this folder:

```matlab
run_scenarios          % all scenarios, no menus or plots
test_vehicle_model     % automated checks, about a minute
validate_model         % comparison with road tests, about a minute
master_demo            % scenarios plus figures and a saved report
scenario_test_suite    % the same scenarios from a menu
integrated_car_simulator   % drive with the arrow keys
```

From a terminal: `octave-cli --eval test_vehicle_model`. A failed check gives a non-zero exit code.

The code was developed and tested in GNU Octave 11.1. It has not been run in MATLAB.

## Results for the generic 1200 kg sedan

| Scenario | Result |
|---|---|
| 0–60 km/h | 4.77 s, 45.8 m |
| 50–0 km/h, dry (friction 0.9) | 12.17 m, 1.75 s |
| 50–0 km/h, wet (friction 0.5) | 21.53 m, 77% longer |
| 100 m up a 15° slope | 7.35 s, reaching 52.4 km/h |

This car is not a real model. Its engine and gears are typical values for a 1.6 L compact.

## Comparison with road tests

The published figures are Edmunds track tests of manual cars. Errors are (simulated − published) / published.

- **A, untuned:** tyre friction is set to each car's published skidpad grip.
- **B, one number tuned:** one friction value, 1.197, is chosen to match the Miata's 60–0 mph stop, then used unchanged for the other two cars.

| Car | Quantity | Published | A | A error | B | B error |
|---|---|---|---|---|---|---|
| 2016 Mazda Miata | 0–60 mph | 6.30 s | 7.64 | +21.3% | 7.14 | +13.4% |
| | Quarter mile | 14.59 s | 15.78 | +8.2% | 15.35 | +5.2% |
| | Quarter-mile speed | 93.6 mph | 91.92 | −1.8% | 92.12 | −1.6% |
| | 60–0 mph stop | 108 ft | 145.93 | +35.1% | 107.93 | −0.1% (tuned) |
| 2022 VW Golf GTI | 0–60 mph | 6.50 s | 6.44 | −0.9% | 5.86 | −9.8% |
| | Quarter mile | 14.60 s | 14.98 | +2.6% | 14.50 | −0.7% |
| | Quarter-mile speed | 99.1 mph | 99.14 | +0.0% | 99.51 | +0.4% |
| | 60–0 mph stop | 108 ft | 136.09 | +26.0% | 104.92 | −2.9% |
| 2025 BMW M2 | 0–60 mph | 4.30 s | 4.84 | +12.6% | 4.45 | +3.5% |
| | Quarter mile | 12.20 s | 13.05 | +7.0% | 12.73 | +4.3% |
| | Quarter-mile speed | 117.4 mph | 116.45 | −0.8% | 116.81 | −0.5% |
| | 60–0 mph stop | 113 ft | 122.33 | +8.3% | 109.68 | −2.9% |

Quarter-mile speeds are within 2%, so power, mass and drag are about right. Untuned stopping distances are poor because skidpad grip understates peak braking grip. Launch times are the weakest result. `VALIDATION.md` explains why and lists every input and source.

## Limits

- Straight-line physics only. Steering in the driving demos is a simple path with a grip cap, not a handling model.
- No engine braking, turbo lag, tyre temperature or tyre load sensitivity, and no flywheel energy returned during upshifts.
- Several inputs are assumptions, including driveline efficiency, shift time and centre-of-gravity height. `validate_model` prints how much each of these changes 0–60 mph.

## Simulink models

**These models have not been run in Simulink, which was not available.** `car.m`, `drivetrain_builder.m`, `abs_builder.m`, `cruise_control_builder.m` and `build_car.m` had their constants, signs and wiring corrected by reading the code and checking it against a small stand-in, not Simulink itself. They are simpler than the MATLAB model: second gear only and constant peak torque, so they are valid only below about 97 km/h. Delete any old `full_car.slx` before building.
