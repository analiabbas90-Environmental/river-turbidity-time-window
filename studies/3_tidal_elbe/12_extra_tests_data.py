r"""12_extra_tests_data.py - EXPLORATORY: data for the three extra tests (plan).

Usage   : python 12_extra_tests_data.py <data root>
Makes   : fourth_river/pairs/te_extra.csv and dl_extra.csv
          = pairs with three field values: at the image (h0), mean of +-1 hour (h1m), daily mean
          te_extra.csv also has the tide inputs (predicted from the Grauerort gauge)
Rules   : +-1 hour mean needs a value on both sides and 75 % of the usual number of values."""
import sys, zipfile, re
import numpy as np, pandas as pd
from concurrent.futures import ThreadPoolExecutor
B = sys.argv[1]; F = B + "/fourth_river/"; H = pd.Timedelta(hours=1)
def field(site):
    z = zipfile.ZipFile(f"{F}data/field_raw/{site}.zip"); t, v = [], []; km = np.nan
    for l in z.open(z.namelist()[0]):
        if l.startswith(b"Stromkilometer"):
            m = re.search(rb"(\d{3}[,.]?\d*)", l); km = float(m[1].replace(b",", b".")) if m else np.nan
        if l[:2] != b"20" or l[:4] < b"2016": continue
        p = l.decode("latin1").strip().split("\t")
        if len(p) > 1 and p[1].strip(): t.append(p[0]); v.append(p[1].replace(",", "."))
    s = pd.Series(pd.to_numeric(pd.Series(v), errors="coerce").values, index=pd.to_datetime(t)).dropna(); s = s[s >= 0]
    return km, s[~s.index.duplicated()].sort_index().clip(lower=1)
def hour_mean(s, t):
    step = s.index.to_series().diff().dt.total_seconds().div(60); mon = step.groupby(s.index.to_period("M")).median()
    i, x = s.index.values, s.values; out = []
    for q in t:
        a, m, b = np.searchsorted(i, [np.datetime64(q - H), np.datetime64(q), np.datetime64(q + H + pd.Timedelta(seconds=1))])
        need = .75 * 120 / mon.get(q.to_period("M"), 15); out.append(x[a:b].mean() if m > a and b > m and b - a >= need else np.nan)
    return out
# ---- tide: harmonic model of the Grauerort gauge (UTC+1) ------------------------------
SP = [28.9841042, 30, 28.4397295, 30.0821373, 13.9430356, 15.0410686, 14.9589314, 13.3986609, 57.9682084, 58.9841042, 57.4238337,
      86.9523127, 87.9682084, 86.4079380, 28.5125831, 27.9682084, 27.8953548, 29.5284789, 29.9589333, 59.0662415, 31.0158958, .0410686]
T0 = pd.Timestamp("2017-01-01")
def X(t):
    h = ((t - T0) / H).values.astype(float)[:, None] * np.deg2rad(SP); return np.hstack([np.ones((len(h), 1)), np.cos(h), np.sin(h)])
def gauge():
    z = zipfile.ZipFile(F + "data/level_raw/grauerort_Wasserstand.zip"); t, v = [], []
    for l in z.open(z.namelist()[0]):
        if l[:2] == b"20" and l[:4] >= b"2012" and l[14:16] in (b"00", b"20", b"40"):
            p = l.decode("latin1").split("\t"); t.append(p[0]); v.append(p[1])
    s = pd.Series(pd.to_numeric(pd.Series(v), errors="coerce").values, index=pd.to_datetime(t)).dropna(); return s[(s > 50) & (s < 1100) & (s != 999)]
def high(b, a, e):
    t = pd.date_range(a, e, freq="6min"); y = X(t) @ b; k = np.where((y[1:-1] > y[:-2]) & (y[1:-1] >= y[2:]))[0] + 1
    keep = [k[0]]
    for j in k[1:]:                                       # one high water per tide (at least 9 hours apart)
        if j - keep[-1] < 90: keep[-1] = j if y[j] > y[keep[-1]] else keep[-1]
        else: keep.append(j)
    return t, y, np.array(keep)
def observed(name):
    z = zipfile.ZipFile(f"{F}data/level_raw/{name}_Tidehochwasser.zip"); t = [l[:19].decode() for l in z.open(z.namelist()[0]) if l[:2] == b"20" and l[:4] >= b"2015"]
    return pd.DatetimeIndex(pd.to_datetime(t)).sort_values()
