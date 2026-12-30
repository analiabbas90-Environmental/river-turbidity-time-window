# Paper 2: literature check and test plan on time window and sample number

First version: Dec 30, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

**The question is partly open.** Several studies already say that a wider time window gives more pairs but worse ones. In the studies we could check, the number of pairs and the time gap changed together. We found none that measured how many gapped samples replace one same-day sample, or predicted this for a new river. This plan tests that. The author approved it on 30 Dec 2026, before any model was run.

## Results (30 Dec 2026)

**All three checks pass with all three models, but B and C pass only just with the Random Forest.** The strongest result is practical: when field visits are not timed to the satellite, using same-day pairs only gave the largest error in all six systems.

| Check | Random Forest | Larger end nodes | Linear regression |
|---|---|---|---|
| A. Formula within a factor of 1.5 (needed 4 of 6) | 5 of 6 | 5 of 6 | 5 of 6 |
| A. Average log error, formula against common value | 0.35 against 0.57 | 0.32 against 0.55 | 0.28 against 0.49 |
| B. Rate higher at 200 than at 50 samples (needed 4) | 4 of 6 | 4 of 6 | 5 of 6 |
| C. Best window narrower after 4 years (needed 4) | 4 of 6 | 4 of 6 | 6 of 6 |

**How many samples with a 2-day gap replace one same-day sample** (Random Forest, 95% range from 14-day blocks):

| System | Predicted | Found at 50 samples | Found at 200 samples |
|---|---|---|---|
| Tidal Elbe | 1.1 | 1.0 (1.0 to 1.0) | 0.9 (0.9 to 1.0) |
| Nakdong | 1.4 | 1.1 (1.1 to 1.2) | 1.3 (1.2 to 1.3) |
| California Delta | 1.6 | 1.1 (1.0 to 1.1) | 1.4 (1.2 to 1.5) |
| Ohio basin | 2.1 | 1.4 (1.3 to 1.5) | 2.0 (1.7 to 2.8) |
| Missouri + Kansas | 2.6 | 2.1 (1.9 to 2.4) | 2.9 (2.1 to not reached) |
| Upper Colorado | 2.4 | 5.4 (3.4 to 14.2) | not reached with 800 pairs |

**Best window for one visit every 14 days at 5 stations** (Random Forest; in brackets, the error reduction of the window with the lowest error against same-day pairs only):

| System | 1 year | 2 years | 4 years |
|---|---|---|---|
| Tidal Elbe | ±2 days (12%) | ±1 day (9%) | ±1 day (7%) |
| Nakdong | ±2 days (17%) | ±2 days (13%) | ±1 day (11%) |
| California Delta | ±2 days (23%) | ±2 days (21%) | ±2 days (17%) |
| Ohio basin | ±2 days (25%) | ±2 days (19%) | ±1 day (15%) |
| Missouri + Kansas | ±2 days (28%) | ±2 days (18%) | ±1 day (12%) |
| Upper Colorado | ±1 day (25%) | ±1 day (11%) | ±1 day (7%) |

A 1-day window gave almost three times as many pairs as the same day only, for example 30 instead of 11 in one year on the Missouri + Kansas.

**What to be careful about**

- The formula was too high in five systems and much too low on the Upper Colorado. It is a rough guide, not an exact number.
- In the three slow systems, a rate near 1 is easy to predict. The real test is the three fast systems, and one of them failed.
- With linear regression, the best window after 4 years is the same day in the three fast systems. The narrowing is general, but the exact window depends on the model.
- In these tables the visits were not timed to the satellite. Test 4 at the end of this document covers visits on overpass days.
**Second results (60 draws, descriptive):** giving gapped pairs a lower weight changed the error by 2% or less. Samples 2 days before and 2 days after the image cost about the same, unlike in the Elbe paper. At stations that the model had not seen, a 2-day gap still raised the error in the fast systems.

## Proposed message

**One same-day sample is worth a number of gapped samples, and that number can be estimated before a field campaign.** We call it the exchange rate.

- With few samples, a wider window should help, because extra pairs are worth more than the small gap error.
- With many samples, a wider window should stop helping or do harm.
- The point where this changes should depend on how fast the river changes.
This is a hypothesis. The result may also be simple, for example “same-day always wins”.

## What earlier studies did

