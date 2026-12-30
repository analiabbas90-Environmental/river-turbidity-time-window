# Methods

The same design is used in all systems. The full rules, with the date they were written, are in
[`study_plans/`](study_plans/).

## From image to pair

1. **Image point.** One fixed point per station in mid-channel. The search distance differs
   between the systems; see the first script and the plan of each study.
2. **Window.** 3x3 pixels of 10 m. For each band the median of the clear water pixels.
3. **Clear water.** Cloud Score+ `cs_cdf` at least 0.60; SCL not 0, 1, 3, 8, 9, 10 or 11; water by
   SCL class 6 or a spectral rule. A pair needs **9 of 9** clear water pixels.
4. **One image per station and day.** 9/9 windows first, then the tile in the UTM zone of the
   station, more clear water pixels, higher `cs_cdf`.
5. **Predictors (20).** Bands B2, B3, B4, B5, B6, B7, B8, B8A, B11, B12; indices NDWI, MNDWI, NDVI,
   NDCI, NDTI; ratios Blue/Green, Green/Red, Red/Green, RedEdge/Red, NIR/Red.
6. **Target.** Natural logarithm of turbidity. Values below 1 are set to 1 (not for Missouri + Kansas).
7. **Pairs.** `dt` = field date minus image date, -5 to +5 days. `matched` = a field value exists on
   all 11 days, so every gap is tested on the same images.

## Model and accuracy

- Random forest (`ranger`): 1000 trees, `mtry` 3, node size 5, seed 42. Smaller forests for second
  results are named in the plans and script headers.
- **Headline accuracy: station and year both unseen.** Also station only, year only, and a whole part
  of the system unseen. The out-of-bag value is never reported as accuracy.
- Uncertainty: 2,000 bootstrap draws of 14-day blocks, all stations of a block together.
- Shuffle test: 499 runs with shuffled turbidity.

## Tests

| Test | Design | Rule |
|---|---|---|
| **Gap in days** (studies 1-5) | Training values are taken 0-5 days from the image, on a random side, 10 repeats. The test always uses the same-day value of an unseen year | A gap passes if the error rises by at most 10 % and the upper 95 % limit is below 20 %. The limit is the largest gap for which this gap and all smaller ones pass. It is general only if all parts of the system pass |
| **Gap in hours** (Delta, tidal Elbe) | Same, with 0, 1, 2, 3, 6, 12 and 24 hours | Same |
| **Prediction before the result** (studies 3-5) | Ratio = root mean square log change in k days / model error without a gap. Predicted rise = a + b x ratio, with numbers fitted on 36 earlier stations and then frozen (`prediction_line_frozen.csv`) | Three checks at 2 days: A order of the stations, B level of the system within 5 points, C better than one constant. 3 passes = supported, 2 = mixed, 0-1 = not supported |
| **Local pairs** (second result) | 5, 10, 20, 50, 100 local pairs, alone or added to old data, 100 draws (fewer for the large old data sets, see column `draws`) | Median error at most 1.2 x the error of a regional model from the other stations |
| **Stations or dates** (second result) | 200 pairs in total, from 1 to 20 other stations, tested at an unseen station | descriptive |
| **Exchange rate** (study 6, test 1) | Models from 25-800 pairs with a gap of 0-3 days, 200 draws. How many gapped pairs give the error of one same-day pair? | Predicted before the test: 1 + ratio². Check A: within a factor of 1.5 in at least 4 of 6 systems |
| **Field plan** (study 6, test 2) | One visit every 14 days at 5 stations for 1, 2 or 4 years; window 0, 1, 2 or 3 days | Best window = the smallest window within 3 % of the lowest error |
| **Overpass visits** (study 6, test 4) | Same effort, with visits on overpass days, or on clear overpass days | Rules D1, D2 in plan 6 |

Study 6 uses the random forest, a forest with larger end nodes, and a linear regression.

## Checks planned after the results were known (post hoc)

`studies/8_paper_figures/04_raw_unit_runs.R` and `05_post_hoc_checks.R`: the main results in raw
turbidity units, the prediction rule without the shared model error, and the number of independent
field samples.

## Software

Studies 1-5 were run with R and `ranger`; study 6 with R 4.3.3 and `ranger` 0.16.0. With these two
versions the prediction tables of the tidal Elbe were reproduced exactly from this repository on
30 December 2026. Other versions can give small differences.
