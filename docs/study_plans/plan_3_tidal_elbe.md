# Tidal Elbe study protocol

First version: Dec 29, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

This study tests one explanation on new data: a time gap costs more where turbidity makes rare, large changes that are big compared with the model error. The rules below are written before any model is run on the tidal Elbe. The result is reported even if the explanation fails.

## What is tested

In the Elbe in Saxony, Missouri + Kansas and the California Delta, this ratio went together with the error rise (rank correlation 0.77 over 36 stations at a 2-day gap). The measure was chosen after seeing those results, so it is not yet proven.

**Ratio** = root mean square change of the logarithm of turbidity in k days, divided by the model error without a gap.

## Order of the work

- Extract the images and build the pairs.
- Run only the model without a gap (R² and error).
- Calculate the ratio, then write the predicted error rise and the predicted gap limit in the change log of this document.
- Only then run the models with a gap and compare.

## The prediction rule (fixed now)

The line was fitted on the 36 stations of the three finished systems: predicted rise (%) = a + b × ratio. The numbers will not be changed.

| Gap (days) | a | b | Ratio at which the rise reaches 10 % |
|---|---|---|---|
| 1 | −1.91 | 7.53 | 1.58 |
| 2 | −6.98 | 15.80 | 1.07 |
| 3 | −13.27 | 23.04 | 1.01 |
| 4 | −19.91 | 30.06 | 0.99 |
| 5 | −25.02 | 34.25 | 1.02 |

The predicted limit is the largest gap for which this gap and all smaller gaps have a predicted rise of at most 10 %.

## How the explanation is judged

The 2-day gap decides, because the ratio was chosen there. Gaps of 1, 3, 4 and 5 days are second results.

| Check | Passes if |
|---|---|
| A. Order of the stations | rank correlation between ratio and observed rise is at least 0.64 over the 8 stations (one-sided 5 % level) |
| B. Whole system | observed rise is within 5 percentage points of the predicted rise |
| C. Better than no explanation | the mean absolute error of the 8 station predictions is smaller than when every station gets the mean rise of the 36 earlier stations |

- **Supported:** A, B and C pass.
- **Mixed:** two of the three pass.
- **Not supported:** one or none passes.
The 5-point margin comes from a check on the old data. When one system was left out and predicted from the other two, the mean miss at 2 days was at most 4.4 points. At 5 days it was up to 18 points, so the line is not reliable for long gaps.

## Data

| Item | Value |
|---|---|
| Stations | 8, near the surface, from Hamburg to Rhinplate |
| Part 1, Hamburg | Bunthaus, Seemannshöft, Blankenese |
| Part 2, lower river | D1 Hanskalbsand, D2 Juelsand, Grauerort, D3 Pagensand, D4 Rhinplate |
| Field data | turbidity every 5 to 30 minutes, 2017 to 2025; Seemannshöft ends on 30 June 2023, Bunthaus and Blankenese at the end of 2024 |
| Images | Sentinel-2 L2A, 3×3 window of 10 m pixels, 9 of 9 clear water pixels |
| Same-day pairs | about 2,500 to 3,000 expected, about 170 at Bunthaus (rough estimate) |

- **Daily mean:** at least 75 % of the expected values of a day, in Central European Time (UTC+1), the time zone of the files.
- **Value at the image:** the nearest value within 15 minutes of the overpass.
- **Near-bed sensors are not used.** A satellite sees the surface.
- **Image point:** the water point farthest from the banks within 150 m of the station. It is checked on a satellite picture before the extraction.
- **Low values:** negative values are removed, and values below 1 are set to 1, as in the Delta.
- **Minimum:** a station with fewer than 100 same-day pairs is left out. Check A then uses the 5 % limit for the smaller number of stations.

## Model and gap tests

