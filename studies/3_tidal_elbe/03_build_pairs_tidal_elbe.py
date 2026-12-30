r"""03_build_pairs_tidal_elbe.py - tidal Elbe study, step 1: pairs tables.

Usage   : python 03_build_pairs_tidal_elbe.py <s2 csv> <folder with field zips> <output folder>
Rules   : plan; same as the Delta script 13_build_pairs_delta.py: one image per station and date,
          9 of 9 clear water, values below 1 set to 1.
Different from 13_build_pairs_delta.py:
          - time zone of the field files is UTC+1, daily means are made in UTC+1
          - daily mean needs 75 % of the expected values; the expected number comes from the usual
            time step of the station in that month (5 to 30 minutes)
          - negative values are removed
          - no provisional flag, no narrow flag (all windows are 70 m or more from land)
No model is run and no change between days is calculated here."""
import sys, zipfile
import numpy as np, pandas as pd
from concurrent.futures import ProcessPoolExecutor
S2, FIELD, OUT = sys.argv[1:4]
PRED = ["B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
        "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red"]
HOURS = [0, 1, 2, 3, 6, 12, 24]

def read(site):
    z = zipfile.ZipFile(f"{FIELD}/{site}.zip"); t, v = [], []
    for l in z.open(z.namelist()[0]):
        if l[:2] != b"20" or l[:4] < b"2016": continue
        p = l.decode("latin1").strip().split("\t")
        if len(p) > 1 and p[1].strip():
            t.append(p[0]); v.append(p[1].replace(",", "."))
    s = pd.Series(pd.to_numeric(pd.Series(v), errors="coerce").values, index=pd.to_datetime(t)).dropna()
    neg = int((s < 0).sum()); s = s[s >= 0]; dup = int(s.index.duplicated().sum()); s = s[~s.index.duplicated()].sort_index()
    low = float((s < 1).mean()); s = s.clip(lower=1)
    step = s.index.to_series().diff().dt.total_seconds().div(60)
    step = step.groupby(s.index.to_period("M")).median()
    d = s.resample("D").agg(["mean", "size"]); d["step"] = step.reindex(d.index.to_period("M")).values
    d["share"] = d["size"] * d.step / 1440
    return site, s, d[d.share >= .75], (neg, dup, round(100*low, 2), sorted(step.round().dropna().unique()))

if __name__ == "__main__":
    s2 = pd.read_csv(S2); assert s2.station.nunique() == 8 and not s2.duplicated(["station", "image_id"]).any()
    s2["q9"] = (s2.n_valid == 9) & (s2.n_clearwater == 9)
    img = (s2.sort_values(["station", "date", "q9", "n_clearwater", "cs_cdf", "image_id"],
                          ascending=[True, True, False, False, False, True], kind="stable").drop_duplicates(["station", "date"]))
    good = img[img.q9].rename(columns={"date": "image_date", "site_no": "site"})
    miss = good[PRED].isna().any(axis=1); print("left out, band missing:", int(miss.sum())); good = good[~miss].copy()
    good["flag_zero_refl"] = (good[PRED[:10]] <= 1e-4).any(axis=1); good["flag_sand_b11"] = good.B11 > .05
    good["t"] = pd.to_datetime(good.image_date + " " + good.time_utc) + pd.Timedelta(hours=1)
    day = pd.to_datetime(good.image_date); good["year"], good["month"] = day.dt.year, day.dt.month
    good["block14"] = (day - pd.Timestamp("2017-01-01")).dt.days // 14
    with ProcessPoolExecutor(4) as e: F = {r[0]: r[1:] for r in e.map(read, good.site.unique())}
    rows, hrs = [], []
    for site, g in good.groupby("site"):
        s, d, q = F[site]; print(site, "negative, duplicate times, % below 1, steps (min):", q, "| days", len(d))
        for k in list(range(-5, 6)) + [-10, -7, 7, 10]:
            z = g.assign(dt=k); z["turbidity"] = d["mean"].reindex(pd.to_datetime(g.image_date) + pd.Timedelta(days=k)).values
            rows.append(z[z.turbidity.notna()])
        g = g.copy()
        for h in HOURS:
            for sg in ([0] if h == 0 else [-1, 1]):
                g["h0" if h == 0 else f"h{'m' if sg < 0 else 'p'}{h}"] = s.reindex(
                    g.t + pd.Timedelta(hours=sg*h), method="nearest", tolerance=pd.Timedelta("15min")).values
        g["daily_mean"] = d["mean"].reindex(pd.to_datetime(g.image_date)).values
        hrs.append(g)
    p = pd.concat(rows); p["log_turbidity"] = np.log(p.turbidity)
    lab = p[p.dt.abs() > 5]; p = p[p.dt.abs() <= 5].copy()
    p["matched"] = p.groupby(["station", "image_date"]).dt.transform("size") == 11
    meta = ["site","station","part","image_date","dt","turbidity","log_turbidity","matched","flag_sand_b11","flag_zero_refl",
            "year","month","block14","image_id","time_utc","spacecraft","baseline","sun_zenith","cs_cdf"]
    p = p[meta + PRED].sort_values(["part", "station", "image_date", "dt"])
    p.to_csv(f"{OUT}/te_pairs_all_dt.csv", index=False); same = p[p.dt == 0]; same.to_csv(f"{OUT}/te_pairs_dt0.csv", index=False)
    lab[["station", "image_date", "dt", "turbidity"]].to_csv(f"{OUT}/te_labels_long.csv", index=False)
    h = pd.concat(hrs); H = [c for c in h.columns if c == "h0" or (c[:2] in ("hm", "hp") and c[2:].isdigit())]; assert len(H) == 13
    h = h[h.h0.notna()].copy(); h["matched"] = h[H].notna().all(axis=1)
    h[[c for c in meta if c not in ("dt", "turbidity", "log_turbidity")] + H + ["daily_mean"] + PRED].to_csv(f"{OUT}/te_pairs_hours.csv", index=False)
    fd = pd.concat([F[s][1].assign(site=s) for s in F]).reset_index(names="date").rename(columns={"mean": "turbidity"})
    fd = fd.merge(good[["site", "station", "part"]].drop_duplicates()); fd = fd[fd.date >= "2017-01-01"]
    fd[["site", "station", "part", "date", "turbidity", "share"]].to_csv(f"{OUT}/te_field_daily.csv", index=False)
    g = same.groupby(["part", "station"])
    T = pd.DataFrame({"clear_dates": good.groupby(["part", "station"]).size(), "same_day_pairs": g.size(), "matched_days": g.matched.sum(),
        "matched_hours": h.groupby(["part", "station"]).matched.sum(), "median": g.turbidity.median(), "p95": g.turbidity.quantile(.95),
        "max": g.turbidity.max(), "n_b11": g.flag_sand_b11.sum(), "n_zero": g.flag_zero_refl.sum(), "years": g.year.nunique()}).round(1)
    T.to_csv(f"{OUT}/te_pairs_summary.csv"); print(T.to_string()); print(T.sum())
