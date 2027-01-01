# More samples or closer samples? Designing field sampling strategies for satellite-based river turbidity monitoring

[![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.25873524-blue)](https://doi.org/10.5281/zenodo.25873524)

**Authors:** Abbas Anali (University of Milan), Fahimeh Rajabpour (Politecnico di Torino),
Behnam Ghassaban Khorasgani (University of Milan)

Code, open data and result tables for a study on how to plan field samples for
satellite turbidity models: **is it better to use few same-day samples, or more
samples with a time gap between field value and image?**

The work uses Sentinel-2 images and public turbidity records (2017-2026) of
**66 stations in six river systems**: Missouri + Kansas, the California Delta,
the Upper Colorado and the Ohio basin (USA), the tidal Elbe (Germany) and the
Nakdong (South Korea).

> **Status: manuscript before submission (version 0.2.1 of this repository).** Numbers and figures can
> still change before publication. The Elbe in Saxony, used here only for comparison, has its own
> repository and its own paper.

## Main results

| Question | Short answer |
|---|---|
| What does a gap cost? | Error rise at a 2-day gap, log scale: tidal Elbe -0.4 %, Nakdong +1.5 %, California Delta +4.3 % ("gap-tolerant"); Ohio basin +9.9 %, Missouri + Kansas +12.1 %, Upper Colorado +16.2 % ("gap-sensitive"). In turbidity units (FNU, NTU) a gap costs more. |
| More samples or closer samples? | For the same number of visits that are not timed to the satellite, same-day samples only were the worst choice in all six systems. Accepting ±2 days cut the error by 11-28 % after one year and by 6-16 % after four years (first year: 10-28 % if test years without any same-day sample are skipped). |
| Better than a wider window? | Visits on clear overpass days gave the lowest median error in all six systems (best case, because a perfect weather forecast is assumed). |
| Can the cost be predicted before sampling? | Partly. The ratio "change of turbidity / model error" gave the right level for a system within 5 points, but **not** the order of its stations. |
| How many local samples? | With 50 samples of one station, the error was at most 20 % above that of a regional model in five systems; the Nakdong needed 100. |
| Can a model from another river replace them? | Rarely: 27 of 30 unchanged transfers failed, 19 of 20 among the systems with the same unit. |

![Sampling guide](figures/Figure_7.png)

Details, limits and wording: [`docs/results_summary.md`](docs/results_summary.md). All figures with
captions: [`figures/`](figures/README.md).

## Where to find what

```
river-turbidity-time-window/
├─ 00_prepare_data_root.py   makes the working folders and builds the pairs tables
├─ independent_check.R       runs the main scripts again and compares with the stored results
├─ studies/                  all scripts, one folder per study, run in number order
│  ├─ 1_missouri_kansas/     ├─ 5_fast_rivers/        (Upper Colorado, Ohio basin)
│  ├─ 2_california_delta/    ├─ 6_window_vs_samples/  (main result of the paper)
│  ├─ 3_tidal_elbe/          ├─ 7_pattern_study/      (needs data that are not public)
│  └─ 4_nakdong/             └─ 8_paper_figures/
├─ data/                     satellite predictors, open field data, image points
├─ results/                  result tables of every study (CSV)
├─ figures/                  figures of the paper with captions
├─ docs/
│  ├─ pipeline.md            every step: script, input, output, rules
│  ├─ methods.md             design and settings of all tests
│  ├─ data_sources.md        every data source, its terms, and what is NOT here
│  ├─ data_dictionary.md     meaning of the files and columns
│  ├─ stations.csv           all 66 stations with coordinates and pair counts
│  ├─ results_summary.md     results, limits, exploratory parts
│  ├─ decisions.md           why the study was done this way
│  ├─ independent_check.md   guide for a second person who checks the results
│  ├─ changelog.md           what changed between the versions
│  └─ study_plans/           six dated plans with predictions and change logs
├─ Renviron_example.txt      paths to set
├─ CITATION.cff
└─ LICENSE                   MIT (code only)
```

## Quick start

1. Install **R 4.3 or newer** (packages `ranger`, `randomForest`, `ggplot2`, `patchwork`,
   `ggrepel`, `ragg`, `sf`, `png`) and **Python 3.10 or newer** (`pip install -r requirements.txt`).
2. Prepare the working folders outside the repository (about one minute):
   ```
   python 00_prepare_data_root.py "E:/river_data"
   ```
3. Copy `Renviron_example.txt` to `.Renviron`, change the paths to your data root, restart R.
4. Run the scripts of a study in number order from the repository folder, for example:
   ```
   Rscript studies/3_tidal_elbe/04_local_model_tidal_elbe.R
   ```
The full order with inputs and outputs is in [`docs/pipeline.md`](docs/pipeline.md).

**To check the results without reading all scripts**, follow
[`docs/independent_check.md`](docs/independent_check.md): one script, one report.

## What can be repeated from this repository alone

| Part | Possible? |
|---|---|
| Pairs tables of Missouri + Kansas, Delta, Upper Colorado, Ohio basin | Yes. Checked: identical to the files used in the study |
| Local models, gap tests, predictions, stations-or-dates tests of five systems | Yes |
| Window against number of samples, five systems | Yes |
| Everything on the Nakdong | After you download the field values from the agency |
| Transfer of older models (scripts `*transfer_repair*`, `09_q2_*`, `16_*`), the comparisons `08_*` and `18_*`, the pattern study | No, they need Vistula and Elbe (Saxony) field data that are not public |

## Data and terms

Field data: U.S. Geological Survey; Wasserstraßen- und Schifffahrtsverwaltung des Bundes
(kuestendaten.de); National Institute of Environmental Research, South Korea (not included).
**Contains modified Copernicus Sentinel data 2017-2026.** Water areas of the maps:
© OpenStreetMap contributors, Overture Maps Foundation. Relief: Terrain Tiles (Mapzen). See
[`docs/data_sources.md`](docs/data_sources.md).

## Use of AI tools

The AI assistant Claude (Anthropic) was used to help write, run and check analysis code, and to
draft documentation and figures. The research questions, the choice of rivers and the study plans were
decided and approved by the first author before the models were run. The authors take responsibility for
the content. The full declaration is in the paper.

## Licence and citation

Code: MIT (`LICENSE`). Data keep the terms of their sources. Please cite the archived version (see also `CITATION.cff`):

> Anali, A., Rajabpour, F., Ghassaban Khorasgani, B., 2027. More samples or closer samples? Designing field
> sampling strategies for satellite-based river turbidity monitoring: code and data (version 0.2.1). Zenodo.
> https://doi.org/10.5281/zenodo.25873524
