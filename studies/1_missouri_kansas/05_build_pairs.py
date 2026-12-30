"""05_build_pairs.py - Missouri + Kansas study, step S5: pairs table.

Usage   : python 05_build_pairs.py <predictor folder> <USGS daily csv> <output folder>
Inputs  : mk_s2_predictors_missouri.csv, mk_s2_predictors_kansas.csv (03_extract_s2_predictors.js)
          mk_s2_predictors_kansas_new_points.csv (04_extract_s2_new_points.js); it replaces the
          rows of Ogden, Wamego, Topeka and DeSoto
          usgs_daily_turbidity_2017_2026.csv
Outputs : mk_images_dedup.csv    one image per station and date, all overpasses
          mk_pairs_all_dt.csv    9/9 images x field values for dt = -5..+5 days
          mk_pairs_dt0.csv       same-day pairs, one row per station and date
          mk_pairs_summary.csv   counts per station
Rules   : same as the Elbe study (03_build_matchups.R):
          - one image per station and date: 9/9 clear water first, then the tile
            in the UTM zone of the window, more clear water pixels, higher cs_cdf
          - 9 of 9 pixels valid and clear water
          - dt = field date - image date; field value = USGS daily mean
Different from the Elbe study:
          - flags instead of filters for the robustness runs of the protocol:
            provisional value, B11 > 0.05 (possible sand), turbidity > 98 FNU
          - matched = field value present on all days dt = -5..+5 (used for Q1)
          - block14 = 14-day block number shared by all stations (bootstrap)
"""
import sys

import numpy as np
import pandas as pd

PRED_DIR, DAILY, OUT = sys.argv[1:4]
PRED = ["B2", "B3", "B4", "B5", "B6", "B7", "B8", "B8A", "B11", "B12",
        "NDWI", "MNDWI", "NDVI", "NDCI", "NDTI", "Blue_Green", "Green_Red",
        "Red_Green", "RedEdge_Red", "NIR_Red"]
MAX_DT = 5

old = pd.concat([pd.read_csv(f"{PRED_DIR}/mk_s2_predictors_{r}.csv")
                 for r in ("missouri", "kansas")])
new = pd.read_csv(f"{PRED_DIR}/mk_s2_predictors_kansas_new_points.csv")
moved = set(new.station)
assert moved == {"Ogden", "Wamego", "Topeka", "DeSoto"}
s2 = pd.concat([old[~old.station.isin(moved)].assign(point="first"),
                new.assign(point="new")], ignore_index=True)
assert not s2.duplicated(["station", "image_id"]).any()

s2["q9"] = (s2.n_valid == 9) & (s2.n_clearwater == 9)
s2["same_zone"] = s2.tile.astype(str).str[:2] == s2.crs.str[-2:]
images = (s2.sort_values(["station", "date", "q9", "same_zone", "n_clearwater", "cs_cdf", "tile"],
                         ascending=[True, True, False, False, False, False, True], kind="stable")
            .drop_duplicates(["station", "date"]))
images.to_csv(f"{OUT}/mk_images_dedup.csv", index=False)

field = pd.read_csv(DAILY).rename(columns={"turbidity_fnu_daily_mean": "turbidity",
                                           "qualifier": "usgs_qualifier"})
field = field[["site_no", "date", "turbidity", "usgs_qualifier"]]
assert not field.duplicated(["site_no", "date"]).any()

good = images[images.q9].copy()
assert good[PRED].notna().all().all()
day = pd.to_datetime(good.date)
good["year"], good["month"] = day.dt.year, day.dt.month
good["block14"] = (day - pd.Timestamp("2017-01-01")).dt.days // 14
good["flag_sand_b11"] = good.B11 > 0.05

rows = []
for dt in range(-MAX_DT, MAX_DT + 1):
    g = good.rename(columns={"date": "image_date"}).copy()
    g["dt"] = dt
    g["field_date"] = (day + pd.Timedelta(days=dt)).dt.strftime("%Y-%m-%d")
    rows.append(g.merge(field.rename(columns={"date": "field_date"}),
                        on=["site_no", "field_date"], how="inner"))
pairs = pd.concat(rows, ignore_index=True)
pairs["log_turbidity"] = np.log(pairs.turbidity)
pairs["flag_provisional"] = pairs.usgs_qualifier.str.startswith("P")
pairs["flag_above98"] = pairs.turbidity > 98
pairs["matched"] = pairs.groupby(["station", "image_date"]).dt.transform("size") == 2 * MAX_DT + 1

keep = (["site_no", "station", "river", "point", "image_date", "field_date", "dt",
         "turbidity", "log_turbidity", "matched", "flag_provisional", "flag_sand_b11",
         "flag_above98", "year", "month", "block14", "image_id", "tile", "time_utc",
         "spacecraft", "baseline", "sun_zenith", "cs_cdf"] + PRED)
pairs = pairs[keep].sort_values(["river", "station", "image_date", "dt"])
pairs.to_csv(f"{OUT}/mk_pairs_all_dt.csv", index=False)
same = pairs[pairs.dt == 0]
assert not same.duplicated(["station", "image_date"]).any()
same.to_csv(f"{OUT}/mk_pairs_dt0.csv", index=False)

g = same.groupby(["river", "station"])
tab = pd.DataFrame({
    "clear_dates": good.groupby(["river", "station"]).size(),
    "same_day_pairs": g.size(), "matched_pairs": g.matched.sum(),
    "median_fnu": g.turbidity.median(), "p95_fnu": g.turbidity.quantile(.95),
    "max_fnu": g.turbidity.max(), "n_above98": g.flag_above98.sum(),
    "n_sand_b11": g.flag_sand_b11.sum(), "n_provisional": g.flag_provisional.sum(),
    "years": g.year.nunique()})
tab.round(1).to_csv(f"{OUT}/mk_pairs_summary.csv")
print(tab.round(1).to_string())
print("total same-day", len(same), "matched", int(same.matched.sum()),
      "blocks (matched)", same[same.matched].block14.nunique(),
      "above 98", int(same.flag_above98.sum()), "sand flag", int(same.flag_sand_b11.sum()))
print("pairs per dt", pairs.groupby("dt").size().to_dict())
