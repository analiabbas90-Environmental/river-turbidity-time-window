"""Third river study, step S2: same-day pairs per station and the go/no-go rule.

Inputs : tr_station_width.csv, tr_clear_images_*.csv (Earth Engine, 01_feasibility_width_clear_images.js);
         USGS daily means (Missouri + Kansas); USGS 15-min files (Delta).
Outputs: tr_same_day_pairs.csv (one row per pair), tr_station_decision.csv
Rule   : usable = width >= 80 m and >= 100 same-day pairs with 9/9 clear water
         pixels; a river needs at least 8 usable stations.
Usage  : python 02_same_day_pairs.py <data folder> <daily csv> <folder with monthly YYYY-MM.rdb.gz>
"""
import glob
import gzip
import os
import sys

import numpy as np
import pandas as pd

DATA, DAILY, IV = sys.argv[1:4]


def read_month(path):
    """One monthly USGS file (several stations): UTC time, site, turbidity."""
    parts, cols, rows = [], None, []

    def close():
        if cols and rows and "tz_cd" in cols:
            d = pd.DataFrame(rows, columns=cols)
            v = d[[c for c in cols if c.endswith("_63680")]]
            v = v.apply(pd.to_numeric, errors="coerce").median(axis=1)
            shift = pd.to_timedelta(d.tz_cd.map({"PST": 8, "PDT": 7}), unit="h")
            parts.append(pd.DataFrame({"site": d.site_no, "v": v,
                                       "t": pd.to_datetime(d.datetime) + shift}))

    for line in gzip.open(path, "rt"):
        if line[0] == "#":
            continue
        f = line.rstrip("\n").split("\t")
        if f[0] == "agency_cd":
            close()
            cols, rows = f, []
        elif f[0] == "USGS":
            rows.append(f + [""] * (len(cols) - len(f)))
    close()
    return pd.concat(parts) if parts else None


months = [read_month(f) for f in sorted(glob.glob(f"{IV}/*.rdb.gz"))]
iv = pd.concat([m for m in months if m is not None])
iv = iv[iv.v >= 0].drop_duplicates(["site", "t"]).sort_values("t")   # drop gaps and negative values
IV_BY_SITE = {k: g.set_index("t").v for k, g in iv.groupby("site")}


def read_iv(site):
    return IV_BY_SITE.get(site, pd.Series(dtype=float, index=pd.DatetimeIndex([])))


width = pd.read_csv(f"{DATA}/tr_station_width.csv")
images = pd.concat([pd.read_csv(f"{DATA}/tr_clear_images_{x}.csv")
                    for x in ("delta", "missouri_kansas")])
clean = images[images.n_clearwater == 9].drop_duplicates(["site_no", "date"]).copy()
clean["t"] = pd.to_datetime(clean.date + " " + clean.time_utc)

daily = pd.read_csv(DAILY)
big = clean[clean.river != "Delta"].merge(
    daily.rename(columns={"turbidity_fnu_daily_mean": "daily_mean"})
         [["site_no", "date", "daily_mean"]], on=["site_no", "date"])
out = [big]
for site, g in clean[clean.river == "Delta"].groupby("site_no"):
    s = read_iv(site[5:])
    if s.empty:
        continue
    g = g.copy()
    near = s.reindex(g.t, method="nearest", tolerance=pd.Timedelta("15min"))
    g["at_image"] = near.values
    local = s.copy()
    local.index = (s.index - pd.Timedelta(hours=8)).strftime("%Y-%m-%d")
    dm = local.groupby(level=0).agg(["mean", "size"])
    dm = dm[dm["size"] >= 48]["mean"]                  # at least half a day
    g["daily_mean"] = g.date.map(dm).values
    out.append(g[g.at_image.notna() | g.daily_mean.notna()])
pairs = pd.concat(out)
if "at_image" not in pairs:
    pairs["at_image"] = np.nan
pairs["turbidity"] = pairs.at_image.where(pairs.river == "Delta", pairs.daily_mean)
pairs = pairs[pairs.turbidity.notna()]
pairs[["site_no", "station", "river", "date", "time_utc", "tile", "image_id",
       "turbidity", "at_image", "daily_mean"]].to_csv(f"{DATA}/tr_same_day_pairs.csv", index=False)

g = pairs.groupby("site_no").turbidity
tab = width[["site_no", "station", "river", "width_approx_m"]].set_index("site_no")
tab["clean_dates"] = clean.groupby("site_no").size()
tab["pairs"] = g.size()
tab["median_fnu"], tab["p95_fnu"], tab["max_fnu"] = g.median(), g.quantile(.95), g.max()
tab["pairs"] = tab.pairs.fillna(0).astype(int)
tab["usable"] = (tab.width_approx_m >= 79.9) & (tab.pairs >= 100)
tab.round(1).to_csv(f"{DATA}/tr_station_decision.csv")
print(tab.round(1).to_string())
print(tab.assign(system=np.where(tab.river == "Delta", "Delta", "Missouri+Kansas"))
         .groupby("system").agg(stations=("usable", "size"), usable=("usable", "sum")))
