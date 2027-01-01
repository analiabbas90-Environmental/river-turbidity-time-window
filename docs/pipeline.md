# Pipeline: every step

`<root>` is the data root made by `00_prepare_data_root.py`. Arguments of the Python scripts are in
their headers. GEE = Google Earth Engine Code Editor (paste the script, press Run, start the
exports in the Tasks tab, download the CSV files from Google Drive).

**Private** marks steps that need data that are not in this repository (see `data_sources.md`).

## 0. Working folders

| Step | Script | Does |
|---|---|---|
| 0 | `00_prepare_data_root.py <root>` | makes the folders, copies `data/`, builds the pairs of four systems. With `--with-results` it also copies the result tables |

## 1. Missouri + Kansas — `studies/1_missouri_kansas/`, working folder `<root>/third_river`

| Step | Script | Input | Output |
|---|---|---|---|
| 1 | `01_feasibility_width_clear_images.js` (GEE) | station list in the script | `tr_station_width.csv`, `tr_clear_images_*.csv` |
| 2 | `02_same_day_pairs.py` | step 1, USGS values | `tr_same_day_pairs.csv`, `tr_station_decision.csv` (go/no-go rule) |
| 3 | `03_extract_s2_predictors.js` (GEE) | mid-channel points | `mk_s2_predictors_missouri.csv`, `..._kansas.csv` |
| 4 | `04_extract_s2_new_points.js` (GEE) | four moved points | `mk_s2_predictors_kansas_new_points.csv` |
| 5 | `05_build_pairs.py` | steps 3-4, USGS daily means | `mk_pairs_all_dt.csv`, `mk_pairs_dt0.csv` |
| 6 | `06_local_model.R` | `mk_pairs_dt0.csv` | `s6_*.csv` (accuracy, shuffle test, robustness) |
| 7 | `07_q1_time_gap.R` | `mk_pairs_all_dt.csv` | `q1_*.csv` (gap test) |
| 8 | `08_elbe_gap_log_scale.R` **private** | Elbe (Saxony) pairs | `q1_elbe_scales.csv` |
| 9 | `09_q2_transfer_repair.R` **private** | Vistula and Elbe pairs | `q2_*.csv` |
| 10 | `10_q3_stations_or_dates.R` | `mk_pairs_dt0.csv`, `s6_predictions.csv` | `q3_*.csv` |

## 2. California Delta — `studies/2_california_delta/`, same working folder

Starts from steps 1-2 of study 1.

| Step | Script | Input | Output |
|---|---|---|---|
| 11 | `11_delta_field_values.py` | USGS 15-minute files, one per month (`YYYY-MM*.rdb.gz`) | `dl_field_15min.csv.gz`, `dl_field_daily.csv` (both in `data/`) |
| 12 | `12_extract_s2_delta.js` (GEE) | 21 points | `dl_s2_predictors_north.csv`, `..._south.csv` |
| 13 | `13_build_pairs_delta.py` | steps 11-12 | `dl_pairs_all_dt.csv`, `dl_pairs_dt0.csv`, `dl_pairs_hours.csv`, `dl_labels_long.csv` |
| 14 | `14_delta_local_model.R` | `dl_pairs_dt0.csv` | `dl_s6_*.csv` |
| 15 | `15_delta_q1_days_hours.R` | step 13 | `dl_q1_days_*.csv`, `dl_q1_hours_*.csv` |
| 16 | `16_delta_q2_transfer_repair.R` **private** | older pairs | `dl_q2_*.csv` |
| 17 | `17_delta_q3_stations_or_dates.R` | step 13-14 | `dl_q3_*.csv` |
| 18 | `18_compare_three_systems.R` **private** | gap tests of three systems | `dl_compare_*.csv` (ratio against rise at 36 stations) |

The requests of step 11 were: `https://waterservices.usgs.gov/nwis/iv/?format=rdb&sites=<sites>&parameterCd=63680&startDT=<date>&endDT=<date>`.
Requests that include the March clock-change day returned error 503 and had to be split.

## 3. Tidal Elbe — `studies/3_tidal_elbe/`, working folder `<root>/fourth_river`

