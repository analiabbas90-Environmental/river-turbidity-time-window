r"""14_extra_tests_judge.py - EXPLORATORY: XGBoost, simple model and judgement of the three extra tests.

Usage   : python 14_extra_tests_judge.py <data root>     (after 12_extra_tests_data.py and 13_extra_tests_rf.R)
Output  : fourth_river/tables/te_extra_scores.csv (accuracy), te_extra_judgement.csv (RMSE change, 95 % interval)
Rules   : plan, written before this run. No tuning."""
import sys
import numpy as np, pandas as pd, xgboost as xgb
T = sys.argv[1] + "/fourth_river/"
PRED = ["B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI","Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red"]
L = ["image", "hour", "daily"]
def folds(d, test):
    for k in d.groupby(["station", "year"] if test == "both" else ["year"]).indices.values():
        i = k[0]; tr = (d.year != d.year[i]) & ((test == "year") | (d.station != d.station[i])); yield np.flatnonzero(tr), k
def boost(d, y, test):
    X = d[PRED].values; p = np.full(len(d), np.nan)
    for tr, te in folds(d, test):
        p[te] = xgb.XGBRegressor(n_estimators=500, max_depth=4, learning_rate=.05, subsample=.8, colsample_bytree=.8, random_state=42, tree_method="hist", n_jobs=4).fit(X[tr], y[tr]).predict(X[te])
    return p
def simple(d, y, test):
    X = np.column_stack([np.ones(len(d))] + [np.log(d[b].clip(lower=1e-4)) for b in ("B4", "B5", "B8A")]); p = np.full(len(d), np.nan)
    for tr, te in folds(d, test): p[te] = X[te] @ np.linalg.lstsq(X[tr], y[tr], rcond=None)[0]
    return p
def score(p, o): return dict(R2=1 - ((p-o)**2).sum() / ((o-o.mean())**2).sum(), RMSE_log=np.sqrt(((p-o)**2).mean()), rho=pd.Series(p).corr(pd.Series(o), method="spearman") if False else pd.Series(p).rank().corr(pd.Series(o).rank()), bias=(p-o).mean())
def weights(b):
    r = np.random.default_rng(42); c, u = pd.factorize(b); n = len(u); return np.stack([np.bincount(r.integers(n, size=n), minlength=n)[c] for _ in range(2000)]).astype(float)
def change(p, q, o, W, oq=None):
    a, b = (p-o)**2, (q-(o if oq is None else oq))**2; f = 100*(np.sqrt(a.sum()/b.sum())-1); z = 100*(np.sqrt((W@a)/(W@b))-1); return f, *np.quantile(z, [.025, .975])
S, J = [], []
for sysn, f in (("tidal Elbe", "tidal"), ("Delta", "delta")):
    r = pd.read_csv(f"{T}tables/te_extra_rf_{f}.csv"); d = pd.read_csv(f"{T}pairs/{'te' if f == 'tidal' else 'dl'}_extra.csv"); assert (d.image_date == r.image_date).all() and (d.station == r.station).all()
    W = weights(r.block14); y = {l: r["y_"+l].values for l in L}
    for t in ("both", "year"):
        for a in L:
            for o in L: S.append(dict(system=sysn, test="1 field value", unseen=t, version="rf, trained on "+a, tested_on=o, n=len(r), **score(r[f"rf_{a}_{t}"].values, y[o])))
        for a in ("image", "hour"):
            for o in L: J.append((sysn, "1 field value", t, f"{a} against daily", o, *change(r[f"rf_{a}_{t}"].values, r[f"rf_daily_{t}"].values, y[o], W)))
        J.append((sysn, "1 field value", t, "hour against image", "image", *change(r[f"rf_hour_{t}"].values, r[f"rf_image_{t}"].values, y["image"], W)))
        if f == "delta": continue
        for l in L:
            for name, p in (("xgboost", boost(d, y[l], t)), ("simple", simple(d, y[l], t)), ("rftide", r[f"rftide_{l}_{t}"].values)):
                k = "3 tide" if name == "rftide" else "2 algorithm"; S.append(dict(system=sysn, test=k, unseen=t, version=name+", trained on "+l, tested_on=l, n=len(r), **score(p, y[l])))
                J.append((sysn, k, t, f"{name} against rf, {l}", l, *change(p, r[f"rf_{l}_{t}"].values, y[l], W)))
S = pd.DataFrame(S); J = pd.DataFrame(J, columns=["system", "test", "unseen", "comparison", "tested_on", "RMSE_change_pct", "lo", "hi"])
S.to_csv(T + "tables/te_extra_scores.csv", index=False); J.to_csv(T + "tables/te_extra_judgement.csv", index=False)
pd.set_option("display.width", 200); print(S.round(3).to_string(index=False)); print(J.round(1).to_string(index=False))
