"""04_build_pairs_fast_rivers.py

Purpose : pairs tables of the Upper Colorado (uc) and the Ohio basin (oh).
Inputs  : uc_s2_predictors.csv, oh_s2_predictors.csv (02_extract_s2_fast_rivers.js); fr_field_daily.csv (03_field_daily_fast_rivers.py)
Outputs : <prefix>_pairs_all_dt.csv, <prefix>_pairs_dt0.csv, <prefix>_pairs_summary.csv
Same as 05_build_pairs.py (Missouri + Kansas): one image per station and date (9/9 clear water, then the
          tile in the UTM zone of the window, more clear water pixels, higher cs_cdf);
          dt = field date - image date; matched = field value on all days -5..+5; 14-day blocks.
Different: values below 1 are set to 1 (protocol); columns part, year_group (a year with
          < 50 same-day pairs joins the next year), turbidity_median (second run with published
          medians), flags for a zero band and for stations narrow at low water.
Usage   : python 04_build_pairs_fast_rivers.py <predictor folder> <fr_field_daily.csv> <output folder>
"""
import os
import sys

import numpy as np
import pandas as pd

PRED_DIR, DAILY, OUT = sys.argv[1:4]
BANDS = ["B2", "B3", "B4", "B5", "B6", "B7", "B8", "B8A", "B11", "B12"]
PRED = BANDS + ["NDWI", "MNDWI", "NDVI", "NDCI", "NDTI", "Blue_Green", "Green_Red",
                "Red_Green", "RedEdge_Red", "NIR_Red"]
PART = {"Cameo": "Colorado_Gunnison", "StateLine": "Colorado_Gunnison", "Cisco": "Colorado_Gunnison",
        "GunnisonGJ": "Colorado_Gunnison", "Jensen": "Green", "GreenRiverUT": "Green",
        "Ironton": "Ohio_main", "Olmsted": "Ohio_main", "NewHarmony": "Tributaries",
        "Hazleton": "Tributaries", "Lockport": "Tributaries", "Spottsville": "Tributaries"}
NARROW = {"Cameo", "StateLine", "GunnisonGJ", "Lockport"}

field = pd.read_csv(DAILY, dtype={"site_no": str})
field["site_no"] = "USGS_" + field.site_no
field["turbidity_raw"] = field.turbidity
field["turbidity"] = field.turbidity.clip(lower=1)
field["turbidity_median"] = field.published_median.fillna(field.turbidity_raw).clip(lower=1)
field["flag_provisional"] = field.qualifier.astype(str).str.contains("P")
field = field[["site_no", "date", "turbidity", "turbidity_raw", "turbidity_median", "source", "flag_provisional"]]
assert not field.duplicated(["site_no", "date"]).any()

for prefix in ("uc", "oh"):
    path = f"{PRED_DIR}/{prefix}_s2_predictors.csv"
    if not os.path.exists(path):
        print(prefix, "not found, skipped")
        continue
    s2 = pd.read_csv(path)
    assert not s2.duplicated(["station", "image_id"]).any()
    s2["q9"] = (s2.n_valid == 9) & (s2.n_clearwater == 9)
    s2["same_zone"] = s2.tile.astype(str).str[:2] == s2.crs.str[-2:]
    images = (s2.sort_values(["station", "date", "q9", "same_zone", "n_clearwater", "cs_cdf", "tile"],
                             ascending=[True, True, False, False, False, False, True], kind="stable")
                .drop_duplicates(["station", "date"]))
    lost = images.q9 & images[PRED].isna().any(axis=1)     # a band is masked in one image: drop it
    print(prefix, "clear images dropped because a band is masked:", list(images[lost].station + " " + images[lost].date))
    good = images[images.q9 & ~lost].copy()
    assert good[PRED].notna().all().all() and good.station.isin(list(PART)).all()
    day = pd.to_datetime(good.date)
    good["part"] = good.station.map(PART)
    good["year"], good["month"] = day.dt.year, day.dt.month
    good["block14"] = (day - pd.Timestamp("2017-01-01")).dt.days // 14
    good["flag_b11"] = good.B11 > 0.05
    good["flag_zero_band"] = (good[BANDS] <= 0).any(axis=1)
    good["flag_narrow"] = good.station.isin(NARROW)
    rows = []
    for dt in range(-5, 6):
        g = good.rename(columns={"date": "image_date"}).copy()
        g["dt"] = dt
        g["field_date"] = (day + pd.Timedelta(days=dt)).dt.strftime("%Y-%m-%d")
        rows.append(g.merge(field.rename(columns={"date": "field_date"}), on=["site_no", "field_date"], how="inner"))
    p = pd.concat(rows, ignore_index=True)
    p["log_turbidity"] = np.log(p.turbidity)
    p["matched"] = p.groupby(["station", "image_date"]).dt.transform("size") == 11
    n = p[p.dt == 0].groupby("year").size().reindex(range(p.year.min(), p.year.max() + 1), fill_value=0)
    group, wait, total = {}, [], 0
    for y, v in n.items():
        wait.append(y)
        total += v
        if total >= 50:
            group.update({w: y for w in wait})
            wait, total = [], 0
    last = max(group.values())
    group.update({w: last for w in wait})                 # a short last year joins the year before
    p["year_group"] = p.year.map(group)
    keep = (["site_no", "station", "system", "river", "part", "image_date", "field_date", "dt", "turbidity",
             "turbidity_raw", "turbidity_median", "log_turbidity", "source", "matched", "flag_provisional",
             "flag_b11", "flag_zero_band", "flag_narrow", "year", "year_group", "month", "block14", "image_id",
             "tile", "time_utc", "spacecraft", "baseline", "sun_zenith", "cs_cdf"] + PRED)
    p = p[keep].sort_values(["station", "image_date", "dt"])
    p.to_csv(f"{OUT}/{prefix}_pairs_all_dt.csv", index=False)
    same = p[p.dt == 0]
    assert not same.duplicated(["station", "image_date"]).any()
    same.to_csv(f"{OUT}/{prefix}_pairs_dt0.csv", index=False)
    g = same.groupby(["part", "station"])
    tab = pd.DataFrame({"same_day_pairs": g.size(), "matched_pairs": g.matched.sum(), "median_fnu": g.turbidity.median(),
                        "p95_fnu": g.turbidity.quantile(.95), "max_fnu": g.turbidity.max(), "n_b11": g.flag_b11.sum(),
                        "n_zero_band": g.flag_zero_band.sum(), "n_provisional": g.flag_provisional.sum(), "years": g.year.nunique()})
    tab["enough"] = tab.same_day_pairs >= 100
    tab.round(1).to_csv(f"{OUT}/{prefix}_pairs_summary.csv")
    print(prefix, "same-day", len(same), "matched", int(same.matched.sum()), "year groups", same.groupby("year_group").size().to_dict())
    print(tab.round(1).to_string())
