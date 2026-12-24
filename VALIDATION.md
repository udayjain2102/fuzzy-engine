# Validation: method, inputs and sources

**Method.** Car data was fixed before the first comparison, and a checksum of `vehicle_params.m` was recorded. Its values have not changed since; only comments were edited. One number was tuned: friction 1.197, from the Miata's 60–0 mph stop. The GTI and M2 rows in case B are therefore predictions. The road-test figures had already been seen when the cars and method were chosen, so this was not a blind test. After the first comparison, one line was added to `vehicle_step.m` so that a braked car stops fully; the validation output did not change.

| Car | Quantity | Published | A untuned | Error | B, friction 1.197 | Error |
|---|---|---|---|---|---|---|
| Miata | 0–60 mph (s) | 6.30 | 7.64 | +21.3% | 7.14 | +13.4% |
| Miata | Quarter mile (s) | 14.59 | 15.78 | +8.2% | 15.35 | +5.2% |
| Miata | Quarter-mile speed (mph) | 93.60 | 91.92 | −1.8% | 92.12 | −1.6% |
| Miata | 60–0 mph (ft) | 108 | 145.93 | +35.1% | 107.93 | −0.1% (tuned) |
| GTI | 0–60 mph (s) | 6.50 | 6.44 | −0.9% | 5.86 | −9.8% |
| GTI | Quarter mile (s) | 14.60 | 14.98 | +2.6% | 14.50 | −0.7% |
| GTI | Quarter-mile speed (mph) | 99.10 | 99.14 | +0.0% | 99.51 | +0.4% |
| GTI | 60–0 mph (ft) | 108 | 136.09 | +26.0% | 104.92 | −2.9% |
| M2 | 0–60 mph (s) | 4.30 | 4.84 | +12.6% | 4.45 | +3.5% |
| M2 | Quarter mile (s) | 12.20 | 13.05 | +7.0% | 12.73 | +4.3% |
| M2 | Quarter-mile speed (mph) | 117.40 | 116.45 | −0.8% | 116.81 | −0.5% |
| M2 | 60–0 mph (ft) | 113 | 122.33 | +8.3% | 109.68 | −2.9% |

**Why the errors are what they are**

- Quarter-mile speeds depend mostly on power, mass and drag, and all are within 2%.
- Untuned stops are too long. The published stops need an average of about 1.07–1.11 g, more than the Miata and GTI skidpad figures of 0.90 and 0.96 g.
- The Miata launches too slowly. It needs two 0.4 s shifts before 60 mph, and the model charges the engine for spinning up its flywheel without returning that energy on upshifts. A hand estimate puts the flywheel effect at about 0.5 s. This was left alone because fixing it after seeing the answer would be tuning.
- The GTI is too quick in case B. The model lets it use all of its front grip, with no wheelspin, torque management or turbo lag. The test car's tyres are also unknown.

## Inputs

P = published by the maker or the road test. T = third-party listing. A = assumed. Source numbers are listed below.

| Input | 2016 Miata, 6-speed manual | 2022 Golf GTI, 6-speed manual | 2025 BMW M2, 6-speed manual |
|---|---|---|---|
| Test weight | 2309 lb, P [2] | 3192 lb, P [8] | 3748 lb, P [14] |
| Peak power | 155 hp at 6000 rpm, P [1] | 241 hp at 5000 rpm, P [4] | 353 kW at 6250 rpm, P [11] |
| Peak torque | 148 lb-ft at 4600 rpm, P [1] | 273 lb-ft from 1750 rpm, P [4] | 550 N·m, 2650–6130 rpm, P [11] |
| Redline | 6800 rpm, P [1] | 6500 rpm, T [10], automatic's page | 7200 rpm, T [12] |
| Gears | 5.087, 2.991, 2.035, 1.594, 1.286, 1.000, P [1] | 3.77, 2.09, 1.48, 1.09, 1.10, 0.91, T [5] | 4.110, 2.315, 1.542, 1.179, 1.000, 0.846, P [11] |
| Final drive | 2.866, P [1] | 3.45 and 2.76, P [4]; 3.45 for gears 1–4, A | 3.462, P [11] |
| Drag coefficient | 0.35, T estimate [3] | 0.31, T [6] | 0.34, P [11] |
| Frontal area | 0.86 × width × height, A | 0.86 × width × height, A | 2.28 m², P [11] |
| Width, height | 1.735 m, 1.240 m, P [1] | 1.789 m, T [9]; 1.463 m, A | height 1.403 m, P [11] |
| Wheelbase | 2.309 m, P [1] | 2.631 m, T [9] | 2.747 m, P [11] |
| Front weight share | 53%, P [1] | 62%, T [7, 10] | 52.1%, T [13] |
| Driven tyre | 205/45R17, P [1] | 225/40R18; test car's size not stated, A | 285/30R20, P [11] |
| Friction, case A | 0.90 g skidpad, P [2] | 0.96 g skidpad, P [8] | 1.07 g skidpad, P [14] |
| Launch engine speed | 3600 rpm, P [2] | 3600 rpm, A | 3600 rpm, A |
| Engine inertia | 0.15 kg·m², A | 0.15 kg·m², A | 0.20 kg·m², A |

