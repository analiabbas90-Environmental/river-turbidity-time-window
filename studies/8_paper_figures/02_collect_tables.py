# =============================================================================
# 02_collect_tables.py
#
# Purpose : collect the finished results of the river studies into a few small tables
#           for the figures of paper 2. Nothing is calculated again, no model is trained.
# Input   : result tables of third_river, fourth_river, nakdong, fast_rivers, patterns
# Output  : tables\*.csv and tables_private\accuracy_pairs_PRIVATE.csv
#           (contains single field values of the Nakdong: do not publish)
# Usage   : python 02_collect_tables.py <project folder> <pattern "in" folder> <output folder>
# =============================================================================
import csv, sys, os, math
ROOT, PIN, OUT = sys.argv[1:4]
rd = lambda p: list(csv.DictReader(open(p, encoding="utf-8-sig")))
def wr(name, rows):
    p = os.path.join(OUT, name); os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", newline="") as f:
        w = csv.DictWriter(f, list(rows[0])); w.writeheader(); w.writerows(rows)
    print(name, len(rows))
T = {"te": "fourth_river/tables/te_", "nk": "nakdong/tables/nk_", "dl": "third_river/outputs/tables/dl_",
     "oh": "fast_rivers/tables/oh_", "mk": "third_river/outputs/tables/", "uc": "fast_rivers/tables/uc_"}
P = {k: os.path.join(ROOT, v) for k, v in T.items()}
NAME = {"Tidal Elbe": "te", "Nakdong": "nk", "Delta": "dl", "Ohio basin": "oh", "Missouri + Kansas": "mk",
        "Upper Colorado": "uc", "Elbe in Saxony": "sx", "Elbe": "sx"}
# 1. observed and predicted, station and year both unseen
S2 = {"te": "te_s2", "nk": "nk_s2", "dl": "dl_s6", "oh": "oh_s2", "mk": "s6", "uc": "uc_s2"}
wr("tables_private/accuracy_pairs_PRIVATE.csv", [dict(system=s, station=r["station"], log_obs=r["log_obs"], log_pred=r["pred_both"])
   for s, f in S2.items() for r in rd(os.path.join(PIN, f + "_predictions.csv"))])
# 2. error rise by gap (days and hours, all, normal and high days)
g = [dict(system=NAME[r["system"]], unit=r["unit"], days=r["days"], k=r["k"], rise=r["rise"], lo=r["lo"], hi=r["hi"])
     for r in rd(os.path.join(PIN, "gap_summary.csv"))]
g += [dict(system="dl", unit="hours", days=r["run"], k=r["k"], rise=r["rise"], lo=r["lo"], hi=r["hi"])
      for r in rd(P["dl"] + "q1_hours_subsets.csv") if r["estimate"] == "single" and r["run"] in ("high days", "normal days")]
wr("tables/gap_cost.csv", g)
# 3. ratio of change to model error, whole systems at 2 days
ratio = [dict(system=NAME[r["system"]], ratio=r["rms_to_error"]) for r in rd(P["dl"] + "compare_systems.csv") if r["station"] == "ALL" and r["k"] == "2"]
tests = []
for s, whole in (("te", "whole tidal Elbe"), ("nk", "whole Nakdong"), ("uc", "whole Upper Colorado"), ("oh", "whole Ohio basin")):
    p = rd(P[s] + "prediction.csv"); q = {}
    for f in ("q1_days_main.csv", "q1_days_subsets.csv"):
        for r in rd(P[s] + f):
            if r["estimate"] == "single":
                n = "ALL" if r["run"] == whole else r["run"][8:] if r["run"].startswith("station ") else None
                if n: q[n, r["k"]] = r
    ratio += [dict(system=s, ratio=r["ratio"]) for r in p if r["station"] == "ALL" and r["k"] == "2"]
    tests += [dict(system=s, station=r["station"], k=r["k"], ratio=r["ratio"], predicted=r["predicted_rise"], observed=q[r["station"], r["k"]]["rise"],
                   lo=q[r["station"], r["k"]]["lo"], hi=q[r["station"], r["k"]]["hi"]) for r in p if r["station"] != "Gumi"]
wr("tables/ratio_2days.csv", ratio); wr("tables/four_tests.csv", tests)
# 4. number of local pairs and number of stations
wr("tables/local_pairs.csv", [dict(system=s, n=r["n"], ratio=r["median_ratio"], q05=r["q05"], q95=r["q95"], passes=r["pass"])
   for s in P for r in rd(P[s] + "q2_repair.csv") if r["pairs"] == "all" and r["way"] == "local"])
wr("tables/number_of_stations.csv", [dict(system=s, m=r["m"], ratio=r["median_ratio"], q05=r["q05"], q95=r["q95"])
   for s in P for r in rd(P[s] + "q3_stations.csv") if r["pool"] == "all"])
# 5. positions of the stations (mid-channel image points)
W = {r["station"]: r for r in rd(os.path.join(PIN, "tr_station_width.csv"))}; xy = []
for s, f in (("mk", "mk_pairs_dt0.csv"), ("dl", "dl_pairs_dt0.csv")):
    for st in sorted({r["station"] for r in rd(os.path.join(PIN, f))}): xy.append(dict(system=s, station=st, lon=W[st]["mid_lon"], lat=W[st]["mid_lat"]))
xy += [dict(system="te", station=r["station"], lon=r["lon"], lat=r["lat"]) for r in rd(os.path.join(PIN, "te_image_points.csv"))]
xy += [dict(system="nk", station=r["station"], lon=r["lon"], lat=r["lat"]) for r in rd(os.path.join(PIN, "nk_image_points.csv")) if r["station"] != "Gumi"]
xy += [dict(system=NAME[r["system"]], station=r["station"], lon=r["lon"], lat=r["lat"]) for r in rd(os.path.join(PIN, "fr_image_points.csv"))]
xy += [dict(system="sx", station=r["station"], lon=r["mid_lon"], lat=r["mid_lat"]) for r in rd(os.path.join(PIN, "elbe_points_auto.csv"))]
wr("tables/stations_xy.csv", xy)
