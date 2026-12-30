r"""03_build_pairs_nakdong.py - Nakdong study, step 1: pairs tables.

Usage   : python 03_build_pairs_nakdong.py <s2 csv> <nk_field_daily.csv> <output folder>
Rules   : plan; same as the tidal Elbe script 03_build_pairs_tidal_elbe.py: one image per station and date,
          9 of 9 clear water, values below 1 set to 1.
Different from 03_build_pairs_tidal_elbe.py:
          - the field value is the daily value published by the agency (Korean time, UTC+9)
          - no pairs in hours (no tide)
          - Gumi stays in the tables with flag_main = False (not in the main analysis)
The overpass is about 02:20 UTC = 11:20 in Korea, so the UTC date and the Korean date are the same.
No model is run and no change between days is calculated here."""
import sys
import numpy as np, pandas as pd
S2, FIELD, OUT = sys.argv[1:4]
PRED = ["B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
        "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red"]
s2 = pd.read_csv(S2)
assert s2.station.nunique() == 14 and not s2.duplicated(["station", "image_id"]).any()
print("rows", len(s2), "| dates", s2.date.min(), s2.date.max(), "| UTC times", s2.time_utc.min(), s2.time_utc.max())
assert s2.time_utc.max() < "15:00"                       # UTC date = Korean date
s2["q9"] = (s2.n_valid == 9) & (s2.n_clearwater == 9)
img = (s2.sort_values(["station", "date", "q9", "n_clearwater", "cs_cdf", "image_id"],
                      ascending=[True, True, False, False, False, True], kind="stable").drop_duplicates(["station", "date"]))
good = img[img.q9].rename(columns={"date": "image_date", "site_no": "site"})
miss = good[PRED].isna().any(axis=1); print("left out, band missing:", int(miss.sum())); good = good[~miss].copy()
good["flag_zero_refl"] = (good[PRED[:10]] <= 1e-4).any(axis=1); good["flag_sand_b11"] = good.B11 > .05
good["flag_main"] = good.station != "Gumi"
day = pd.to_datetime(good.image_date); good["year"], good["month"] = day.dt.year, day.dt.month
good["block14"] = (day - pd.Timestamp("2017-01-01")).dt.days // 14
f = pd.read_csv(FIELD, parse_dates=["date"]); assert not f.duplicated(["site", "date"]).any()
print("field values", len(f), "| zero or negative:", int((f.turbidity <= 0).sum()), "| below 1, %:", round(100*(f.turbidity < 1).mean(), 2))
f = f[f.turbidity >= 0]; f["turbidity"] = f.turbidity.clip(lower=1)
rows = []
for site, g in good.groupby("site"):
    d = f[f.site == site].set_index("date").turbidity
    for k in list(range(-5, 6)) + [-10, -7, 7, 10]:
        z = g.assign(dt=k); z["turbidity"] = d.reindex(pd.to_datetime(g.image_date) + pd.Timedelta(days=k)).values
        rows.append(z[z.turbidity.notna()])
p = pd.concat(rows); p["log_turbidity"] = np.log(p.turbidity)
lab = p[p.dt.abs() > 5]; p = p[p.dt.abs() <= 5].copy()
p["matched"] = p.groupby(["station", "image_date"]).dt.transform("size") == 11
meta = ["site","station","part","image_date","dt","turbidity","log_turbidity","matched","flag_main","flag_sand_b11","flag_zero_refl",
        "year","month","block14","image_id","time_utc","spacecraft","baseline","sun_zenith","cs_cdf"]
p = p[meta + PRED].sort_values(["part", "station", "image_date", "dt"])
p.to_csv(f"{OUT}/nk_pairs_all_dt.csv", index=False); same = p[p.dt == 0]; same.to_csv(f"{OUT}/nk_pairs_dt0.csv", index=False)
lab[["station", "image_date", "dt", "turbidity"]].to_csv(f"{OUT}/nk_labels_long.csv", index=False)
fd = f.drop(columns="station").merge(good[["site", "station", "part"]].drop_duplicates(), on="site")
fd[["site", "station", "part", "date", "turbidity"]].to_csv(f"{OUT}/nk_field_daily.csv", index=False)
g = same.groupby(["part", "station"])
T = pd.DataFrame({"clear_dates": good.groupby(["part", "station"]).size(), "same_day_pairs": g.size(), "matched_days": g.matched.sum(),
    "median": g.turbidity.median(), "p95": g.turbidity.quantile(.95), "max": g.turbidity.max(),
    "n_b11": g.flag_sand_b11.sum(), "n_zero": g.flag_zero_refl.sum(), "years": g.year.nunique()}).round(1)
T.to_csv(f"{OUT}/nk_pairs_summary.csv"); print(T.to_string())
m = same[same.flag_main]; print("main (13 stations): pairs", len(m), "matched", int(m.matched.sum()), "| below 5:", round((m.turbidity < 5).mean(), 2),
      "| above 20:", int((m.turbidity > 20).sum())); print(m.year.value_counts().sort_index().to_dict())
