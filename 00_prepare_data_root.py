"""00_prepare_data_root.py
Purpose : make the folder tree that the scripts expect (the "data root", outside this
          repository), copy the data of this repository into it, and build the pairs tables
          of Missouri + Kansas, the California Delta, the Upper Colorado and the Ohio basin.
          The tidal Elbe pairs are copied ready-made (their raw files are about 55 MB).
          The Nakdong field values are not in this repository, see docs/data_sources.md.
Usage   : python 00_prepare_data_root.py "<data root>"                  (inside the repository)
          add --with-results to copy the result tables too, so that the judging scripts can
          run without training the models again
Needs   : Python 3.10 or newer with pandas and numpy. A few minutes, about 200 MB of disk space.
Then    : set the environment variables of Renviron_example.txt."""
import gzip, os, shutil, subprocess, sys
from pathlib import Path

if len(sys.argv) < 2:
    sys.exit(__doc__)
repo = Path(__file__).resolve().parent
root = Path(sys.argv[1]).expanduser().resolve()
if root == repo or repo in root.parents:
    sys.exit("Choose a data root outside the repository, so that large files stay out of git.")
D, S, R = repo / "data", repo / "studies", repo / "results"
third, tidal, nakdong = root / "third_river", root / "fourth_river", root / "nakdong"
fast, ex = root / "fast_rivers", root / "exchange_rate"
raw, pro = third / "data/raw/sentinel2", third / "data/processed"
for p in (raw, pro, third / "outputs/tables", tidal / "data", tidal / "pairs", tidal / "tables", nakdong / "data",
          nakdong / "pairs", nakdong / "tables", fast / "data/raw/sentinel2", fast / "pairs", fast / "tables",
          ex / "data", ex / "tables"):
    p.mkdir(parents=True, exist_ok=True)

def cp(src, dst):
    for f in src:
        shutil.copy(f, dst)

def run(script, *args):
    print("\n>>", script.name, flush=True)
    subprocess.run([sys.executable, str(script), *map(str, args)], check=True)

mk, dl, te = D / "1_missouri_kansas", D / "2_california_delta", D / "3_tidal_elbe"
nk, fr = D / "4_nakdong", D / "5_fast_rivers"
cp([*mk.glob("mk_s2_*.csv"), *dl.glob("dl_s2_*.csv")], raw)
cp([mk / "usgs_daily_turbidity_2017_2026.csv", mk / "tr_station_width.csv", *dl.glob("dl_field_*")], pro)
cp([*te.glob("te_field*.csv"), *te.glob("te_labels*.csv"), *te.glob("te_pairs*.csv")], tidal / "pairs")
with gzip.open(te / "te_pairs_all_dt.csv.gz") as a, open(tidal / "pairs/te_pairs_all_dt.csv", "wb") as b:
    shutil.copyfileobj(a, b)
for p in (tidal, nakdong, fast):
    cp([te / "prediction_line_frozen.csv"], p / "data")
cp([*nk.glob("*.csv")], nakdong / "data")
cp([fr / "fr_field_daily.csv", fr / "fr_image_points.csv"], fast / "data")
cp([*fr.glob("*_s2_predictors.csv")], fast / "data/raw/sentinel2")

p2 = root / "paper2"
for p in ("data", "tables", "figures", "raw_runs"):
    (p2 / p).mkdir(parents=True, exist_ok=True)
cp([*(D / "8_paper_figures").glob("*.geojson"), *(D / "8_paper_figures").glob("*.csv")], p2 / "data")
shutil.copytree(D / "8_paper_figures/img", p2 / "data/img", dirs_exist_ok=True)

run(S / "1_missouri_kansas/05_build_pairs.py", raw, pro / "usgs_daily_turbidity_2017_2026.csv", pro)
run(S / "2_california_delta/13_build_pairs_delta.py", raw, pro, pro)
run(S / "5_fast_rivers/04_build_pairs_fast_rivers.py", fast / "data/raw/sentinel2", fast / "data/fr_field_daily.csv", fast / "pairs")
cp([pro / "mk_pairs_all_dt.csv", pro / "dl_pairs_all_dt.csv", tidal / "pairs/te_pairs_all_dt.csv",
    fast / "pairs/uc_pairs_all_dt.csv", fast / "pairs/oh_pairs_all_dt.csv"], ex / "data")
if "--with-results" in sys.argv:
    for a, b in (("1_missouri_kansas", third / "outputs/tables"), ("2_california_delta", third / "outputs/tables"),
                 ("3_tidal_elbe", tidal / "tables"), ("4_nakdong", nakdong / "tables"),
                 ("5_fast_rivers", fast / "tables"), ("6_window_vs_samples", ex / "tables")):
        cp((R / a).glob("*.*"), b)
    cp([*(R / "8_paper_figures").glob("*.csv"), *(R / "6_window_vs_samples").glob("ex_*.csv")], p2 / "tables")
print("\nReady:", root)