| Study | Water and windows | Number of pairs held equal? | What it leaves open |
|---|---|---|---|
| [Zhou et al. 2024](https://www.sciencedirect.com/science/article/pii/S1569843224003133) | Yangtze region lakes and reservoirs, 0 to ±5 days; Wuhan lakes, ±1 day to all pairs | No: 895 pairs (all), 533 (±5), 315 (±3), 160 (±1) | **Closest study.** It saw the error rise again at ±1 day and blamed the small sample. It did not separate the two effects. |
| [Kayastha et al. 2022](https://mdpi.com/2072-4292/14/4/846/htm) | 10 Oklahoma reservoirs, 0 to ±5 days, chlorophyll-a | No: pairs were added as the window grew | Window advice per satellite, not per water body |
| [Park et al. 2024](https://www.mdpi.com/2072-4292/16/15/2761/htm) | Ohio lakes, 0 to ±5 days, chlorophyll-a | No | Accepts up to about 4 days to gain pairs; uses weights |
| [Schröder et al. 2024](https://fib-ev.de/app/uploads/2024/09/Schroeder-Schmidt-Kutzner-et-al.-2024.pdf) | Sentinel-2 and Sentinel-3 products, 0, ±1, ±5 days | No: ±1 day gave about 2.5 times the pairs, ±5 days about 5 times | Validation, not training |
| [Lamas-Torres et al. 2027](https://www.sciencedirect.com/science/article/abs/pii/S0272771426005998) | Coastal lagoon, turbidity, ±1 to ±6 days | No: 31 to 84 pairs | One site; best balance at ±3 days |
| [LAGOS-US LANDSAT preprint, 2024](https://www.biorxiv.org/content/10.1101/2024.05.10.593626v1.full.pdf) | US lakes, ±1 to ±7 days | Not reported | Best window depends on how fast the variable changes: 1 day for turbidity |
| Our Elbe paper (v11) | One river, daily stations | Yes, in one exploratory check | One river, no exchange rate, no rule for other rivers |

**Three more texts, checked on 30 Dec 2026 after the plan was fixed:**

- [Dethier et al. 2020](https://www.researchgate.net/publication/342061153_Toward_Improved_Accuracy_of_Remote_Sensing_Approaches_for_Quantifying_Suspended_Sediment_Implications_for_Suspended-Sediment_Monitoring) (Landsat, suspended sediment, **rivers**) is as close to our question as Zhou et al. They tested windows of 0 to 8 days, looked at how fast sediment changes at 81 daily stations, and chose ±2 days because it added pairs with little extra uncertainty. In a separate test they asked how many local samples are needed. The two were not varied together: the sample test used only the ±2-day data set. The full text (without its supplement) was checked and gives no exchange rate.
- [Valencius et al. 2026](https://agupubs.onlinelibrary.wiley.com/doi/10.1029/2025WR041855) (Sentinel-2, rivers) used ±4 days to gain pairs and did not compare windows for training. The bias was slightly higher for longer gaps.
- [USGS guideline, Nardelli et al. 2026](https://doi.org/10.3133/tm1D13) prefers the same day and says that longer gaps are more acceptable in stable waters. It gives no rule for exchanging gap against number of samples.
[Prum et al. 2026](https://www.nature.com/articles/s41598-026-58139-0) (Landsat, rivers worldwide) accepted ±1 day as a compromise between more pairs and a narrow window. They did not test this choice. Even the largest database, with 240,224 pairs, therefore sets its window by judgement.

“We found none” is not proof that none exists. Dethier et al. 2020 and Zhou et al. 2024 are the two papers that the introduction must discuss first.

## The prediction, written before the test

If gap errors were purely random, the exchange rate would be 1 + (river change in k days ÷ model error)². Both numbers already exist for all six systems.

| System | 1 day | 2 days | 3 days |
|---|---|---|---|
| Tidal Elbe | 1.1 | 1.1 | 1.2 |
| Nakdong | 1.2 | 1.4 | 1.5 |
| California Delta | 1.3 | 1.6 | 1.8 |
| Ohio basin | 1.4 | 2.1 | 2.9 |
| Upper Colorado | 1.7 | 2.4 | 3.0 |
| Missouri + Kansas | 1.6 | 2.6 | 3.4 |

Example: on the Missouri + Kansas, 50 same-day samples should be worth about 130 samples with a 2-day gap. The formula is a simple approximation, and gap errors are not purely random. We therefore expect it to fail for large samples.

## The tests

All tests use the existing pairs of the six systems. The test data are always same-day pairs from a year that the model has not seen.

- **Exchange rate.** Train with 25, 50, 100, 200, 400 and 800 pairs, each with a gap of 0, 1, 2 or 3 days. Use 200 random draws per case. Find how many gapped pairs reach the error of 50 and of 200 same-day pairs.
- **Realistic field programme.** Simulate one field visit every 14 days for 1, 2 and 4 years. Compare windows of 0, ±1, ±2 and ±3 days, using the nearest clear image. Here the number of pairs grows by itself, as in real work.
- **Is it only the Random Forest?** Repeat tests 1 and 2 with a simple regression model and with a Random Forest that has larger end nodes. A Random Forest averages only a few samples per node, so it may keep gap errors that another model would remove.
**Second results, descriptive only:** giving gapped pairs a lower weight instead of deleting them; samples before or after the image; unseen stations instead of unseen years.

## Rules for the verdict

| Check | Passes if |
|---|---|
| A. The formula predicts the exchange rate (2 days, 50 samples) | It is within a factor of 1.5 in at least 4 of 6 systems, **and** closer on average than one common value taken from the other systems |
| B. The exchange rate grows with sample size | It is higher at 200 than at 50 samples in at least 4 of 6 systems, with both model types |
| C. The best window becomes narrower with more data | The best window after 4 years is narrower than after 1 year in at least 4 of 6 systems |

A window counts as better only if its median error is at least 3% lower. If gapped pairs never reach the same-day error, we report “not reached”, not a number. For check B this counts as higher only if the largest tested number of pairs already exceeds the rate at 50 samples.

## What each result would mean for the paper

| Result | Message | Strength |
|---|---|---|
| A and C pass | A planning chart: river speed and number of samples give the best window | Strong |
| Only B or C passes | There is a trade-off, but it must be measured for each river | Moderate |
| Same-day wins everywhere | Do not widen the window to gain samples, even with little data | Clear and useful, less new |
| Windows differ by less than 3% | The window matters less than the number of samples and stations | Useful, less new |

## What we have already seen

These results are known, so the plan is not blind:

- the error rise for gaps of 1 to 5 days with all pairs, in all six systems;
- the error with 5 to 100 same-day local pairs;
- the river change and the model error used in the prediction table;
- on the Elbe in Saxony, one check that separated fewer images from larger gaps.
Not yet seen: any model in the six systems that combines a small sample with a time gap. The paper must call this a test planned after the first results, not a pre-registered study.

## Limits

- Six systems are few, so checks A to C give support, not proof.
- The formula uses the model error, so part of the link between accurate models and strict windows is built in.
- The values are daily means. A real grab sample adds its own error.
- The Elbe in Saxony stays a comparison only, to keep paper 1 and paper 2 separate.

## Details fixed before the first model (30 Dec 2026)

- **Images:** those with a daily value on every day from 5 days before to 5 days after, as in the earlier gap tests. Values and errors are in log units.
- **Test 1:** every year is the test year once. The same drawn images are used for all gaps, and small samples are part of the larger ones. The side of the gap (before or after) is random. The error is the root mean square error over all test years, and the median of 200 draws is reported.
- **Exchange rate:** the number of gapped pairs that reaches the same-day error, read from the error curve by straight lines on log scales, divided by the number of same-day pairs. If 800 pairs do not reach it, we write “not reached”.
- **Test 2:** 5 random stations per draw, one common visit day every 14 days, random start, inside the training years. The nearest clear image within the window is used, with a random choice for ties. With fewer than 5 pairs the model is the mean of the samples; a draw without any pair counts as the worst result.
- **Best window:** the narrowest window whose median error is less than 3% above the lowest one.
- **Models:** Random Forest as before (3 variables per split, end nodes of 5), with 200 trees; Random Forest with end nodes of 10% of the sample (at least 5); linear regression on log B4, log B8A and NDTI, with predictions kept inside the range of the training values.
- **Common value in check A:** the geometric mean of the observed rates of the other five systems. A rate that is not reached counts as 16 and as a miss of the factor 1.5.
- **Uncertainty:** 14-day blocks of test images are resampled 1,000 times. The checks use the point values.

## Change log

- **30 Dec 2026, before the full runs of the Random Forest:** in test 2, a year can be a field year only if it has at least 100 images. The Delta has only 59 images in 2026, and a “one-year programme” in that year often had no pair at all. This was seen from the number of empty draws, not from the errors. Before that, only a speed test with 2 draws had been looked at (Upper Colorado and Delta).
- **30 Dec 2026, after the results of tests 1 to 3:** the author chose to add test 4 (visits on overpass days). Its design below was written before any model of test 4.

## Test 4: visits planned on overpass days

The effort is the same in all plans: one visit per station every 14 days, 5 stations, 1, 2 or 4 years, and windows of 0 to ±3 days. Stations, years, start days and test data are the same as in test 2, with 200 draws.

| Plan | Visit day |
|---|---|
| Unplanned | The fixed day of test 2 (results already known) |
| Overpass day | The Sentinel-2 overpass day of the station nearest to the fixed day, known in advance, whatever the weather |
| Overpass day and clear sky | The day with a clear image nearest to the fixed day, inside the same 14-day period; without a clear image, the overpass day. This is a perfect weather forecast, so it is a best case |

The overpass days come from the 5-day cycle of the images at each station. A day of the cycle counts if at least 5% of the station’s clear images fall on it.

**Rules (Random Forest; judged after 1 year and after 4 years separately)**

- **D1. Planning replaces widening** if same-day pairs from overpass days give an error at least 3% lower than unplanned visits with their best window, in at least 4 of 6 systems.
- **D2. Widening still helps after planning** if the best window for overpass days is wider than the same day in at least 4 of 6 systems.
- **D3. With clear-sky visits the same day is enough** if their best window is the same day in at least 4 of 6 systems.
The linear regression is reported beside it. The best window is chosen by the 3% rule used before.

**Correction before the results:** D3 is dropped. A clear-sky visit always has a same-day image, so a wider window cannot add a pair and D3 would pass by design. The clear-sky plan is therefore shown with same-day pairs only, as the best case. This was seen from the number of pairs in a trial run on the Upper Colorado.

## Results of test 4 (30 Dec 2026)

**The right time window is worth about as much as planning the visits on overpass days.** Visits on clear overpass days are better than both.

| Rule (Random Forest) | After 1 year | After 4 years |
|---|---|---|
| D1. Planning replaces widening (needed 4 of 6) | Fails, 0 of 6 | Fails, 0 of 6 |
| D2. Widening still helps after planning (needed 4 of 6) | Passes, 5 of 6 | Fails, 1 of 6 |

Median error after 1 year (Random Forest, log units; lower is better):

| System | Unplanned, same day only | Unplanned, best window | Overpass day, same day only | Overpass day, best window | Clear overpass day |
|---|---|---|---|---|---|
| Tidal Elbe | 0.68 | 0.61 | 0.63 | 0.61 | 0.59 |
| Nakdong | 0.85 | 0.72 | 0.73 | 0.72 | 0.68 |
| California Delta | 0.87 | 0.68 | 0.66 | 0.66 | 0.63 |
| Ohio basin | 0.85 | 0.65 | 0.69 | 0.64 | 0.58 |
| Missouri + Kansas | 0.87 | 0.63 | 0.64 | 0.62 | 0.57 |
| Upper Colorado | 1.20 | 0.92 | 0.92 | 0.89 | 0.81 |

- **Planned against unplanned:** same-day pairs from overpass days were within 3% of unplanned visits with the best window in five systems. In the Ohio basin they were 7% worse.
- **After 4 years,** same-day pairs were enough for planned visits in five of six systems.
- **Clear-sky visits** lowered the error by a further 3 to 12% after 1 year, compared with the best unplanned window. This assumes a perfect weather forecast, so real gains are smaller.
- **Linear regression** agrees that planning does not beat the best window (0 of 6 after 1 year, 1 of 6 after 4 years). With it, widening helped planned visits in only 2 of 6 systems after 1 year.
**Limit:** the field values are daily means. A real sample taken at the hour of the image can fit better than a daily mean, so this test may underrate planned visits, mainly in the tidal Elbe.

