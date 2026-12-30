# Nakdong study protocol

First version: Dec 29, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

This study repeats the test of one explanation on the Nakdong River in South Korea: a time gap costs more where turbidity changes are large compared with the model error. The rules below are written before any model is run on the Nakdong. The result is reported even if the explanation fails, and this is the last river of paper 2.

## What is tested

**Ratio** = root mean square change of the logarithm of turbidity in k days, divided by the model error without a gap.

In 36 stations of the Elbe in Saxony, Missouri + Kansas and the California Delta, this ratio went together with the error rise (rank correlation 0.77 at a 2-day gap). On the tidal Elbe the result was mixed: two of three checks passed.

## Order of the work

- Extract the images and build the pairs.
- Run only the model without a gap (R² and error).
- Calculate the ratio, then write the predicted error rise and the predicted gap limit in the change log of this document.
- Only then run the models with a gap and compare.

## The prediction rule (fixed now)

Predicted rise (%) = a + b × ratio. These are the same numbers as in the tidal Elbe study, fitted on the 36 earlier stations. The tidal Elbe results are not used to change them.

| Gap (days) | a | b | Ratio at which the rise reaches 10 % |
|---|---|---|---|
| 1 | −1.91 | 7.53 | 1.58 |
| 2 | −6.98 | 15.80 | 1.07 |
| 3 | −13.27 | 23.04 | 1.01 |
| 4 | −19.91 | 30.06 | 0.99 |
| 5 | −25.02 | 34.25 | 1.02 |

The predicted limit is the largest gap for which this gap and all smaller gaps have a predicted rise of at most 10 %.

## How the explanation is judged

The 2-day gap decides. Gaps of 1, 3, 4 and 5 days are second results.

| Check | Passes if |
|---|---|
| A. Order of the stations | rank correlation between ratio and observed rise is at least 0.48 over the 13 stations (one-sided 5 % level) |
| B. Whole system | observed rise is within 5 percentage points of the predicted rise |
| C. Better than no explanation | the mean absolute error of the station predictions is smaller than when every station gets the mean rise of the 36 earlier stations |

- **Supported:** A, B and C pass.
- **Mixed:** two of the three pass.
- **Not supported:** one or none passes.

## Data

