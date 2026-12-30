# Fast rivers study protocol

First version: Dec 30, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

This study plans the same prediction test on two new systems in the USA: the Upper Colorado, where turbidity changes much faster than on Missouri + Kansas, and the Ohio basin, where it changes at about the same speed. Each system has its own prediction and its own verdict, so one can be dropped without changing the other. **The author approved the plan on 30 December 2026, before any model was run.**

## What is tested

**Ratio** = root mean square change of the logarithm of turbidity in k days, divided by the model error without a gap. The explanation says that a time gap costs more where this ratio is high.

The tidal Elbe and the Nakdong tests were both mixed, and both had a small predicted loss. The explanation has not yet been tested on new data with a large loss. The Upper Colorado can give that test. The Ohio basin checks if the short gap limit of Missouri + Kansas is seen again at a similar speed.

The Nakdong plan called that river the last one of paper 2. This study changes that decision, and the paper must say so.

## Order of the work

- the author chooses the systems and approves this plan.
- Extract the images and build the pairs.
- Run only the model without a gap (R² and error).
- Calculate the ratio, then write the predicted error rise and gap limit of each system in the change log.
- Only then run the models with a gap and compare.

## The prediction rule

Predicted rise (%) = a + b × ratio. These are the frozen numbers of the tidal Elbe and Nakdong plans, fitted on 36 stations of the Elbe in Saxony, Missouri + Kansas and the California Delta. Later results are not used to change them.

| Gap (days) | a | b | Ratio at which the rise reaches 10 % |
|---|---|---|---|
| 1 | −1.91 | 7.53 | 1.58 |
| 2 | −6.98 | 15.80 | 1.07 |
| 3 | −13.27 | 23.04 | 1.01 |
| 4 | −19.91 | 30.06 | 0.99 |
| 5 | −25.02 | 34.25 | 1.02 |

The predicted limit is the largest gap for which this gap and all smaller gaps have a predicted rise of at most 10 %.

**Outside the known range:** at 2 days, the highest ratio among the 36 stations is 1.63. If the ratio of a system is higher, the same rule is used, but its prediction is called an extrapolation everywhere it is reported.

## How the explanation is judged

The 2-day gap decides, separately for each system. Gaps of 1, 3, 4 and 5 days are second results.

| Check | Passes if |
|---|---|
| A. Order of the stations | rank correlation between ratio and observed rise is at least 0.83 over the 6 stations (one-sided 5 % level) |
| B. Whole system | observed rise is within 5 percentage points of the predicted rise |
| C. Better than no explanation | the mean absolute error of the station predictions is smaller than when every station gets 7.1 %, the mean rise of the 36 earlier stations |

- **Supported:** A, B and C pass.
- **Mixed:** two of the three pass.
- **Not supported:** one or none passes.
With only 6 stations, check A is hard to pass even if the explanation is right. Two second results are therefore also reported: the observed limit against the predicted limit, and, if both systems are used, the rank correlation over all 12 stations (5 % level: 0.50). They do not change the verdict.

## Stations and data

The pair numbers come from a first count with a simple cloud filter, so they will change.

### Upper Colorado

| Station | USGS number | River | Width (m) | First count of pairs | Median turbidity (FNU) |
|---|---|---|---|---|---|
| Cameo | 09095500 | Colorado | 117 | 275 | 16 |
| State Line | 09163500 | Colorado | 89 | 243 | 59 |
| Cisco | 09180500 | Colorado | 120 | 162 | 70 |
| Near Grand Junction | 09152500 | Gunnison | 80 | 230 | 42 |
| Jensen | 09261000 | Green (Utah) | 113 | 308 | 28 |
| Green River | 09315000 | Green (Utah) | 120 | 354 | 211 |

Part 1 is the Colorado with the Gunnison (4 stations). Part 2 is the Green (2 stations).

### Ohio basin

| Station | USGS number | River | Width (m) | First count of pairs | Median turbidity (FNU) |
|---|---|---|---|---|---|
| Ironton | 03216070 | Ohio | 405 | 539 | 11 |
| Olmsted | 03612600 | Ohio | 672 | 189 | 18 |
| New Harmony | 03378500 | Wabash | 234 | 418 | 36 |
| Hazleton | 03374100 | White | 120 | 554 | 37 |
| Lockport | 03290500 | Kentucky | 82 | 327 | 9 |
| Spottsville | 03321500 | Green (Kentucky) | 113 | 463 | 20 |

