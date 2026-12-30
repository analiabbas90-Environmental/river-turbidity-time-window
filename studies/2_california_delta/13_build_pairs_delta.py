"""13_build_pairs_delta.py - California Delta study, step S5: pairs tables.

Usage   : python 13_build_pairs_delta.py <predictor folder> <field folder> <output folder>
Inputs  : dl_s2_predictors_north.csv, dl_s2_predictors_south.csv (12_extract_s2_delta.js)
          dl_field_daily.csv, dl_field_15min.csv.gz (11_delta_field_values.py)
Outputs : dl_pairs_dt0.csv      image + daily mean of the same day (S6, Q2, Q3)
          dl_pairs_all_dt.csv   image + daily means of days -5..+5 (Q1a)
          dl_labels_long.csv    daily means of days -10, -7, +7, +10 (Q1a, long gaps)
          dl_pairs_hours.csv    image + single values at -24..+24 hours, wide (Q1b)
          dl_pairs_summary.csv  counts per station
Rules   : same as 05_build_pairs.py (one image per station and date, 9 of 9 clear water).
Different from 05_build_pairs.py:
          - image date = Pacific Standard Time (the overpass is about 11:00 PST,
            so this is the same date as in UTC)
          - single values: nearest value within 15 minutes of the wanted time
          - flags for narrow channels (100 m or less) and for the Delta part
          - flag for images where a band is zero (atmospheric correction took away
            too much light); about 1 in 8 clear images, much more than before
          - one clear image has no value in B6 (SJ_Jersey, 2020-08-07): left out
No model is run and no reflectance is compared with turbidity here.
"""
import sys

import numpy as np
import pandas as pd

PRED_DIR, FIELD, OUT = sys.argv[1:4]
PRED = ["B2", "B3", "B4", "B5", "B6", "B7", "B8", "B8A", "B11", "B12",
        "NDWI", "MNDWI", "NDVI", "NDCI", "NDTI", "Blue_Green", "Green_Red",
        "Red_Green", "RedEdge_Red", "NIR_Red"]
HOURS = [0, 1, 2, 3, 6, 12, 24]

s2 = pd.concat([pd.read_csv(f"{PRED_DIR}/dl_s2_predictors_{r}.csv") for r in ("north", "south")],
               ignore_index=True)
assert s2.station.nunique() == 21
assert not s2.duplicated(["station", "image_id"]).any()
s2["site"] = s2.site_no.str[5:]
s2["q9"] = (s2.n_valid == 9) & (s2.n_clearwater == 9)
s2["same_zone"] = s2.tile.astype(str).str[:2] == s2.crs.str[-2:]
images = (s2.sort_values(["station", "date", "q9", "same_zone", "n_clearwater", "cs_cdf", "tile"],
                         ascending=[True, True, False, False, False, False, True], kind="stable")
            .drop_duplicates(["station", "date"]))
good = images[images.q9].copy().rename(columns={"date": "image_date"})
gap = good[PRED].isna().any(axis=1)
print("clear images left out because one band is missing:", int(gap.sum()))
assert gap.sum() <= 1
good = good[~gap].copy()
good["flag_zero_refl"] = (good[PRED[:10]] <= 0.0001).any(axis=1)
good["t"] = pd.to_datetime(good.image_date + " " + good.time_utc)
assert ((good.t - pd.Timedelta(hours=8)).dt.strftime("%Y-%m-%d") == good.image_date).all()
day = pd.to_datetime(good.image_date)
good["year"], good["month"] = day.dt.year, day.dt.month
good["block14"] = (day - pd.Timestamp("2017-01-01")).dt.days // 14
good["flag_sand_b11"] = good.B11 > 0.05
width = pd.read_csv(f"{FIELD}/tr_station_width.csv")
width["site"] = width.site_no.astype(str).str.replace("USGS_", "", regex=False)
wcol = [c for c in width.columns if "width" in c.lower()][0]
print("width column:", wcol)
good["width_m"] = good.site.map(width.drop_duplicates("site").set_index("site")[wcol])
assert good.width_m.notna().all()
good["flag_narrow"] = good.width_m <= 100

# ---- days -------------------------------------------------------------------------
daily = pd.read_csv(f"{FIELD}/dl_field_daily.csv", dtype={"site": str})
assert not daily.duplicated(["site", "date"]).any()
D = daily.rename(columns={"date": "field_date", "provisional": "flag_provisional"})[
    ["site", "field_date", "turbidity", "flag_provisional"]]