- **Model:** random forest, 1000 trees, mtry 3, node size 5, the same 20 predictors, target = logarithm of turbidity.
- **Headline accuracy:** station and year both unseen. The out-of-bag value is never reported as accuracy.
- **Gap in days:** training values 0 to 5 days from the image, random side, 10 repeats, tested on same-day values of an unseen year.
- **Gap in hours (second result):** 0, 1, 2, 3, 6, 12 and 24 hours, as in the Delta.
- **Pass rule:** the error rises by at most 10 % and the upper 95 % limit stays below 20 %, for one field programme and for the average of 10. A limit is general only if both parts pass.
- **Weak model rule:** if R² without a gap is below 0.30, the gap test is called not informative and the explanation is not judged.
- **Uncertainty:** 2,000 bootstrap draws of 14-day blocks, all stations of a block together. Shuffle test: 499 runs.
- **Robustness:** without each station, each year, possible glint or haze (B11 above 0.05), and images where a band is zero.
- **Second results, for the comparison table only:** the old models unchanged, the number of local pairs needed for repair, and more stations against more dates, with the same rules as in the Delta.

## Differences from the earlier studies

| Item | Vistula thesis | Elbe in Saxony | Missouri + Kansas | Delta | Tidal Elbe | Reason |
|---|---|---|---|---|---|---|
| Stations | 16 | 3 | 12 | 21 | 8 | All suitable stations are used |
| Field value | Lab sample | Daily mean | Daily mean | Daily mean and value at the image | Daily mean and value at the image | Same as the Delta, so they can be compared |
| Water | River | River | Two rivers | Tidal channels | Wide tidal river | Sensors with a long record |
| Explanation of the gap limit | Not studied | Not studied | Not studied | Found after the results | Predicted before the results | A real test |

## Limits of the study

- This is the tidal part of the same river as in the first paper, far downstream and below the weir at Geesthacht. It must be called the tidal Elbe, not a new river.
- Eight stations are few. A failed check A can also mean too few stations, and the stations are neighbours in one river.
- The model error is part of the ratio and also part of the error rise. Some agreement is therefore expected from arithmetic alone, and passing the checks does not prove a cause.
- Sentinel-2 passes at about the same clock time, while the tide shifts every day. A gap in days therefore also changes the phase of the tide.
- Three organisations run the sensors, so the levels may differ between stations.
- The river is wide, so the water at the sensor and in the image window can differ.

## Already known before writing

No satellite reflectance was compared with turbidity here, and no change between days was calculated. These facts were already seen:

- the number of clear images in 2019, 2022 and 2024, with a simple cloud mask
- the median turbidity around the overpass: 17 at Bunthaus, 48 to 125 at the other stations
- the highest 5 % of these values: above 33 at Bunthaus, above 105 to 346 at the other stations
- the approximate river width: 200 m at Bunthaus, 480 m or more at the others

## Change log

**Prediction, written on 29 December 2026 (18:12 UTC), after the model without a gap and before any gap model.** Pairs: 2,192 on the same day, 2,018 with a daily mean on all days from −5 to +5. All 8 stations have more than 100 same-day pairs (Bunthaus 119). R² without a gap is 0.36 with station and year unseen and 0.46 with the year unseen, so the test counts as informative (limit 0.30), but the model is weak.

| Gap (days) | Ratio, whole system | Predicted rise (%) |
|---|---|---|
| 1 | 0.22 | −0.2 |
| 2 | 0.32 | −1.9 |
| 3 | 0.39 | −4.2 |
| 4 | 0.46 | −5.9 |
| 5 | 0.51 | −7.6 |

| Station | Ratio at 2 days | Predicted rise at 2 days (%) |
|---|---|---|
| Grauerort | 0.43 | −0.1 |
| Blankenese | 0.41 | −0.5 |
| Seemannshöft | 0.40 | −0.7 |
| Bunthaus | 0.38 | −1.1 |
| D1 Hanskalbsand | 0.28 | −2.6 |
| D3 Pagensand | 0.27 | −2.7 |
| D4 Rhinplate | 0.24 | −3.2 |
| D2 Juelsand | 0.22 | −3.5 |