Part 1 is the Ohio (2 stations). Part 2 is the four tributaries.

### Rules for both systems

- **Field data:** turbidity in FNU from the [USGS water services](https://waterservices.usgs.gov/), January 2017 to December 2026. The Upper Colorado stations start in 2020 or 2021.
- **Daily value:** daily mean. Cameo, State Line and the Gunnison publish only a daily median, and Spottsville publishes no daily value. For these four, the mean is calculated from the 15-minute values if at least half of the day is present. A second run uses the published medians.
- **Images:** Sentinel-2 L2A, 3×3 window of 10 m pixels, 9 of 9 clear water pixels.
- **Image point:** the widest water near the station, checked by eye. Points stay away from the weirs at Lockport and Spottsville and the bridge at Hazleton. The Cameo point is 1.7 km from the station, because the channel is narrow near it.
- **Width:** at least 80 m in the median image, as before. Cameo, State Line, the Gunnison and Lockport are only 60 to 80 m wide at low water.
- **Low values:** values below 1 are set to 1.
- **Minimum:** a station with fewer than 100 same-day pairs is left out. Check A then uses the 5 % limit for the smaller number of stations.
- **Short years:** a year with fewer than 50 pairs in a system is joined to the next year when years are left out.

## Model and gap tests

One model is trained per system.

- **Model:** random forest, 1000 trees, mtry 3, node size 5, the same 20 predictors, target = logarithm of turbidity.
- **Headline accuracy:** station and year both unseen. The out-of-bag value is never reported as accuracy.
- **Gap in days:** training values 0 to 5 days from the image, random side, 10 repeats, tested on same-day values of an unseen year. Only images with a field value on all days from −5 to +5 are used.
- **Pass rule:** the error rises by at most 10 % and the upper 95 % limit stays below 20 %, for one field programme and for the average of 10. A limit is general only if both parts pass.
- **Weak model rule:** if the headline R² is below 0.30, the gap test is called not informative and the explanation is not judged.
- **Uncertainty:** 2,000 bootstrap draws of 14-day blocks, all stations of a block together. Shuffle test: 499 runs.
- **Robustness:** without each station, each year, possible glint or sand (B11 above 0.05), images where a band is zero, provisional field values, and the four stations that are narrow at low water.
- **Second results, for the comparison table only:** the old models unchanged, the number of local pairs needed, and more stations against more dates, with the same rules as before.

## Differences from the earlier studies

| Item | Vistula thesis | Missouri + Kansas | Nakdong | Upper Colorado | Ohio basin | Reason |
|---|---|---|---|---|---|---|
| Stations | 16 | 12 | 13 (+ Gumi) | 6 | 6 | Few fast rivers are wide enough and have sensors |
| Field value | Lab sample | Daily mean | Published daily value | Daily mean, partly from 15-minute values | Daily mean, partly from 15-minute values | Some stations publish no daily mean |
| Water | River | Two rivers | River with a chain of weirs | Three rivers in dry land | Five rivers, partly with locks and dams | A faster system and a repeat at similar speed |
| Image point | Mid-channel | Mid-channel | Within 200 m of the estimated position | Mid-channel, up to 1.7 km from the station | Mid-channel, up to 0.5 km from the station | Narrow channels, weirs and bridges |
| Explanation of the gap limit | Not studied | Not studied | Predicted before the results | Predicted before the results | Predicted before the results | A test with a larger expected loss |

## Limits of the study

- Each system is a group of connected rivers, not a single river, and its stations are not fully independent.
- Six stations give a weak test of the station order.
- The Upper Colorado has only about five years of data.
- The Ohio basin is not faster than Missouri + Kansas. It is a repeat, not a harder test.
- The model error is part of the ratio and also part of the error rise. Some agreement is expected from arithmetic alone, and passing the checks does not prove a cause.
- A [2026 study](https://www.mdpi.com/2072-4292/18/4/638) already estimated turbidity at Cameo from Sentinel-2.

## Already known before writing

The rivers were chosen because of their turbidity changes, so more was seen here than before the tidal Elbe study. No model was run and no error rise was calculated. These facts were seen:

- the number of clear images and pairs per station and year, with a simple cloud mask
- the level of turbidity at each station
- the rank correlation between turbidity and the difference of bands B4 and B11, 0.65 to 0.90 at the 12 stations
- **the size of the turbidity changes over 1 to 5 days**, which is one half of the ratio. At 2 days it is 0.75 on the Upper Colorado, 0.43 in the Ohio basin and 0.46 on Missouri + Kansas
- trial ratios with assumed model errors of 0.36 to 0.53: 1.4 to 2.1 on the Upper Colorado and 0.8 to 1.2 in the Ohio basin. The real model errors are not known

## Change log

- 30 December 2026: first draft, before the image extraction for the models. Not approved yet.
- 30 December 2026, 09:32 UTC: The author chose both systems and approved this plan. At that time no image had been extracted for the models and no model had been run.
- 30 December 2026: daily field values built. At Cameo, State Line and the Gunnison the calculated daily mean is typically 2 to 3 % above the published median, but on 5 % of the days it is at least 39 % higher (81 % at Cameo), because of short peaks. The mean stays the main value, as planned, and the run with medians shows how much this matters.
- 30 December 2026: pairs built from the Earth Engine export. Upper Colorado: 1,582 on the same day, 1,231 of them with a field value on all days from −5 to +5. Ohio basin: 2,428 and 2,020. Every station has at least 163 same-day pairs, so none is left out. One clear image without field data was dropped, because two bands were masked. The few pairs of 2020 on the Upper Colorado are joined to 2021.
**Prediction, written on 30 December 2026 (11:03 UTC), after the model without a gap and before any gap model.** R² without a gap, with station and year unseen, is 0.75 on the Upper Colorado (95 % interval 0.72 to 0.79) and 0.81 in the Ohio basin (0.78 to 0.83). Both tests count as informative (limit 0.30).

| Gap (days) | Ratio, Upper Colorado | Predicted rise (%) | Ratio, Ohio basin | Predicted rise (%) |
|---|---|---|---|---|
| 1 | 0.82 | 4.3 | 0.61 | 2.7 |
| 2 | 1.19 | 11.9 | 1.04 | 9.5 |
| 3 | 1.41 | 19.1 | 1.37 | 18.2 |
| 4 | 1.58 | 27.6 | 1.61 | 28.4 |
| 5 | 1.72 | 34.0 | 1.81 | 36.8 |

**Predicted limit: 1 day on the Upper Colorado, 2 days in the Ohio basin.**

| Station | System | Ratio at 2 days | Predicted rise at 2 days (%) | Predicted limit (days) |
|---|---|---|---|---|
| State Line | Upper Colorado | 1.67 (extrapolation) | 19.4 | 1 |
| Cisco | Upper Colorado | 1.41 | 15.3 | 1 |
| Near Grand Junction | Upper Colorado | 1.30 | 13.6 | 1 |
| Cameo | Upper Colorado | 1.20 | 12.0 | 1 |
| Green River | Upper Colorado | 1.14 | 11.1 | 1 |
| Jensen | Upper Colorado | 0.93 | 7.7 | 2 |
| Spottsville | Ohio basin | 1.32 | 13.9 | 1 |
| Hazleton | Ohio basin | 1.21 | 12.2 | 1 |
| New Harmony | Ohio basin | 1.10 | 10.3 | 1 |
| Ironton | Ohio basin | 1.02 | 9.1 | 2 |
| Lockport | Ohio basin | 0.82 | 6.0 | 2 |
| Olmsted | Ohio basin | 0.74 | 4.7 | 3 |

The turbidity changes on the Upper Colorado are almost twice as large as in the Ohio basin (0.81 and 0.43 at 2 days), but its model error is larger too (0.68 and 0.41, unseen year). The two ratios are therefore closer than expected, and neither system is an extrapolation as a whole.

**Result of the gap tests and judgement, 30 December 2026.** The gap models were started after the prediction above was written.

| Gap (days) | Upper Colorado: predicted (%) | Observed (%) | 95 % interval | Ohio basin: predicted (%) | Observed (%) | 95 % interval |
|---|---|---|---|---|---|---|
| 1 | 4.3 | 5.8 | 3.4 to 8.7 | 2.7 | 2.8 | 1.9 to 3.8 |
| 2 | 11.9 | 16.2 | 11.7 to 21.2 | 9.5 | 9.9 | 7.2 to 13.0 |
| 3 | 19.1 | 25.0 | 18.5 to 32.8 | 18.2 | 18.4 | 14.2 to 23.4 |
| 4 | 27.6 | 29.8 | 23.0 to 38.1 | 28.4 | 28.0 | 22.5 to 34.6 |
| 5 | 34.0 | 37.1 | 28.9 to 47.0 | 36.8 | 36.3 | 30.1 to 43.9 |

**Gap limit on the Upper Colorado: 1 day, as predicted.** Both parts give 1 day.

**Gap limit in the Ohio basin: 2 days for the whole system, as predicted, but not general.** The 2-day rise of 9.9 % is just below the limit of 10 %. The tributaries reach 11.8 % and pass only at 1 day.

| Check at 2 days | Needed | Upper Colorado | Outcome | Ohio basin | Outcome |
|---|---|---|---|---|---|
| A. Order of the stations | at least 0.83 | 0.26 | fails | 0.31 | fails |
| B. Whole system | within 5 points | 4.4 points | passes | 0.4 points | passes |
| C. Better than no explanation | smaller error than the constant | 10.5 against 15.1 points | passes | 3.3 against 3.7 points | passes |

**Verdict by the rule above: mixed in both systems (two of three checks pass).** The level of the loss is predicted, the order of the stations is not. Over all 12 stations together, the rank correlation at 2 days is 0.47, below the 5 % level of 0.50.

- **Robustness, Upper Colorado:** the limit is 1 day in all 17 runs, also with the published medians.
- **Robustness, Ohio basin:** the limit is 1 day in 17 of 20 runs and 2 days in 3. These runs use smaller forests, and with all data they give 10.4 % at 2 days.
- **Largest misses on the Upper Colorado at 2 days:** Green River (43 % observed, 11 % predicted) and State Line (39 % and 19 %). At these two stations even 1 day fails.
- **Before or after the image, at 2 days:** 14.9 % and 17.0 % on the Upper Colorado, 12.9 % and 9.0 % in the Ohio basin.
- **High-turbidity days:** the rise at 1 day is 28 % on the Upper Colorado (112 images) and 18 % in the Ohio basin (173 images). The model is poor on these days even without a gap, so these numbers are not informative by the rule.

### Second results, 30 Dec 2026

These results are for the comparison table only. They do not change the verdict. The ratio is the error divided by the error of the regional model (station unseen). The limit is 1.2.

| Question | Upper Colorado | Ohio basin |
|---|---|---|
| Old models unchanged | all fail | only the model of all earlier data together passes; the others fail (scores not shown, see ../data_sources.md) |
| Local pairs alone: 5, 10, 20, 50, 100 | 2.02, 1.32, 1.14, 0.97, 0.90 | 2.28, 1.52, 1.29, 1.05, 0.95 |
| Local pairs needed | 20 | 50 |
| Vistula + Elbe plus local pairs: pairs needed | not shown, see ../data_sources.md | not shown, see ../data_sources.md |
| Vistula + Elbe with a straight-line correction | not shown, see ../data_sources.md | not shown, see ../data_sources.md |
| 200 pairs from 1, 2, 3, 5 other stations | 1.29, 1.13, 1.07, 1.04 | 1.71, 1.48, 1.31, 1.22 |

- **Upper Colorado, 20 local pairs:** this holds for the whole system. At four of the six stations the ratio is still 1.23 to 1.30. With 50 pairs all six stations pass.
- **Repeats:** 100 for all cases, but 12 where a large old data set is trained together with local pairs.
- **Technical note:** the computer ran out of memory during these repeats. The run was continued from the saved repeats, with the same seeds, and all 100 are complete.
- **Correction, 30 Dec 2026, 12:30 UTC:** in the last row of this table (200 pairs from 1, 2, 3, 5 other stations) the two columns were swapped when the numbers were copied. They are now correct. The result tables were always right, and no other number changes.
