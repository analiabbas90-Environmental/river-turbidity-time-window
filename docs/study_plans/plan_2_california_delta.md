# California Delta study protocol

First version: Dec 28, 2026. Dated working document, not a public pre-registration. Every later change is in the change log.

The Missouri + Kansas study is repeated at 21 stations in a tidal delta, and one new test measures the time gap in hours. All questions, tests and limits below are written before any model is run on Delta data. Results are reported even if they disagree with the Elbe or with Missouri + Kansas.

## Why the Delta

In the same test on the log scale, the gap limit was 5 days or more on the Elbe and 1 day on Missouri + Kansas. The Delta adds a third, very different system: the tide moves the water back and forth, the water is clearer, and the field values come every 15 minutes. The Delta is a contrast to the other rivers, not a similar river.

## Data

| Item | Value |
|---|---|
| Stations | 21, all about 80 m wide or more, in five parts: ship channel (5), upper Sacramento (4), Cache Slough (3), lower Sacramento (4), central and south (5) |
| Field data | USGS turbidity, parameter 63680 (FNU), every 15 minutes, 2017–2026; most stations end on 30 September 2025 |
| Images | Sentinel-2 L2A, 3×3 window in mid-channel, 9 of 9 clear water pixels |
| Same-day pairs (daily mean) | 6,344 (105–473 per station) |
| Pairs for the day test | 5,888 with a daily mean on all days from −5 to +5 |
| Pairs for the hour test | 5,952 with a value at the image and 1, 2, 3, 6, 12 and 24 hours before and after it |

- **Two stations are left out.** Marker 5 and Marker 10 passed the earlier count, but their only sensor is 4 ft above the river bed. A satellite sees the surface.
- **Upper sensor only** at Mallard Island and Toland, which have two sensors.
- **Daily mean** = at least 72 of the 96 values of a day in Pacific Standard Time.
- **Value at the image** = nearest value within 15 minutes of the overpass.
- **Values below 1 FNU are set to 1 FNU** (1.1 % of the values), because the logarithm would turn tiny sensor differences into very large errors.
- **Image points:** satellite pictures show all 21 points in the right channel. At least 98 % of the clear images show only water in the window, so no point has to move.

## Questions, tests and limits

### Q1a. How many days of gap are acceptable?

The expected answer is a short limit, 1 day or less, because the tide mixes different waters.

- The design is the same as for Missouri + Kansas: daily means, training values k days from the image (k = 0 to 5, random side, 10 repeats), and testing on same-day values of an unseen year.
- A gap passes if the error rises by at most 10 % and the upper 95 % limit stays below 20 %. Both estimates must pass: one field programme and the average of 10. The limit is the largest k for which this k and all smaller k pass.
- The limit is called general for the Delta only if it also passes in each of the five parts. Otherwise the parts are reported one by one.

### Q1b. How many hours of gap are acceptable? (new)

The expected answer is that the error already rises within one tide, and that 6 hours cost more than 24 hours.

- The model is trained with single values taken 0, 1, 2, 3, 6, 12 or 24 hours from the image, with a random side and 10 repeats.
- The test always uses the value at the image, in an unseen year. The pass rule is the same as in Q1a.
- The limit is the largest gap for which this gap and all smaller gaps pass. The full curve is always shown, because the tide can make it go up and down.
- Second result: does the value at the image or the daily mean give the better model?

### Q2. Do the old models work, and how many local samples repair them?

The expected answer is that no old model works unchanged.

- **Unchanged models:** Vistula, Elbe, and both together, as before. New here: the Missouri + Kansas model, and all earlier rivers together. A model is usable if the rank correlation is at least 0.50 and its error is at most 1.2 times the regional error (a model from the other 20 stations).
- **Repair:** 5, 10, 20, 50 and 100 local pairs, 100 draws, three ways (straight line, old data plus local pairs, local pairs alone). The answer is the smallest number whose median error is at most 1.2 times the regional error.
- Vistula + Elbe together decides, as in the Missouri + Kansas study. The other starting models are second results.

### Q3. More stations or more dates?

With 200 pairs in total, the model is trained with 1, 2, 4, 8, 11 or 20 stations and tested at a station that was not used. This is descriptive and has no pass limit.

### Comparison of the three systems

For every station of the Elbe, Missouri + Kansas and the Delta, the error rise at a 2-day gap is compared with how much the turbidity changes in 2 days (rank correlation). This is exploratory. It may explain why the limit differs between rivers.

## Model and validation rules