- **Predicted limit:** 5 days or more, for the whole system and for every station.
- **Check B passes if** the observed rise at 2 days is between −6.9 % and +3.1 %.
- **Check C compares with** the mean rise of the 36 earlier stations at 2 days, which is 7.1 %.
- **Known weakness before the test:** almost all ratios are lower than any ratio of the earlier stations (0.43 to 1.63), so the line is used outside its range. A real fall of the error is not expected; the meaning is “no clear rise”. The numbers stay as the rule gives them.
- **Second known weakness:** the ratios of the 8 stations are close together, so check A is a hard test.
**Result of the gap test in days, 29 December 2026: mixed (two of three checks pass).**

| Check at 2 days | Result |
|---|---|
| A. Order of the stations | fails: rank correlation −0.12, needed 0.64 |
| B. Whole system | passes: predicted −1.9 %, observed −0.4 % |
| C. Better than no explanation | passes: mean error 1.8 points against 7.5 |

- Observed change of the error at 1 to 5 days: −0.2, −0.4, −0.4, −0.3 and −0.2 %. All gaps pass the 10 % rule, as predicted.
- At 4 and 5 days the line predicts a fall of 6 to 8 % that did not happen. The straight line is therefore wrong below its range.
- R² without a gap (year unseen) is 0.33 for the lower river and 0.16 for the Hamburg part, so the gap test is not informative for Hamburg alone.
**Result of the gap test in hours (second result), 29 December 2026: gaps of 2 and 3 hours fail.** Values at the image, 2,096 images, R² without a gap 0.58 (year unseen).

| Gap (hours) | Error rise (%) | 95 % interval | 10 % rule |
|---|---|---|---|
| 1 | +2.9 | 1.6 to 4.2 | passes |
| 2 | +10.6 | 8.3 to 12.9 | fails |
| 3 | +17.4 | 14.3 to 20.3 | fails |
| 6 | +3.3 | 1.9 to 4.6 | passes |
| 12 | +1.0 | 0.2 to 1.7 | passes |
| 24 | +2.7 | 1.5 to 3.8 | passes |

- The loss comes from the lower river (+24.9 % at 3 hours). Hamburg has R² 0.23, so its hour test is not informative.
- Training on daily means instead of the value at the image gives 8.1 % more error at the image time (5.9 to 10.4).
- Robustness, 19 runs without one station, one year or doubtful values: the limit in days is always 5 or more. In hours, 3 hours always fails and 2 hours fails in 17 runs.
- Exploratory, calculated after this result: the ratio is highest at 2 and 3 hours (1.24 and 1.40) and lowest at 12 hours (0.72). This fits the explanation but was not predicted in advance, so it does not change the verdict.
- Correction: the ratio at 3 days in the prediction table is 0.39 (0.395), first shown as 0.40. The predicted rise is unchanged.
**Other second results, 29 December 2026.**

| Question | Result |
|---|---|
| Old models unchanged | all six fail: error 1.86 to 2.66 times the regional error (limit 1.2) |
| Local pairs alone, 5 / 10 / 20 / 50 / 100 | error ratio 1.07 / 0.95 / 0.91 / 0.85 / 0.83, so 5 pairs pass |
| Vistula + Elbe data plus local pairs | not shown, see ../data_sources.md |
| Vistula + Elbe model, straight-line correction | not shown, see ../data_sources.md |
| 200 pairs from 1 / 2 / 4 / 7 stations | error ratio 1.25 / 1.18 / 1.11 / 1.09, so more stations are better |

- The regional model is weak here, so the repair limit is easy to reach. It does not mean that 5 samples give a good model.
- Difference from the plan: old data of Missouri + Kansas, the Delta and all rivers mixed with local pairs used 25 instead of 100 draws, to save time. These cases do not decide.
- Extra check after the results, on the same 2,186 pairs with station and year unseen: R² is 0.36 with daily means and 0.49 with the value at the image, but the RMSE does not fall (0.53 and 0.54). Training without Bunthaus changes R² at the other 7 stations only from 0.32 to 0.34.
**Three extra tests, approved by the author on 29 December 2026. These rules were written before the tests were run.** They are exploratory: the main results were already known. The planned result stays the headline (random forest, daily mean, verdict mixed). All outcomes are reported, and no further model tests follow.