**Assumed for every car:** 80 kg driver and equipment, rolling resistance 0.015, driveline efficiency 0.90, wheel inertia 2.0 kg·m² per axle, 0.4 s shifts, centre of gravity at 38% of car height, tyre radius 0.97 × unloaded radius, the tyre curve shape, brake hardware capable of 1.5 g with 70% at the front, brake pressure rate, ABS thresholds, air density 1.225 kg/m³, and torque at 1000 rpm equal to 60% of peak. The area factor of 0.86 comes from BMW's published M2 area.

**Generic sedan:** mass, drag, area, rolling resistance, wheel radius and wheelbase are the project's original numbers. Engine, gears, weight split, centre-of-gravity height and friction (0.9 dry, 0.5 wet) are assumed.

**Test conditions:** Edmunds, on asphalt with satellite timing. Edmunds says its 0–60 mph times start from a true standstill [15], so the simulation does too. Whether its quarter-mile times allow a one-foot rollout was not confirmed. The Miata ran with stability and traction control off. Edmunds lists 6.3 s for the Miata from a standstill and 6.1 s with a one-foot rollout. Weather was not recorded here.

## Sources

1. Mazda spec deck: https://news.mazdausa.com/download/2016-Mazda-MX-5-Spec-Deck.pdf (read directly)
2. Edmunds Miata long-term test: https://www.edmunds.com/mazda/mx-5-miata/2016/long-term-road-test/
3. https://www.automobile-catalog.com/car/2016/2171825/mazda_mx-5_miata_sport.html
4. VW specification sheets: https://media.vw.com/assets/documents/original/14657-2022GolfGTITechnicalSpecsFinalv2.pdf and https://media.vw.com/assets/documents/original/14647-GolfGTISpecs.pdf
5. https://www.auto123.com/en/specs/volkswagen/golf-gti/volkswagen-golf-gti-2022-autobahn-manual-424265/
6. https://www.carfolio.com/volkswagen-golf-gti-746295
7. https://www.4enthusiasts.com/1-car-specs-data/2022-volkswagen-golf-gti
8. Edmunds GTI test: https://www.edmunds.com/car-news/tested-2022-volkswagen-golf-gti.html and https://www.edmunds.com/car-news/track-tested-2022-hyundai-elantra-n.html
9. https://www.kbb.com/volkswagen/golf/2022/specs and https://www.kbb.com/volkswagen/golf-gti/2022/specs
10. https://www.motormatchup.com/catalog/Volkswagen/Golf-GTI/2022/2.0T-SE-DSG
11. BMW media specifications, June 2024: https://www.invelt.com/UserFiles/File/1720682870The-new-BMW-M2-Specifications-.PDF (read directly)
12. https://www.ultimatecarpage.com/txt/8382/2/BMW-M2.html
13. https://www.topspeed.com/skip-the-2023-bmw-m2-and-go-for-the-original-instead/
14. Edmunds M2 tests: https://www.edmunds.com/car-news/2025-bmw-m2-manual-tested.html and https://www.edmunds.com/car-news/2025-bmw-m2-manual-automatic-tested.html
15. https://www.edmunds.com/car-news/2025-lucid-air-sapphire-track-tested.html

Read directly: 1, 11, and the results for all three cars in 2, 8 and 14, checked on December 22, 2026. The other sources were read through a search index. The Miata test weight was not found when its page was rechecked.
