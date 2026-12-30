# Missouri + Kansas study protocol

First version: Dec 28, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

The study tests whether the 2-day limit from the Elbe also holds at 12 stations on two muddier rivers, and how many local samples repair a model from another river. The questions, tests and limits below are written before any model is run.

## River choice and data

Missouri + Kansas was chosen on 28 December 2026 because it is more similar to the Elbe than the other candidate, the California Delta. It has no tide, and its field values are daily means. The similarity is in flow and data type, not in turbidity: the median is 34 FNU here and 9–14 TE/F on the Elbe.

| Item | Value |
|---|---|
| Stations | 7 on the Missouri, 5 on the Kansas River, all at least 100 m wide |
| Field data | USGS turbidity, parameter 63680 (FNU), daily mean, 2017–2026 |
| Images | Sentinel-2 L2A, 3×3 window in mid-channel, 9 of 9 clear water pixels |
| Same-day pairs | 3,965 (119–643 per station) |
| Pairs above 98 FNU | 719 (18 %); 98 NTU is the highest value in the Vistula training data |

Both candidates passed the go/no-go rule written before the count: at least 8 stations that are about 80 m wide or more and have at least 100 same-day pairs.

## What is new

Transfer to another river is not new. The time gap at many river stations, and the number of local samples that repairs an old model, are the open parts. The novelty is moderate, and this was a targeted search, not a systematic review.