- **Model:** random forest, 1000 trees, mtry 3, node size 5, the same 20 predictors. Target: the logarithm of turbidity. RMSE in FNU is always reported beside it.
- **Headline accuracy:** station and year both unseen, with daily means. The out-of-bag value is never reported as accuracy.
- **Stricter check (new):** the whole part of the Delta and the year unseen, because some stations are only 2 km apart.
- **When a gap result counts:** if the model without a gap has R² below 0.30, the gap test is called “not informative”. A weak model hides the cost of a gap, so a pass would mean nothing.
- **Uncertainty:** 2,000 bootstrap draws of 14-day blocks, all stations of a block together.
- **Better than chance:** 499 runs with shuffled turbidity.
- **Second results of Q1:** before or after the image, unseen stations, high-turbidity days (above the 90 % value of the station) against normal days.
- **Robustness:** without each station, each year, provisional values, values above 98 FNU, possible glint or haze (B11 above 0.05), and without the narrow channels (100 m or less).
- **Smaller forests** (100 trees, 4 repeats; shuffle test 10 trees) for second results and robustness, always compared with a model of the same size.

## Differences from the earlier studies

| Item | Vistula thesis | Elbe | Missouri + Kansas | Delta | Reason |
|---|---|---|---|---|---|
| Stations | 16 | 3 | 12 | 21 | More places |
| Field value | Lab sample | Daily mean | Daily mean | Daily mean and value at the image | Single 15-minute values are used here |
| Water | River | River | Two rivers | Tidal channels | Contrast |
| Time gap | Up to 5 days used | 0–5 days | 0–5 days | 0–5 days and 1–24 hours | Tide works in hours |
| Low values | No change | No change | No change | Set to at least 1 FNU | Very clear water |
| Sensor depth | Not relevant | Not checked | Not checked | Near-bed sensors left out | Tidal water can be layered |
| Old models tested | – | Vistula | Vistula, Elbe | Vistula, Elbe, Missouri + Kansas | One more river is available |

## Already known before writing

No satellite value was compared with turbidity in the Delta. These field facts were already seen:

- the number of pairs and the turbidity range of each station (all days: median 7 FNU, 95 % below 44 FNU)
- the median change of the daily mean: 8 % in 1 day, 13 % in 2 days, 22 % in 5 days
- the median change of single values from 11:00 local standard time: 9 % in 1 hour, 14 % in 2 hours, 18 % in 3 hours, 22 % in 6 hours, 19 % in 12 hours, 15 % in 24 hours

## Earlier work in the Delta

- [Lee et al. 2021](https://escholarship.org/content/qt4hz1q8jm/qt4hz1q8jm.pdf?v=lg) compared Sentinel-2 turbidity with 22 stations (965 pairs, values within ±1 hour, R² 0.63–0.75). They used a fixed formula and did not compare time gaps.
- [USGS maps 2019–2021](https://catalog.data.gov/dataset/high-resolution-satellite-remote-sensing-based-maps-of-dissolved-organic-matter-and-turbid) used machine learning with the same type of stations. Maps of the Delta are therefore not new.
- [Tagus estuary, 2025](https://plymsea.ac.uk/id/eprint/10466/1/2025_Sent_et.al.What%20time%20is%20the%20tide.pdf) argues that the tidal phase should guide the choice of pairs. It did not train models with different gaps.
- [Mersey estuary, 2025](https://www.mdpi.com/2072-4292/17/21/3617) tested windows of 0 to 3 days with a small data set (7 stations, 57 samples).
This was a targeted search, not a systematic review.

## Limits of the study

- Clear water gives a weak satellite signal, so the model may be weaker than on the Missouri.
- The 21 stations lie in one connected delta and are not 21 independent rivers.
- Tide and time of day are linked: Sentinel-2 always passes at about 11:00 local standard time.
- Water plants and a visible bottom can disturb the signal in shallow, clear channels.
- FNU, NTU and TE/F are treated as equal when a model moves between rivers.

## Change log

| Date | Change |
|---|---|
| 28 Dec 2026 | First version, written before any Delta model. Approved by the author on 29 December 2026, before any model was run. Added on 29 December, also before any model: (1) one clear image has no value in one band and is left out, so the counts are 6,343, 5,887 and 5,951; (2) about 12 % of the pairs have a band value of zero, because the atmospheric correction took away too much light, so one more robustness run leaves these pairs out; (3) for each part of the Delta the model is trained on all parts and the error is counted in one part, and the R² rule of 0.30 is also used for each part; (4) in Q2 the Missouri + Kansas model and the model of all earlier rivers keep the logarithm as target, as they were made, while Vistula, Elbe and both together stay on the normal scale. Added after the results: in the comparison of the three systems the planned measure (median change) did not explain the error rise, so a second measure was tried (root mean square change divided by the model error). It is exploratory. |

## Sources

- Field data: [USGS water services](https://waterservices.usgs.gov/), read 28 December 2026
- Images: [Sentinel-2 L2A in Google Earth Engine](https://developers.google.com/earth-engine/datasets/catalog/COPERNICUS_S2_SR_HARMONIZED)
- Same design: [Missouri + Kansas study protocol](plan_1_missouri_kansas.md)