All versions in one test use the same pairs. The main measure is the RMSE of the logarithm of turbidity with station and year unseen; the 95 % interval comes from 2,000 draws of 14-day blocks. Year unseen is a second result.

| Test | Versions | How it is judged |
|---|---|---|
| 1. Field value (tidal Elbe and Delta) | value at the image, mean of ±1 hour, daily mean | each version is trained on its own value and tested on the value at the image. A version is better than the daily mean if the RMSE falls by at least 5 % and the interval excludes zero. It is general only if this holds in both systems. The test on the other two values is also shown, because testing on the value at the image favours that version |
| 2. Algorithm (tidal Elbe) | random forest, XGBoost, simple linear model with three bands | the method is a main cause of the weakness if another algorithm lowers the RMSE by at least 10 % and the interval excludes zero, with the daily mean. If not, the weakness lies mainly in the data |
| 3. Tide as input (tidal Elbe) | random forest with and without tide | the tide helps if the RMSE for the value at the image falls by at least 5 % and the interval excludes zero |

- XGBoost uses one fixed setting without tuning: 500 trees, depth 4, learning rate 0.05, 80 % of rows and columns per tree. The simple model uses the logarithm of bands B4, B5 and B8A.
- Tide inputs: hour within the tide (as sine and cosine), predicted water level and predicted tidal range. The portal gives water levels in our period only for Grauerort and Krautsand, and only until November 2021. The tide is therefore predicted from the Grauerort record for all years, and the travel time to the other stations is estimated from the distance. This makes the tide inputs approximate, so a missing gain would not prove that the tide is unimportant.
**Result of the three extra tests (exploratory), 29 December 2026: only a field value near the image helps, and only in the tidal Elbe.** Change of the RMSE with station and year unseen; below zero is better.

| Test | Comparison | Change (95 % interval) | Outcome by the rule |
|---|---|---|---|
| 1. Field value, tidal Elbe (2,174 pairs) | value at the image against daily mean | −7.2 % (−8.9 to −5.5) | better |
| 1. Field value, tidal Elbe | mean of ±1 hour against daily mean | −6.3 % (−7.6 to −5.0) | better |
| 1. Field value, Delta (6,232 pairs) | value at the image against daily mean | −1.9 % (−2.6 to −1.3) | below 5 %, so not general |
| 1. Field value, Delta | mean of ±1 hour against daily mean | −1.8 % (−2.5 to −1.2) | below 5 %, so not general |
| 2. Algorithm, daily mean | XGBoost against random forest | −0.4 % (−2.0 to 1.3) | the method is not a main cause |
| 2. Algorithm, daily mean | simple linear model against random forest | +20.0 % (16.7 to 23.7) | worse |
| 3. Tide, value at the image | with tide against without | +0.9 % (0.3 to 1.5) | no gain |
| 3. Tide, daily mean | with tide against without | −1.8 % (−2.7 to −0.8) | below 5 % |

- Test 1 on the other two values, tidal Elbe: tested on the mean of ±1 hour, both near-image versions are 4.8 to 4.9 % better. Tested on the daily mean, the value at the image is 3.2 % worse and the mean of ±1 hour is equal (+0.8 %, −0.9 to 2.4).
- With only the year unseen, all outcomes are the same.
- Difference from the plan: the Delta forests have 300 trees instead of 1,000, to save time. On the tidal Elbe this choice changed the results by at most 0.5 points.
- XGBoost was not tuned and deep learning was not tested. The verdict on the explanation stays mixed.
| Date | Change |
|---|---|
| 29 Dec 2026 | First version, written before any model on the tidal Elbe. Approved by the author on 29 December 2026, before any model was run. |

## Sources

- Field data: [German coastal data portal](https://www.kuestendaten.de/DE/Services/Messreihen_Dateien_Download/Download_Zeitreihen_node.html), read 29 December 2026
- Station periods and quality checks: [Oxygen in the tidal Elbe 2011–2024](https://oa.tib.eu/renate/server/api/core/bitstreams/949c8745-6a36-4321-a11f-cf41c0bc83ac/content)
- Same design: [California Delta study protocol](plan_2_california_delta.md)