| Step | Script | Input | Output |
|---|---|---|---|
| 0a | `scl.py <year>` | Sentinel-2 scene class on AWS | `scl_2019.csv`, `scl_2022.csv`, `scl_2024.csv` |
| 0b | `calibrate_prediction.py` | `dl_compare_stations.csv` (step 18) | `prediction_line_frozen.csv` |
| 1 | `01_image_points.py` | step 0a | `te_image_points.csv` |
| 2 | `02_extract_s2_tidal_elbe.js` (GEE) | points | `te_s2_predictors.csv` |
| 3 | `03_build_pairs_tidal_elbe.py` | step 2, station zip files of kuestendaten.de | `te_pairs_*.csv`, `te_field_daily.csv`, `te_labels_long.csv` (ready-made in `data/`) |
| 4 | `04_local_model_tidal_elbe.R` | `te_pairs_dt0.csv` | `te_s2_*.csv` |
| 5 | `05_predict_before_gap_tests.R` | pairs, frozen line | `te_prediction.csv`, **written before step 6** |
| 6 | `06_gap_tests_tidal_elbe.R` | pairs | `te_q1_days_*.csv`, `te_q1_hours_*.csv` |
| 7 | `07_transfer_repair_tidal_elbe.R` **private** | older pairs | `te_q2_*.csv` |
| 8 | `08_stations_or_dates_tidal_elbe.R` | pairs | `te_q3_*.csv` |
| 9 | `09_judge_prediction.R` | steps 5-6 | `te_judgement.csv` |
| 10-11 | `10_explore_ratio_hours.py`, `11_label_type_and_bunthaus.R` | pairs in hours | exploratory: `te_explore_ratio_hours.csv`, `te_weakness.csv` |
| 12-14 | `12_extra_tests_data.py`, `13_extra_tests_rf.R`, `14_extra_tests_judge.py` | raw station files, water levels at Grauerort | exploratory: `te_extra_*.csv` |

## 4. Nakdong — `studies/4_nakdong/`, working folder `<root>/nakdong`

All steps from 3 on need the field values of the agency (see `data_sources.md`).

| Step | Script | Output |
|---|---|---|
| 1 | `01_image_points_nakdong.py` | `nk_image_points.csv` |
| 2 | `02_extract_s2_nakdong.js` (GEE) | `nk_s2_predictors.csv` |
| 3 | `03_build_pairs_nakdong.py` | `nk_pairs_*.csv` |
| 4 | `04_local_model_nakdong.R` | `nk_s2_*.csv` |
| 5 | `05_predict_before_gap_tests_nakdong.R` | `nk_prediction.csv`, **written before step 6** |
| 6 | `06_gap_tests_nakdong.R` | `nk_q1_days_*.csv` |
| 7 | `07_judge_prediction_nakdong.R` | `nk_judgement.csv` |
| 8 | `08_transfer_repair_nakdong.R` **private** | `nk_q2_*.csv` |
| 9 | `09_stations_or_dates_nakdong.R` | `nk_q3_*.csv` |

## 5. Upper Colorado (`uc`) and Ohio basin (`oh`) — `studies/5_fast_rivers/`, working folder `<root>/fast_rivers`

| Step | Script | Output |
|---|---|---|
| 0 | `freq.py`, `s2.py`, `cand.txt` | water frequency around each station (helpers of step 1). `freq.py` also needs `exp.csv`, a USGS site file |
| 1 | `01_image_points_fast_rivers.py` | `fr_image_points.csv` |
| 2 | `02_extract_s2_fast_rivers.js` (GEE) | `uc_s2_predictors.csv`, `oh_s2_predictors.csv` |
| 3 | `03_field_daily_fast_rivers.py` | `fr_field_daily.csv` (downloads from USGS) |
| 4 | `04_build_pairs_fast_rivers.py` | `uc_pairs_*.csv`, `oh_pairs_*.csv` |
| 5 | `05_local_model_fast_rivers.R uc`, then `oh` | `*_s2_*.csv` |
| 6 | `06_predict_before_gap_tests_fast_rivers.R uc`, `oh` | `*_prediction.csv`, **written before step 7** |
| 7 | `07_gap_tests_fast_rivers.R uc`, `oh` | `*_q1_days_*.csv` |
| 8 | `08_judge_prediction_fast_rivers.R` | `*_judgement.csv`, `fr_stations_12.csv` |
| 9 | `09_transfer_repair_fast_rivers.R uc`, `oh` **private** | `*_q2_*.csv` (more than one hour per system on 4 cores) |
| 10 | `10_stations_or_dates_fast_rivers.R uc`, `oh` | `*_q3_*.csv` |

