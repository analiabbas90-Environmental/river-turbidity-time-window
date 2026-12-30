"""03_field_daily_fast_rivers.py

Purpose : daily turbidity (USGS code 63680, FNU) of the 12 stations, 2017-2026.
Method  : published daily mean (statistic 00003) where it exists. Cameo, State Line and
          the Gunnison publish only a daily median, Spottsville publishes no daily value:
          for these four, mean of the 15-minute values of the local day if at least 48 of
          96 values are present. Several sensors at one station: median of the sensors.
          Requests with the March clock-change day fail at USGS (error 503), so that one
          day per year is left out for these four stations.
Output  : fr_field_daily.csv  site_no, date, turbidity, source, n_values, published_median, qualifier
Usage   : python 03_field_daily_fast_rivers.py <output folder>
"""
import datetime as D
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import pandas as pd

OUT = sys.argv[1]
MEAN = ["09180500", "09261000", "09315000", "03216070", "03612600", "03378500", "03374100", "03290500"]
IV = ["09095500", "09163500", "09152500", "03321500"]
API = "https://waterservices.usgs.gov/nwis"
END = "2026-12-29"


def get(url):
    for i in range(5):
        try:
            return urllib.request.urlopen(url, timeout=120).read().decode()
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return ""
            err = e
        except Exception as e:
            err = e
        time.sleep(3 + 3 * i)
    print("FAILED", url, err)
    return ""


def table(text):
    rows = [r.split("\t") for r in text.splitlines() if r and r[0] != "#"]
    if len(rows) < 3:
        return None
    n = len(rows[0])
    return pd.DataFrame([(r + [""] * n)[:n] for r in rows[2:]], columns=rows[0])


def daily(site, stat):
    d = table(get(f"{API}/dv/?format=rdb&sites={site}&parameterCd=63680&statCd={stat}&startDT=2017-01-01&endDT={END}"))
    if d is None:
        return None
    v = [c for c in d if c.endswith(f"_63680_{stat}")]
    q = [c + "_cd" for c in v]
    x = d[v].apply(pd.to_numeric, errors="coerce")
    out = pd.DataFrame({"date": d.datetime, "x": x.median(axis=1),
                        "qualifier": d[q].apply(lambda r: "".join(sorted({t[:1] for t in r if t})), axis=1)})
    return out.dropna(subset=["x"])


def chunks():
    for y in range(2017, 2027):
        mar1 = D.date(y, 3, 1)
        change = mar1 + D.timedelta((6 - mar1.weekday()) % 7 + 7)      # second Sunday in March
        one = D.timedelta(1)
        yield D.date(y, 1, 1), change - one
        yield change + one, D.date(y, 6, 30)
        yield D.date(y, 7, 1), D.date(y, 9, 30)
        yield D.date(y, 10, 1), D.date(y, 12, 31)


def iv(job):
    site, (a, b) = job
    d = table(get(f"{API}/iv/?format=rdb&sites={site}&parameterCd=63680&startDT={a}&endDT={b}"))
    if d is None:
        return None
    v = [c for c in d if c.endswith("_63680")]
    x = d[v].apply(pd.to_numeric, errors="coerce")
    x = x.where(x >= 0).median(axis=1)
    q = d[[c + "_cd" for c in v]].apply(lambda r: "".join(sorted({t[:1] for t in r if t})), axis=1)
    return pd.DataFrame({"site_no": site, "date": d.datetime.str[:10], "t": d.datetime, "x": x, "q": q}).dropna(subset=["x"])


parts = []
for s in MEAN:
    d = daily(s, "00003").rename(columns={"x": "turbidity"})
    parts.append(d.assign(site_no=s, source="published mean"))
with ThreadPoolExecutor(6) as ex:
    raw = pd.concat([r for r in ex.map(iv, [(s, c) for s in IV for c in chunks()]) if r is not None])
raw = raw.drop_duplicates(["site_no", "t"])
g = raw.groupby(["site_no", "date"])
m = pd.DataFrame({"turbidity": g.x.mean(), "n_values": g.x.size(), "qualifier": g.q.agg(lambda t: "".join(sorted(set("".join(t)))))}).reset_index()
step = raw.groupby("site_no").t.apply(lambda t: pd.to_datetime(t).diff().dt.total_seconds().div(60).mode()[0])
print("usual minutes between values:", step.to_dict())
parts.append(m[m.n_values >= 48].assign(source="mean of 15-minute values"))
f = pd.concat(parts, ignore_index=True)
med = pd.concat([d.assign(site_no=s) for s in IV if (d := daily(s, "00008")) is not None])
f = f.merge(med.rename(columns={"x": "published_median"})[["site_no", "date", "published_median"]], how="left", on=["site_no", "date"])
f = f[["site_no", "date", "turbidity", "source", "n_values", "published_median", "qualifier"]].sort_values(["site_no", "date"])
assert not f.duplicated(["site_no", "date"]).any()
f.to_csv(f"{OUT}/fr_field_daily.csv", index=False)
z = f.groupby("site_no").agg(days=("date", "size"), first=("date", "min"), last=("date", "max"), median=("turbidity", "median"),
                             max=("turbidity", "max"), below1=("turbidity", lambda v: (v < 1).sum()),
                             provisional=("qualifier", lambda q: q.str.contains("P").mean()))
print(z.round(2).to_string())
k = f[f.published_median.notna()]
print("median of mean / published median:", (k.turbidity / k.published_median).groupby(k.site_no).describe(percentiles=[.05, .5, .95]).round(2).to_string())