| Study | What it did | What it leaves open |
|---|---|---|
| [Mississippi preprint, 2024](https://www.preprints.org/manuscript/202405.1259/v1) | 12 USGS stations, three of them on the Missouri; same-day pairs; random 80/20 split | Unseen stations, time gap |
| [Cross-river study, 2026](https://www.mdpi.com/2072-4292/18/17/3057) | 43 USGS sites; leave one site out | Time gap, local repair |
| [US-wide sediment, 2026](https://www.mdpi.com/2073-4441/18/20/2601) | 1,170 sites; R² 0.38 at unseen sites | Comparison of time gaps, local repair |
| [US-wide suspended solids, 2026](https://www.mdpi.com/2072-4292/18/23/4203) | 9,475 sites; images within ±1 day; strict spatial tests | Comparison of time gaps, local repair |
| [Middle Mississippi and lower Missouri, 2023](https://ucowr.org/wp-content/uploads/2023/04/177_Martinez-and-Cox.pdf) | Landsat, same-day sediment, Hermann station | Time gap, Sentinel-2 |
| [German lakes, 2024](https://www.ufz.de/export/data/496/292302_remotesensing-16-02798.pdf) | Gaps of 0, 1 and 5 days when checking fixed algorithms | Training a model, rivers |
| [La Paz lagoon, 2026](https://www.sciencedirect.com/science/article/abs/pii/S0272771426005998) | Gaps of 1 to 6 days, one lagoon; best balance at 3 days | Rivers, many stations |
| [Buriganga preprint, 2026](https://research-archive.org/index.php/rars/preprint/view/4253) | Same-date against loose pairing, 8 field values | Size of the gap effect |

Two papers still have to be read in full before any novelty claim is published: [Valencius et al. 2026](https://agupubs.onlinelibrary.wiley.com/doi/10.1029/2025WR041855) and the [lower Kansas River study, 2024](https://journal.hep.com.cn/river/EN/10.1002/rvr2.97). The journal page of the second one mentions a retraction.

## Questions, tests and limits

### Q1. Does the 2-day limit hold at many stations?

The expected answer is yes: a gap of up to 2 days is acceptable and a longer gap is not.

- Train the model with field values taken k days from the image, for k = 0 to 5. The sign of the gap is random, with 10 repeats.
- Always test on same-day values of a year that the model has not seen, as in the Elbe study.
- Use the same images for every k: 3,469 pairs have a field value on all days from −5 to +5 (99–614 per station).
- A gap k passes if the error rises by at most 10 % and the upper 95 % limit stays below 20 %. The limit is the largest k for which this k and all smaller k pass.
- The limit is called general only if it also passes on the Missouri and on the Kansas River separately. Otherwise each river gets its own limit.
Second results, which do not decide: field value only before or only after the image, unseen stations instead of unseen years, high-turbidity days against normal days, and gaps of 7 and 10 days.

### Q2. How many local samples repair an old model?

The expected answer is that the Vistula and Elbe models fail without local data.

- **Unchanged models:** the Vistula model, the Elbe model and a joint model are applied to all pairs. A model is usable if the rank correlation is at least 0.50 and its error is at most 1.2 times the regional error.
- **Regional model:** a new model trained on the other 11 stations. It gives the regional error used as the reference.
- **Repair:** add 5, 10, 20, 50 and 100 local pairs from the target station, drawn 100 times from years that are not used for testing. Compare three ways: a straight-line correction of the old model, the old training data plus the local pairs, and the local pairs alone.
- The answer is the smallest number of local pairs whose median error is at most 1.2 times the regional error.
Results are given for all pairs and for pairs up to 98 FNU, because the old models never saw higher values.

### Q3. More stations or more dates? (second priority)

With the total fixed at 200 pairs, train with 1, 2, 4, 8 and 11 stations and test at a station that was not used. This repeats Appendix B of the thesis on other rivers. It is descriptive and has no pass limit.

## Model and validation rules

- **Model:** random forest, 1000 trees, mtry 3, node size 5, the same 20 predictors as in the thesis and the Elbe study.
- **Target:** the logarithm of turbidity. Values run from 3 to 1,080 FNU, so on the normal scale a few floods would decide every result. The main error is the RMSE on the log scale; RMSE in FNU is always reported beside it.
- **Old models:** the Vistula and Elbe models stay unchanged on the normal scale. Their predictions are compared after taking the logarithm.
- **Headline accuracy:** each pair is predicted by a model that has seen neither its station nor its year. The out-of-bag value is never reported as accuracy.
- **Uncertainty:** 2,000 bootstrap draws of 14-day blocks, with all stations of a block kept together, because one flood reaches several stations. The matched pairs fall in 254 blocks.
- **Better than chance:** the model must beat 499 runs with shuffled turbidity values.
- **Robustness:** repeat Q1 and the headline without each station, without each year, without provisional values, without pairs above 98 FNU, and without Ogden (the narrowest station).

## Differences from Vistula and Elbe

| Item | Vistula thesis | Elbe study | This study | Reason |
|---|---|---|---|---|
| Stations | 16, lab samples | 3, daily means | 12, daily means | Test the Elbe result at more places |
| Target scale | Normal | Normal | Logarithm | Turbidity range is about ten times wider |
| Headline test | Unseen station with 1000 m buffer | Unseen year | Unseen station and unseen year | Enough stations and years for the stricter test |
| Uncertainty | Image blocks | 14-day blocks (final version) | 14-day blocks | Floods reach several stations |
| Values above 100 | Removed | Kept | Kept | High values are normal here |
| Extraction window | Mid-channel | Mid-channel and bank | Mid-channel | The Elbe was well mixed; not a question here |

Because the target scale differs from the Elbe, the Elbe gap test will be repeated once on the log scale. This makes the two limits comparable.

## Already seen before writing

No satellite value was compared with turbidity before this protocol was written. The following was already known: the number of pairs, the turbidity range of each station, and the median change of the daily mean (10 % in one day, 18 % in two days, 34 % in five days).

## Limits of the study

- Daily means are used, not the value at the moment of the image.
- Both rivers are in one region and one of them flows into the other, so 12 stations are not 12 independent rivers.
- Three stations end in 2022 and two start in 2023.
- The sensors may sit near a bank or a bridge, while the image window is in mid-channel.
- FNU, NTU and TE/F are treated as equal when a model moves between rivers.

## Change log

| Date | Change |
|---|---|
| 28 Dec 2026 | First version, approved by the author on 28 Dec 2026 before any model was run. From now on, every change is listed here with its reason. |

**Changes after approval, before any model (28 Dec 2026)**

- **New image points for Ogden, Wamego, Topeka and De Soto.** Satellite pictures showed moving sand bars in the 3×3 window on some dates. Each new point is the place within 800 m that stayed under water on most dates: Ogden 81 to 86 %, Wamego 61 to 94 %, Topeka 52 to 92 %, De Soto 50 to 99 %. The choice used only images, not turbidity.
- **One more robustness run:** repeat Q1 and the headline without pairs whose band B11 reflectance is above 0.05, because sand is bright in this band.
- **Seen during the data check:** the rank correlation between single bands and turbidity at each station. For the red/green ratio it was 0.67–0.91, but only 0.25 at Ogden. Ogden stays in the main analysis, and the planned run without it shows its effect.
- **Counts:** the numbers of pairs above belong to the first points. With the final points there are 4,067 same-day pairs (132–643 per station), 3,559 of them with a field value on all days from −5 to +5 (111–614 per station), and 705 pairs above 98 FNU.
**Details fixed before the first model run (28 Dec 2026)**

- **Q1 needs two estimates to pass:** the mean of the 10 separate error rises (one field programme) and the error of the averaged prediction. This is the final rule of the Elbe study.
- **Each river separately** means: the model is trained on both rivers and the error is counted on one river. Training inside one river is a second result.
- **A high-turbidity day** is above the 90 % value of the station’s own daily means.
- **Smaller forests to save time:** second results and robustness runs use 100 trees and 4 repeats, and the shuffle test uses 10 trees. Each is compared only with a model of the same size. The main tests keep 1000 trees and 10 repeats.
**Results so far (28 Dec 2026)**

- **Headline accuracy:** R² 0.83 (95 % interval 0.80–0.85) and RMSE 0.405 on the log scale; RMSE 37.5 FNU.
- **Q1:** the general limit is 1 day. With 2 days the error rises by 12.1 % (8.0–16.7), above the limit of 10 %. The limits were not changed after the result.
- **Still open in Q1:** the Elbe gap test on the log scale.
**Details fixed before the first Q2 run and the Elbe log-scale run (28 Dec 2026)**

- **Elbe gap test:** the same design as Q1 here (mid-channel pairs with a value on all days from −5 to +5, unseen years, 10 repeats, 1000 trees, 14-day blocks). It is run on the log scale and, beside it, on the normal scale.
- **Regional error:** the model trained on the other 11 stations, as written above. The stricter model without the test year is reported beside it.
- **Repair, one draw:** each station gets one test year, and the local pairs come from its other years. The years take turns, so all of them are used. The error of the 12 stations together is divided by the regional error of the same pairs, and the median of 100 draws must be at most 1.2 for this number of local pairs and all larger ones.
- **Starting model that decides:** the joint model (Vistula + Elbe). Vistula alone and Elbe alone are reported beside it.
- **Straight-line correction** is fitted between the logarithms of prediction and field value. The two retrained versions use the logarithm of turbidity as target and 100 trees.
- **Small stations:** if a station has fewer than 100 pairs outside the test year, all of them are used.
**Results of the Elbe log-scale run and Q2 (28 Dec 2026)**

- **Elbe, log scale:** all gaps up to 5 days pass (5 days: +7.3 %, 2.4–13.8). On the normal scale this design fails at 3 days, and at 1 day by a hair (upper limit 20.05 %).
- **Unchanged models:** none is usable. (Scores of models trained on Vistula data are not shown here, see ../data_sources.md.)
- **Repair:** 50 local pairs alone are enough. The straight line never passes. (Results with Vistula data are not shown.)
- **Control added after the run:** old data on the log scale without any local pair. (Scores not shown, see ../data_sources.md.)
**Details fixed before the first Q3 run (28 Dec 2026)**

- For each target station, 100 draws of 1, 2, 4, 8 or 11 other stations with 200 pairs in total, shared equally. The target station is never used for training.
- With 1 station only the seven stations with at least 200 pairs can be drawn. A second run uses only these seven stations for 1, 2 and 4 stations, so that the choice of stations is the same.
- The measure is the error of the 12 stations together divided by the regional error (forests of 500 trees).
**Result of Q3 (28 Dec 2026)**

- With 200 pairs in total, the error ratio is 1.39 for 1 station, 1.31 for 2, 1.24 for 4, 1.21 for 8 and 1.21 for 11. The run with the seven large stations shows the same trend (1.37, 1.32, 1.26).

## Sources

- Field data: [USGS water services](https://waterservices.usgs.gov/), read 27–28 December 2026
- Images: [Sentinel-2 L2A in Google Earth Engine](https://developers.google.com/earth-engine/datasets/catalog/COPERNICUS_S2_SR_HARMONIZED)