def near(a, b): i = np.clip(np.searchsorted(b, a), 1, len(b) - 1); d = np.stack([(a - b[i - 1]) / H, (a - b[i]) / H]); return d[np.abs(d).argmin(0), np.arange(len(a))]
if __name__ == "__main__":
    g = gauge(); fit = lambda s: np.linalg.lstsq(X(s.index), s.values, rcond=None)[0]
    b = fit(g[g.index < "2020"]); t, y, k = high(b, "2020-01-01", "2021-10-31"); o = observed("grauerort"); o1 = o[(o >= "2020-01-02") & (o < "2021-10-30")]
    e = near(o1.values, t[k].values); print("check, high water 2020-21 observed minus predicted (min): median", round(np.median(e)*60, 1), "| 90 % of errors below", round(np.quantile(np.abs(e), .9)*60, 1))
    kr = observed("krautsand"); d = near(o.values, kr.values); d = d[np.abs(d) < 2]; print("Krautsand to Grauerort, travel time (min):", round(np.median(d)*60, 1))
    s2 = pd.read_csv(F + "pairs/te_pairs_hours.csv"); sites = s2.drop_duplicates("station")[["station", "site"]].values
    with ThreadPoolExecutor(4) as ex: R = dict(zip(sites[:, 0], ex.map(field, sites[:, 1])))
    b = fit(g); t, y, k = high(b, "2016-12-20", "2026-01-10"); hw = t[k]; low = np.array([y[i:j].min() for i, j in zip(k[:-1], k[1:])]); rng = (y[k[:-1]] + y[k[1:]]) / 2 - low
    print("mean time between high waters (h):", round(np.diff(hw.values).mean() / np.timedelta64(1, "h"), 3), "| predicted range (cm), 5-95 %:", np.quantile(rng, [.05, .95]).round())
    print("river km:", {a: r[0] for a, r in R.items()}); out = []
    SPEED = (671.8 - 660.6) / np.median(d) if len(sys.argv) < 3 else float(sys.argv[2])
    for st, q in s2.groupby("station"):
        km, s = R[st]; q = q.copy(); q["t"] = pd.to_datetime(q.image_date + " " + q.time_utc) + H
        q["h1m"] = hour_mean(s, q.t); lag = pd.Timedelta(hours=(660.6 - km) / SPEED)      # upstream = smaller km = later
        u = pd.DatetimeIndex(q.t - lag); i = np.searchsorted(hw.values, u.values, side="right") - 1; ph = (u - hw[i]) / (hw[i + 1] - hw[i]) * 2 * np.pi
        q["tide_sin"], q["tide_cos"], q["tide_level"], q["tide_range"], q["tide_hour"] = np.sin(ph), np.cos(ph), X(u) @ b, rng[i], ph / 2 / np.pi * 12.42; q["lag_h"] = lag / H; out.append(q)
    e = pd.concat(out); e = e[e.h0.notna() & e.h1m.notna() & e.daily_mean.notna()]; e.drop(columns="t").to_csv(F + "pairs/te_extra.csv", index=False)
    print("tidal Elbe pairs:", len(e)); print(e.groupby("station").agg(n=("h0", "size"), lag_h=("lag_h", "first")).round(2).to_string())
    a = pd.read_csv(B + "/third_river/data/processed/dl_field_15min.csv.gz", dtype={"site": str}, parse_dates=["t"]); a["v"] = a.v.clip(lower=1)
    p = pd.read_csv(B + "/third_river/data/processed/dl_pairs_hours.csv", dtype={"site": str}); p["t"] = pd.to_datetime(p.image_date + " " + p.time_utc); out = []
    for st, q in p.groupby("site"):
        s = a[a.site == st].drop_duplicates("t").set_index("t").v.sort_index(); q = q.copy(); q["h1m"] = hour_mean(s, q.t)
        z = s.reindex(q.t, method="nearest", tolerance=pd.Timedelta("15min")).values; assert np.nanmax(np.abs(np.log(z) - np.log(q.h0.clip(lower=1)))) < .7; out.append(q)
    p = pd.concat(out); p = p[p.h0.notna() & p.h1m.notna() & p.daily_mean.notna()]; p.drop(columns="t").to_csv(F + "pairs/dl_extra.csv", index=False); print("Delta pairs:", len(p))