| Item | Value |
|---|---|
| Part 1, upper (above Gangjeong-Goryeong weir) | Hoesang, Sinam, Dogae, Haepyeong, Chilgok, Waegwan, Dasan |
| Part 2, lower | Goryeong, Jeokpo, Chilseo, Cheongam, Changam, Sangdong |
| Field data | confirmed daily turbidity of the automatic network, 2017 to 2025 (Chilseo from 2018), [Water Environment Information System](https://water.nier.go.kr/web/autoMeasure/confirm?pMENU_NO=7) |
| Reuse terms | the same agency offers the results of this network as [open data](https://www.data.go.kr/data/15081073/openapi.do) with no restriction on use. The website’s own copyright page asks users to contact the agency for material without an open licence mark, and the data page shows no mark |
| Images | Sentinel-2 L2A, 3×3 window of 10 m pixels, 9 of 9 clear water pixels |

- **Gumi is left out of the main analysis.** The agency describes it as standing where a side stream with treated wastewater joins the river, so it may not show the main river. All results are also reported with Gumi.
- **Daily value:** the daily value published by the agency is used as it is.
- **Image point:** the agency gives addresses, not coordinates. Each river position was set from the bridge or weir distance named by the agency. The image point is the water farthest from the banks within 200 m. The position along the river can be wrong by a few hundred metres.
- **Low values:** values below 1 are set to 1, as in the Delta and the tidal Elbe.
- **Minimum:** a station with fewer than 100 same-day pairs is left out. Check A then uses the 5 % limit for the smaller number of stations.
- **Raw field data** are not published in our repository. The source and the download steps are given instead.

## Model and gap tests

- **Model:** random forest, 1000 trees, mtry 3, node size 5, the same 20 predictors, target = logarithm of turbidity.
- **Headline accuracy:** station and year both unseen. The out-of-bag value is never reported as accuracy.
- **Gap in days:** training values 0 to 5 days from the image, random side, 10 repeats, tested on same-day values of an unseen year.
- **Pass rule:** the error rises by at most 10 % and the upper 95 % limit stays below 20 %, for one field programme and for the average of 10. A limit is general only if both parts pass.
- **Weak model rule:** if R² without a gap is below 0.30, the gap test is called not informative and the explanation is not judged. The R² used here is the headline one, with station and year unseen.
- **Uncertainty:** 2,000 bootstrap draws of 14-day blocks, all stations of a block together. Shuffle test: 499 runs.
- **Robustness:** without each station, each year, possible glint or haze (B11 above 0.05), images where a band is zero, and with Gumi.
- **Second results, for the comparison table only:** the old models unchanged, the number of local pairs needed for repair, and more stations against more dates, with the same rules as before.

## Differences from the earlier studies

| Item | Vistula thesis | Elbe in Saxony | Missouri + Kansas | Delta | Tidal Elbe | Nakdong | Reason |
|---|---|---|---|---|---|---|---|
| Stations | 16 | 3 | 12 | 21 | 8 | 13 (+ Gumi) | All suitable stations are used |
| Field value | Lab sample | Daily mean | Daily mean | Daily mean and value at the image | Daily mean and value at the image | Published daily value | No tide, so gaps in hours are not tested |
| Water | River | River | Two rivers | Tidal channels | Wide tidal river | River with a chain of weirs | A new continent and clear water |
| Image point | Mid-channel | Mid-channel | Mid-channel | Mid-channel | Within 150 m of the station | Within 200 m of the estimated position | Only addresses are published |
| Explanation of the gap limit | Not studied | Not studied | Not studied | Found after the results | Predicted before the results | Predicted before the results | A second real test |

## Limits of the study

- The water is clear: 58 % of the pairs in the first check were below 5 NTU. A weak model is likely, and the gap test may turn out not informative.
- Weirs slow the river, so it behaves partly like a chain of lakes.
- The model error is part of the ratio and also part of the error rise. Some agreement is therefore expected from arithmetic alone, and passing the checks does not prove a cause.
- The stations are neighbours in one river, so they are not fully independent.

## Already known before writing

More was seen here than before the tidal Elbe study, because the river was first checked for suitability. No model was run and no error rise was calculated, but these facts were already seen:

- the number of clear images and pairs per station from 2018 to 2025, with a simple cloud mask and rough image points
- the rank correlation between single bands and turbidity: 0.44 for all stations together, and −0.06 at Gumi. This was seen before Gumi was left out
- the median turbidity of each station, 3 to 7 NTU
- **the size of the turbidity changes over 1, 2, 3 and 5 days at each station**, which is one half of the ratio. At 2 days it is 0.35 to 0.58 on the logarithmic scale. The other half, the model error, is not known

## Change log

- 29 December 2026: first version, before the image extraction for the models.
- 29 December 2026, 20:50 UTC: The author approved this plan. At that time the pairs were built and no model had been run.
- Pairs: 5,086 on the same day at the 13 stations, 4,052 of them with a field value on all days from −5 to +5. Every station has at least 230 same-day pairs. 59 % of the values are below 5 NTU, and 189 are above 20 NTU. Gumi has 409 more pairs.
**Prediction, written on 29 December 2026 (21:06 UTC), after the model without a gap and before any gap model.** R² without a gap is 0.45 with station and year unseen (95 % interval 0.39 to 0.49), so the test counts as informative (limit 0.30). The ratio uses the 4,052 images with a field value on all days from −5 to +5.

| Gap (days) | Ratio, whole river | Predicted rise (%) |
|---|---|---|
| 1 | 0.39 | 1.0 |
| 2 | 0.60 | 2.6 |
| 3 | 0.73 | 3.4 |
| 4 | 0.81 | 4.5 |
| 5 | 0.90 | 5.8 |

**Predicted limit for the whole river: 5 days, the longest gap tested.** The same holds for every station except Dasan (3 days).

| Station | Ratio at 2 days | Predicted rise at 2 days (%) |
|---|---|---|
| Dasan | 0.77 | 5.1 |
| Chilgok | 0.71 | 4.2 |
| Goryeong | 0.70 | 4.0 |
| Dogae | 0.64 | 3.1 |
| Changam | 0.60 | 2.6 |
| Sangdong | 0.60 | 2.5 |
| Hoesang | 0.60 | 2.5 |
| Sinam | 0.58 | 2.2 |
| Chilseo | 0.56 | 1.9 |
| Jeokpo | 0.56 | 1.8 |
| Waegwan | 0.55 | 1.7 |
| Haepyeong | 0.49 | 0.8 |
| Cheongam | 0.44 | 0.0 |

The ratios of the stations are close together (0.44 to 0.77), so the order of the stations (check A) is hard to predict.

**Result of the gap test and judgement, 29 December 2026 (21:43 UTC).** The gap models were started after the prediction above was written.

| Gap (days) | Predicted rise (%) | Observed rise (%) | 95 % interval |
|---|---|---|---|
| 1 | 1.0 | 0.6 | 0.4 to 0.9 |
| 2 | 2.6 | 1.5 | 0.9 to 2.1 |
| 3 | 3.4 | 2.5 | 1.6 to 3.7 |
| 4 | 4.5 | 3.6 | 2.3 to 5.4 |
| 5 | 5.8 | 4.5 | 3.1 to 6.5 |

**Gap limit: 5 days, the longest gap tested, as predicted.** The whole river and both parts pass at every gap.

| Check at 2 days | Needed | Observed | Outcome |
|---|---|---|---|
| A. Order of the stations | at least 0.48 | 0.02 | fails |
| B. Whole river | within 5 points | 1.1 points | passes |
| C. Better than no explanation | below 5.5 points | 1.4 points | passes |

**Verdict by the rule above: mixed (two of three checks pass).** This is the same outcome as on the tidal Elbe: the level is predicted well, the order of the stations is not.

- Second result: at 4 and 5 days the rank correlation is 0.56 and 0.52. These gaps do not decide.
- Correction: R² without a gap with station and year unseen is 0.4447, so it rounds to 0.44, not 0.45 as written above. The limit of 0.30 is passed in both cases.
**Second results and checks, 29 December 2026 (22:55 UTC). All analyses are finished; the verdict does not change.**

- **Robustness:** the limit is 5 days in all 24 runs without one station, one year or doubtful images. With Gumi it is also 5 days (R² 0.37 on all 14 stations).
- **Shuffle test:** p = 0.002 (499 runs).
- **Before or after the image:** no difference (5.1 % and 5.2 % at 5 days). Exploratory: 6.5 % at 7 days and 9.2 % at 10 days.
- **High-turbidity days (209 images):** 5.4 % at 2 days and 12.9 % at 4 days, but the model is poor on these days even without a gap.
- **Old models unchanged:** none passes. The Delta model comes close, with rank correlation 0.48 (needed 0.50) and 1.17 times the regional error (limit 1.2). The others have 1.55 to 3.92 times the regional error.
- **Local repair:** local pairs alone pass with 100 pairs (1.15); 50 pairs give 1.23.
- **Stations or dates:** with 200 pairs the error ratio is 1.19 with 1 station and 1.13 with 12 stations.
- **Change from the earlier studies:** the large old data sets plus local pairs used 12 of the 100 random draws instead of 25, to save computing time. These cases do not decide.