## 6. Window against number of samples — `studies/6_window_vs_samples/`, working folder `<root>/exchange_rate`

Input: the `*_pairs_all_dt.csv` files of the six systems in one folder (`EX_DATA`). For the Nakdong
copy your own `nk_pairs_all_dt.csv` there. The judging scripts 02 and 05 expect all six systems.

| Step | Script | Does | Output |
|---|---|---|---|
| 1 | `01_exchange_rate_tests.R <system> <model> <first> <last>` | tests 1 and 2; systems `te nk dl oh uc mk`, models `rf rfbig lm`, draws 1-200 in parts of 25 (about 3 hours on 4 cores for all) | `<system>_<model>_<first>.rds` |
| 2 | `02_judge_exchange_rate.R` | rates, best windows, checks A, B, C | `ex_curves.csv`, `ex_rates.csv`, `ex_windows.csv`, `ex_best.csv`, `ex_checks.txt` |
| 3 | `03_second_results.R <system> 1 60` | weights, side, unseen stations | `<system>_second.rds` |
| 4 | `04_overpass_visits.R <system> <model> <first> <last>` | test 4, visits on overpass days (about 45 minutes) | `*_t4.rds` |
| 5 | `05_judge_overpass.R` | rules D1, D2 | `ex_overpass*.csv`, `ex_overpass_checks.txt` |

Parts of the draws can run side by side. Every part is saved, so a stopped run can go on.

## 7. Pattern study over eight systems — `studies/7_pattern_study/` **private**

Exploratory. `01_pattern_tables.R` makes the numbers, `02_pattern_figures.R` the 16 figures. Both
include the Vistula and the Elbe in Saxony, so only the code is here. The file
`results/7_gap_summary.csv` (rise by gap for seven systems, rounded from the `q1` tables; Vistula not
included) is an input of the paper figures.

## 8. Paper figures and checks — `studies/8_paper_figures/`, working folder `<root>/paper2`

| Step | Script | Does |
|---|---|---|
| 2 | `02_collect_tables.py` **private in part** | collects small tables from the studies. Its output is in `results/8_paper_figures/`; the file with single field values (for Fig. S1) is not |
| 3 | `03_paper_figures.R` | Figures 1-7 and S1-S5. `Rscript 03_paper_figures.R 1 4` draws only Figures 1 and 4. Fig. S1 (number 11) needs the file that is not public |
| 4 | `04_raw_unit_runs.R` | runs in turbidity units, draws 1-40 (about 45 minutes on 4 cores) |
| 5 | `05_post_hoc_checks.R` | `check_*.csv` |
| 6 | `06_map_images.py` | relief and Sentinel-2 pictures of Figures 1 and 2 (already in `data/8_paper_figures/img/`) |
| 7 | `07_review_checks.R` **private in part** | `review_*.csv`, checks after an outside review. The inputs named in its header are outputs of the earlier studies; the parts with the Nakdong need the agency's field values, `transfer` needs `transfer.csv` of study 7 |
| 8 | `08_year_checks.R` | `review_year_*.csv`, checks of the test year. `gap`, `plans` and `trade` run for one system, `report` collects them for all six (so it needs the Nakdong) |
| 9 | `09_strict_trade_off.R` | `review_strict_rates.csv`, the trade-off test without training values from the test year. Run per system in parts of 25 draws, then `report` (needs all six systems and the main runs of study 6) |
| - | `make_pdf.py` | review PDF of figures and captions (font path of Linux) |

Drawn figures with captions are in [`figures/`](../figures/README.md). The journal files (vector PDF) are
not stored here.

## 9. Independent check

`independent_check.R` in the main folder runs steps of studies 3, 5 and 6 in an empty folder and compares
the numbers with `results/`. Guide: [`independent_check.md`](independent_check.md).