rows = []
for dt in list(range(-5, 6)) + [-10, -7, 7, 10]:
    g = good.assign(dt=dt, field_date=(day + pd.Timedelta(days=dt)).dt.strftime("%Y-%m-%d"))
    rows.append(g.merge(D, on=["site", "field_date"], how="inner"))
pairs = pd.concat(rows, ignore_index=True)
pairs["log_turbidity"] = np.log(pairs.turbidity)
pairs["flag_above98"] = pairs.turbidity > 98
long = pairs[pairs.dt.abs() > 5]
pairs = pairs[pairs.dt.abs() <= 5].copy()
pairs["matched"] = pairs.groupby(["station", "image_date"]).dt.transform("size") == 11
meta = ["site", "station", "part", "image_date", "field_date", "dt", "turbidity", "log_turbidity", "matched",
        "flag_provisional", "flag_sand_b11", "flag_above98", "flag_narrow", "flag_zero_refl", "width_m", "year", "month",
        "block14", "image_id", "tile", "time_utc", "spacecraft", "baseline", "sun_zenith", "cs_cdf"]
pairs = pairs[meta + PRED].sort_values(["part", "station", "image_date", "dt"])
pairs.to_csv(f"{OUT}/dl_pairs_all_dt.csv", index=False)
long[["station", "image_date", "dt", "turbidity"]].to_csv(f"{OUT}/dl_labels_long.csv", index=False)
same = pairs[pairs.dt == 0]
assert not same.duplicated(["station", "image_date"]).any()
same.to_csv(f"{OUT}/dl_pairs_dt0.csv", index=False)

# ---- hours ------------------------------------------------------------------------
x = pd.read_csv(f"{FIELD}/dl_field_15min.csv.gz", dtype={"site": str}, parse_dates=["t"])
out = []
for site, g in good.groupby("site"):
    v = x[x.site == site].set_index("t").sort_index()
    g = g.copy()
    for h in HOURS:
        for sgn in ([0] if h == 0 else [-1, 1]):
            z = v[["v", "prov"]].reindex(g.t + pd.Timedelta(hours=sgn * h), method="nearest",
                                         tolerance=pd.Timedelta("15min"))
            name = "h0" if h == 0 else f"h{'m' if sgn < 0 else 'p'}{h}"
            g[name] = z.v.values
            if h == 0:
                g["flag_provisional"] = z.prov.eq(True).values
    out.append(g)
hours = pd.concat(out)
H = [c for c in hours.columns if c in {"h0"} | {f"h{s}{h}" for s in "mp" for h in HOURS[1:]}]
assert len(H) == 13
hours = hours[hours.h0.notna()].copy()
hours["matched"] = hours[H].notna().all(axis=1)
hours = hours.merge(daily.rename(columns={"date": "image_date", "turbidity": "daily_mean"})[
    ["site", "image_date", "daily_mean"]], on=["site", "image_date"], how="left")
hours["flag_above98"] = hours.h0 > 98
keep = [c for c in meta if c not in ("field_date", "dt", "turbidity", "log_turbidity")]
hours[keep + H + ["daily_mean"] + PRED].sort_values(["part", "station", "image_date"]).to_csv(
    f"{OUT}/dl_pairs_hours.csv", index=False)

g = same.groupby(["part", "station"])
tab = pd.DataFrame({
    "images_all": images.groupby(["part", "station"]).size(),
    "clear_dates": good.groupby(["part", "station"]).size(),
    "same_day_pairs": g.size(), "matched_days": g.matched.sum(),
    "matched_hours": hours.groupby(["part", "station"]).matched.sum(),
    "median_fnu": g.turbidity.median(), "p95_fnu": g.turbidity.quantile(.95), "max_fnu": g.turbidity.max(),
    "n_above98": g.flag_above98.sum(), "n_b11": g.flag_sand_b11.sum(), "n_zero": g.flag_zero_refl.sum(),
    "n_provisional": g.flag_provisional.sum(), "width_m": g.width_m.first(), "years": g.year.nunique()})
tab.round(1).to_csv(f"{OUT}/dl_pairs_summary.csv")
print(tab.round(1).to_string())
print(tab.sum(numeric_only=True).round(0).to_string())
print("dates", s2.date.min(), s2.date.max(), "| 14-day blocks:", same[same.matched].block14.nunique(),
      "| narrow stations:", sorted(same[same.flag_narrow].station.unique()))
