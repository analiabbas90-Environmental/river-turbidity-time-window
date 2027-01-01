# Files and columns

Prefixes: `mk` Missouri + Kansas, `dl` California Delta, `te` tidal Elbe, `nk` Nakdong,
`uc` Upper Colorado, `oh` Ohio basin, `fr` = `uc` + `oh`, `tr` = study 1 and 2, `sx` Elbe in Saxony.

## Satellite predictors (`*_s2_predictors*.csv`), one row per overpass and station

| Column | Meaning |
|---|---|
| `site_no`, `station`, `river` / `system`, `part` | station |
| `date`, `time_utc`, `image_id`, `tile`, `spacecraft`, `baseline`, `sun_zenith`, `cloud_pct_tile` | image |
| `n_valid`, `n_clear`, `n_water`, `n_clearwater` | pixels of the 3x3 window (0-9) |
| `cs_cdf` | Cloud Score+ value |
| `B2` ... `B12` | surface reflectance (0-1), median of the clear water pixels |
| `NDWI`, `MNDWI`, `NDVI`, `NDCI`, `NDTI` | (B3-B8)/(B3+B8), (B3-B11)/(B3+B11), (B8-B4)/(B8+B4), (B5-B4)/(B5+B4), (B4-B3)/(B4+B3) |
| `Blue_Green`, `Green_Red`, `Red_Green`, `RedEdge_Red`, `NIR_Red` | band ratios |
| `x_utm`, `y_utm`, `crs` | position of the window |

## Field values

| File | Columns |
|---|---|
| `usgs_daily_turbidity_2017_2026.csv` | `site_no`, `station_name`, `date`, `turbidity_fnu_daily_mean`, `qualifier` (A approved, P provisional) |
| `dl_field_15min.csv.gz` | 15-minute values of the Delta: station, time in UTC, turbidity, provisional flag |
| `dl_field_daily.csv` | `n` = values of the day, `turbidity` = daily mean (day in UTC-8) |
| `te_field_daily.csv` | `share` = share of the expected values of the day (day in UTC+1) |
| `fr_field_daily.csv` | `source` of the value, `n_values`, `published_median`, `qualifier` |

## Pairs tables

| Column | Meaning |
|---|---|
| `dt` | field date minus image date, in days |
| `turbidity`, `log_turbidity` | field value and its natural logarithm |
| `matched` | field value on all days -5 to +5 |
| `block14` | number of the 14-day block |
| `year_group` | year; a year with fewer than 50 pairs joins the next one (`uc`, `oh`) |
| `h0`, `hm1`, `hp1` ... | value at the image, 1 hour before, 1 hour after ... (`*_pairs_hours.csv`) |
| `flag_*` | provisional value, B11 above 0.05, turbidity above 98, narrow channel, band equal to zero |

## Result tables

| Name | Content |
|---|---|
| `s6_*`, `*_s2_*` | model without a gap: `tests`, `groups` (stations, classes), `robustness`, `shuffle`, `predictions` |
| `*q1_*main`, `subsets`, `second`, `robustness`, `limits` | gap tests. `k` = gap, `rise` in %, `lo`-`hi` = 95 % interval, `estimate` = `single` (one field programme) or `avg10` (average of 10 models) |
| `*_prediction`, `*_judgement` | prediction written before the gap test, and the three checks |
| `*q2_*` | old models and local pairs. `way` = `line`, `mix`, `local`; `start` = old data; `ratio` = error / regional error. Rows with Vistula data are left out |
| `*q3_*` | stations or dates; `m` = number of stations |
| `*_compare_*` | change of turbidity, model error and rise in three systems |
| `ex_*` | study 6. `n`, `n0` = number of samples, `k` = gap, `w` = window, `T` or `years` = years of sampling, `plan` = unplanned, overpass or clear-sky visits |
| `check_*` | post hoc checks (`05_post_hoc_checks.R`) |
| `review_blocks`, `review_high`, `review_refit*`, `review_plans`, `review_line`, `review_transfer*` | checks after an outside review (`07_review_checks.R`). `lo`-`hi` = 95 % interval; `*_duan` = with the smearing factor; `ratio_no_offset` = transfer after removing the mean offset |
| `review_year_*` | checks of the test year (`08_year_checks.R`). `version` = `main`, `strict`, `buffer`, `past` |
| `review_strict_rates` | samples with a gap per same-day sample (`09_strict_trade_off.R`): `main` run and `strict` run; `Inf` = not reached with 800 samples |
| `stations_60_samples` | separate stations test with 60 samples per station: median of 20 draws, by number of stations `m` |
| `ex_reference_draws_1_25` | random forest, medians of the first 25 of 200 draws; used only by `independent_check.R` |
