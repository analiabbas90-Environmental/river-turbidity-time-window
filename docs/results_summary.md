# Results summary (1 January 2027, before publication)

All numbers are in the tables of `results/`. "Rise" is the increase of the error (RMSE of the
logarithm of turbidity) against the model without a gap.

## Single systems

| System | Same-day pairs | In the gap test | R², station + year unseen | Rise at 2 days | Gap limit | Verdict on the prediction |
|---|---|---|---|---|---|---|
| Tidal Elbe | 2,192 | 2,018 | 0.36 | -0.4 % | 5 days* | mixed (2 of 3 checks) |
| Nakdong | 5,086 | 4,052 | 0.44 | +1.5 % | 5 days* | mixed (2 of 3) |
| California Delta | 6,343 | 5,887 | 0.82 | +4.3 % | 5 days for the whole Delta, but only 2 days in two of its five parts | used to build the rule |
| Ohio basin | 2,428 | 2,020 | 0.81 | +9.9 % | 2 days for the whole system, **1 day for the tributaries** | mixed (2 of 3) |
| Missouri + Kansas | 4,067 | 3,559 | 0.83 | +12.1 % | 1 day | used to build the rule |
| Upper Colorado | 1,582 | 1,231 | 0.75 | +16.2 % | 1 day | mixed (2 of 3) |

\* 5 days is the longest gap that was planned, not proof that longer gaps are safe. On the tidal Elbe
the model itself is weak, so "no loss" also reflects a large model error, not calm water.

**Hours, tidal water.** Tidal Elbe: +2.9, 10.6, 17.4, 3.3, 1.0 and 2.7 % at 1, 2, 3, 6, 12 and 24 hours;
2 and 3 hours fail. California Delta: all gaps up to 24 hours pass.

## Window against number of samples (study 6, random forest)

Samples with a 2-day gap that replace one same-day sample:

| System | Predicted | Found at 50 samples | Found at 200 samples |
|---|---|---|---|
| Tidal Elbe | 1.1 | 1.0 | 0.9 |
| Nakdong | 1.4 | 1.1 | 1.3 |
| California Delta | 1.6 | 1.1 | 1.4 |
| Ohio basin | 2.1 | 1.4 | 2.0 |
| Missouri + Kansas | 2.6 | 2.1 | 2.9 |
| Upper Colorado | 2.4 | 5.4 | not reached with 800 |

- The prediction is a rough guide: too high in five systems, much too low on the Upper Colorado.
- With one visit every 14 days at 5 stations, same-day pairs only were the worst window in all six
  systems. Accepting ±2 days cut the error by 11-28 % after one year and by 6-16 % after four years.
- The best window was ±2 days after one year in five systems (±1 day on the Upper Colorado), and ±1 day
  after four years in five systems (±2 days in the Delta). With linear regression it was the same day after
  four years in the three gap-sensitive systems.
- **These visits were not timed to the satellite.** Same-day samples from visits planned on overpass
  days were as good as the best unplanned window, within 3 %, in five systems (7 % worse in the Ohio
  basin after one year). Visits on clear overpass days gave the lowest median error in all six systems, but
  this assumes a perfect weather forecast.

## Local samples, stations, transfer

- With 50 local pairs alone, the error was at most 1.2 times the regional error in five systems; the Nakdong needed 100. "50" means between 21 and 50,
  "100" between 51 and 100. On the tidal Elbe already 5 pass, because the regional model is weak.
- With 200 pairs, more stations were better than more dates: error ratio 1.29 to 1.04 (Upper
  Colorado, 1 to 5 stations), 1.71 to 1.22 (Ohio basin, 1 to 5), 1.39 to 1.21 (Missouri + Kansas, 1 to 11),
  2.17 to 1.21 (Delta, 1 to 20), 1.25 to 1.09 (tidal Elbe, 1 to 7), 1.19 to 1.13 (Nakdong, 1 to 12).
- In a separate test with 60 samples per station, 3 to 8 stations came within 5 % of the best result in four
  systems; the Delta needed 15, and the Ohio basin was still improving at 5 (`stations_60_samples.csv`).
- Of 30 unchanged transfers between the six systems, 27 failed (limit: 1.2 times the error of the own model).
  Among the five systems in FNU, 19 of 20 failed. After removing the mean offset, 24 of 30 and 16 of 20 failed.

## Post hoc checks

- **Raw units.** Rise at 2 days in mean absolute error: tidal Elbe -0.4, Nakdong 2.5, Delta 7.9, Ohio
  basin 30, Upper Colorado 37, Missouri + Kansas 45 %. A 1-day gap passes the 10 % rule in six systems on
  the log scale, but in only three in mean absolute error. With 200 same-day samples, no tested number
  of 2-day samples replaced them in the Ohio basin, on Missouri + Kansas and on the Upper Colorado.
- **Shared model error.** The model error is part of both the ratio and the rise. Without it, the order
  of the seven systems (with the Elbe in Saxony) stays almost the same (rank correlation 0.96).
- **Independent samples.** Every same-day pair is a different station and day, but neighbouring days
  are similar, so all intervals use 14-day blocks.

- **Test year.** Without training values from the test year, the rise at 2 days changes by 0.1 points at most.
  With past years only, Missouri + Kansas passes 2 days as well (8.2 %). The Ohio basin is at the edge of the
  10 % rule: 9.9 % passes in the main test, 10.0-10.4 % just fails in these runs (300 trees, 5 repeats).
  Same-day samples stay the worst and clear overpass days the best plan in all six systems.
- **Test year, trade-off test.** Without training values from the test year, the number of gapped samples per same-day
  sample changes by less than 0.02 in all cases.
- **Programmes without samples.** If test years without any same-day sample are skipped, the gain of ±2 days after
  one year is 10-28 % and not 11-28 %.
- **Block length.** Blocks of 7 to 60 days give the same gap limits.
- **High periods without the image day.** A 1-day gap still raises the error by 19 % (Missouri + Kansas), 10 %
  (Delta) and 27 % (Upper Colorado).
- **Smearing correction.** The 2-day rise of the RMSE in the gap-sensitive systems is 4 to 10 points smaller,
  but still 38-48 %.

## Limits

- All field plans are simulations from continuous sensors, not field campaigns.

- Six systems are few. The advice must be checked on other rivers.
- The link between the ratio and the cost of a gap was found after looking at the first three systems. The
  later tests were planned, but the plans are dated working documents, not public registrations.
- The order of the stations inside a system was not predicted in any of the four tests.
- Models are weak on high-turbidity days, even without a gap.
- Units differ (FNU, NTU, TE/F) and are not converted.
