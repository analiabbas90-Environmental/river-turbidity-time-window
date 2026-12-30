"""10_explore_ratio_hours.py - EXPLORATORY, chosen after the results.
Question: does the ratio (rms change / model error without a gap) also go with the error rise for
gaps in hours? Tidal Elbe (8 stations) and Delta (21 stations).
Usage   : python 10_explore_ratio_hours.py <data root>
Output  : tables/te_explore_ratio_hours.csv"""
import sys
import numpy as np, pandas as pd
B = sys.argv[1]
SRC = {"Tidal Elbe": (B + "/fourth_river/pairs/te_pairs_hours.csv", B + "/fourth_river/tables/te_q1_hours_"),
       "Delta": (B + "/third_river/data/processed/dl_pairs_hours.csv", B + "/third_river/outputs/tables/dl_q1_hours_")}
sp = lambda a, b: a.rank().corr(b.rank())
out = []
for name, (pairs, t) in SRC.items():
    d = pd.read_csv(pairs); d = d[d.matched.astype(str).str.upper() == "TRUE"]
    q = pd.concat([pd.read_csv(t + "main.csv"), pd.read_csv(t + "subsets.csv")]); q = q[q.estimate == "single"]
    for st, g in [("ALL", d)] + list(d.groupby("station")):
        run = q[q.run.str.startswith("whole")] if st == "ALL" else q[q.run == "station " + st]
        for k in (1, 2, 3, 6, 12, 24):
            r = run[run.k == k].iloc[0]
            c = np.concatenate([np.log(g[f"h{s}{k}"].clip(lower=1) / g.h0.clip(lower=1)) for s in "mp"])
            rms = np.sqrt(np.mean(c ** 2)); out.append([name, st, k, len(g), r.R2_0, rms, r.RMSE0, rms / r.RMSE0, r.rise])
o = pd.DataFrame(out, columns=["system", "station", "k", "n", "R2_no_gap", "rms", "RMSE0", "ratio", "rise"])
o.to_csv(B + "/fourth_river/tables/te_explore_ratio_hours.csv", index=False)
print(o[o.station == "ALL"].round(2).to_string(index=False))
s = o[o.station != "ALL"]
for name in SRC:
    for k in (1, 2, 3, 6, 12, 24): z = s[(s.system == name) & (s.k == k)]; print(name, k, "h, rank correlation", round(sp(z.ratio, z.rise), 2), "n", len(z))
    z = s[s.system == name]; print(name, "all gaps", round(sp(z.ratio, z.rise), 2), len(z))
z = s[s.k == 3]; print("both, 3 h", round(sp(z.ratio, z.rise), 2)); print("both, all", round(sp(s.ratio, s.rise), 2))
print(s[(s.system == "Tidal Elbe") & (s.k == 3)].round(2).to_string(index=False))
