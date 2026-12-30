"""11_delta_field_values.py - California Delta study, step S2: field values.

Usage   : python 11_delta_field_values.py <folder with YYYY-MM*.rdb.gz> <data folder>
Inputs  : USGS 15-minute turbidity, parameter 63680 (FNU), one file per month
          tr_clear_images_delta.csv (01_feasibility_width_clear_images.js), only for the counts
Outputs : dl_field_15min.csv.gz   station, UTC time, turbidity, provisional flag
          dl_field_daily.csv      daily means, day = Pacific Standard Time
          dl_counts.csv           pairs per station for the day and hour tests
No satellite reflectance is read here.
Rules (fixed before any model):
  - Surface sensors only. Where a station has an upper and a lower sensor, the
    upper one is used. Marker 5 and Marker 10 have only a sensor 4 ft above the
    bed, so they are left out.
  - Values below 1 FNU are set to 1 FNU, because the logarithm would turn tiny
    sensor differences into very large errors.
  - Daily mean needs at least 72 of the 96 values of the day.
  - Value at the image or h hours from it = nearest value within 15 minutes.
"""
import glob
import gzip
import os
import sys
from multiprocessing import Pool

import numpy as np
import pandas as pd

IV, DATA = sys.argv[1:3]
PART = {  # site: (name, part of the Delta)
    "11455095": ("ShipCh_Freeport", "Ship channel"), "11455136": ("ShipCh_Clarksburg", "Ship channel"),
    "11455142": ("ShipCh_Courtland", "Ship channel"), "11455335": ("ShipCh_RioVista", "Ship channel"),
    "11455338": ("ShipCh_Marker51", "Ship channel"),
    "11447650": ("Sac_Freeport", "Upper Sacramento"), "11447890": ("Sac_AboveDCC", "Upper Sacramento"),
    "11447905": ("Sac_BelowGeorgiana", "Upper Sacramento"), "11336600": ("DeltaCrossCh", "Upper Sacramento"),
    "11455280": ("CacheSl_Hastings", "Cache Slough"), "11455315": ("CacheSl_Liberty", "Cache Slough"),
    "11455385": ("CacheSl_Ryer", "Cache Slough"),
    "11455420": ("Sac_RioVista", "Lower Sacramento"), "11455478": ("Sac_Decker", "Lower Sacramento"),
    "11455485": ("Sac_Toland", "Lower Sacramento"), "11185185": ("Mallard", "Lower Sacramento"),
    "11313460": ("SJ_Prisoners", "Central and south"), "11337190": ("SJ_Jersey", "Central and south"),
    "11336790": ("LittlePotatoSl", "Central and south"), "11313433": ("DutchSlough", "Central and south"),
    "11312676": ("MiddleRiver", "Central and south")}
# time series that are not used: lower sensors, a short project sensor, and the
# second sensor at Courtland (the first one covers the whole period)
SKIP = {"14905", "333637", "288430", "243181", "222830"}
HOURS = [1, 2, 3, 6, 12, 24]


def read_month(path):
    parts, cols, rows = [], None, []

    def close():
        if not (cols and rows and "tz_cd" in cols):
            return
        d = pd.DataFrame(rows, columns=cols)
        use = [c for c in cols if c.endswith("_63680") and c.split("_")[0] not in SKIP]
        for c in use:
            parts.append(pd.DataFrame({
                "site": d.site_no, "ts": c.split("_")[0],
                "t": pd.to_datetime(d.datetime) + pd.to_timedelta(d.tz_cd.map({"PST": 8, "PDT": 7}), unit="h"),
                "v": pd.to_numeric(d[c], errors="coerce"), "prov": d[c + "_cd"].str.startswith("P")}))

    for line in gzip.open(path, "rt"):
        if line[0] == "#":
            continue
        f = line.rstrip("\n").split("\t")
        if f[0] == "agency_cd":
            close()
            cols, rows = f, []
        elif f[0] == "USGS" and f[1] in PART:
            rows.append(f + [""] * (len(cols) - len(f)))
    close()
    return pd.concat(parts) if parts else None


if __name__ == "__main__":
    with Pool(min(4, os.cpu_count())) as p:
        got = p.map(read_month, sorted(glob.glob(f"{IV}/*.rdb.gz")))
    x = pd.concat([g for g in got if g is not None])
    x = x[x.v >= 0].drop_duplicates(["site", "ts", "t"])
    print("times with two sensors left:", int(x.duplicated(["site", "t"]).sum()))
    assert x.t.notna().all()
    x = x.drop_duplicates(["site", "t"]).sort_values(["site", "t"])
    print("values below 1 FNU: %.2f %%" % (100 * (x.v < 1).mean()))
    x["v"] = x.v.clip(lower=1)
    x["station"] = x.site.map(lambda s: PART[s][0])
    x[["site", "station", "t", "v", "prov"]].to_csv(f"{DATA}/dl_field_15min.csv.gz", index=False)

    x["date"] = (x.t - pd.Timedelta(hours=8)).dt.strftime("%Y-%m-%d")
    day = x.groupby(["site", "station", "date"]).agg(n=("v", "size"), turbidity=("v", "mean"),
                                                     provisional=("prov", "max")).reset_index()
    day = day[day.n >= 72]
    day["part"] = day.site.map(lambda s: PART[s][1])
    day.round(3).to_csv(f"{DATA}/dl_field_daily.csv", index=False)

    im = pd.read_csv(f"{DATA}/tr_clear_images_delta.csv")
    im["site"] = im.site_no.str[5:]
    im = im[(im.n_clearwater == 9) & (im.n_valid == 9) & im.site.isin(PART)]
    im = im.drop_duplicates(["site", "date"]).sort_values(["site", "date"])
    im["t"] = pd.to_datetime(im.date + " " + im.time_utc)
    out = []
    for s, g in im.groupby("site"):
        v = x[x.site == s].set_index("t").v
        dm = day[day.site == s].set_index("date").turbidity

        def at(h):
            return v.reindex(g.t + pd.Timedelta(hours=h), method="nearest",
                             tolerance=pd.Timedelta("15min")).notna().values

        def on(k):
            return (pd.to_datetime(g.date) + pd.Timedelta(days=k)).dt.strftime("%Y-%m-%d").isin(dm.index).values
        d0, h0 = on(0), at(0)
        out.append({"part": PART[s][1], "station": PART[s][0], "clear_dates": len(g),
                    "pairs_daily": d0.sum(), "matched_days": np.all([on(k) for k in range(-5, 6)], 0).sum(),
                    "pairs_image": h0.sum(),
                    "matched_hours": np.all([h0] + [at(h) for k in HOURS for h in (k, -k)], 0).sum(),
                    "median_fnu": dm.median(), "p05": dm.quantile(.05), "p95": dm.quantile(.95),
                    "max_day": dm.max(), "days": len(dm), "first": dm.index.min(), "last": dm.index.max()})
    c = pd.DataFrame(out).sort_values(["part", "station"]).round(1)
    c.to_csv(f"{DATA}/dl_counts.csv", index=False)
    print(c.to_string(index=False))
    print(c[["clear_dates", "pairs_daily", "matched_days", "pairs_image", "matched_hours", "days"]].sum())
