# Data sources and terms

Terms were checked on the official pages on 30 December 2026.

## Field data (turbidity)

| System | Source and how it was read | Value used | Terms | In this repository? |
|---|---|---|---|---|
| Missouri + Kansas, 12 stations | U.S. Geological Survey, `waterservices.usgs.gov/nwis/dv`, parameter 63680 (FNU), statistic 00003, 2017-2026 | published daily mean | USGS: most of its information is in the public domain; credit is asked for ([page](https://www.usgs.gov/information-policies-and-instructions/acknowledging-or-crediting-usgs)) | **Yes** |
| California Delta, 21 stations | U.S. Geological Survey, `waterservices.usgs.gov/nwis/iv`, parameter 63680, 15-minute values read month by month | daily mean (day in UTC-8, at least 72 of 96 values), and single values | as above | **Yes**, cleaned 15-minute and daily values |
| Upper Colorado 6, Ohio basin 6 | U.S. Geological Survey, daily and 15-minute values (`03_field_daily_fast_rivers.py` downloads them) | daily mean; at four stations calculated from 15-minute values | as above | **Yes** |
| Tidal Elbe, 8 stations | Wasserstraßen- und Schifffahrtsverwaltung des Bundes, [kuestendaten.de](https://www.kuestendaten.de/DE/Services/Messreihen_Dateien_Download/Download_Zeitreihen_node.html), one zip file per station, downloaded 29 December 2026 | daily mean (UTC+1, at least 75 % of the values), and single values | [Data licence Germany, Zero 2.0](https://www.govdata.de/dl-de/zero-2-0); named on the download page for the data of the portal. The measurements come from three bodies: Institut für Hygiene und Umwelt Hamburg (Bunthaus, Seemannshöft, Blankenese), NLWKN Niedersachsen (Grauerort) and WSA Elbe-Nordsee (D1-D4) | **Yes**, daily values and pairs tables. The raw files (about 55 MB) must be downloaded from the source |
| Nakdong, 13 stations + Gumi | National Institute of Environmental Research (NIER), [confirmed data of the automatic network](https://water.nier.go.kr/web/autoMeasure/confirm?pMENU_NO=7), 2017-2025 | published daily value (NTU) | NIER offers its water-quality database as [open data 15081073](https://www.data.go.kr/data/15081073/openapi.do) "with no restriction on use". The website's own copyright page asks users to contact the agency for material without an open licence mark | **No single values.** Only image points, satellite predictors and result tables |
| Vistula (Warsaw), 16 stations | MSc thesis of the author; the field data belong to the Warsaw water company (MPWiK) | laboratory samples | not public, permission needed | **No** |
| Elbe in Saxony, 3 stations | BfUL Sachsen, wasser.sachsen.de (see the repository of that study) | daily mean | no open licence found | **No** |

The satellite predictors have 14 Nakdong stations and the pairs counts include Gumi, but the
main analysis leaves Gumi out (see `decisions.md`).

**Results left out on purpose.** Rows of result tables that come from models trained on Vistula
data (alone, with the Elbe, or with all earlier rivers) are not in `results/`, and the same scores
are marked "not shown" in the study plans, until the use of these data is cleared.

## How to get the Nakdong values

1. Open the page of the automatic network (link above) and choose daily values, turbidity, and the
   stations of `data/4_nakdong/nk_image_points.csv` (column `site`), 2017-2025.
2. Save them as one CSV file `nk_field_daily.csv` with the columns `site, station, date, turbidity`.
3. Run `studies/4_nakdong/03_build_pairs_nakdong.py`.

## Satellite data

| Data | Source | Used for | Terms |
|---|---|---|---|
| Sentinel-2 L2A surface reflectance (Sen2Cor), harmonised | Google Earth Engine, [`COPERNICUS/S2_SR_HARMONIZED`](https://developers.google.com/earth-engine/datasets/catalog/COPERNICUS_S2_SR_HARMONIZED) | the 20 predictors | Copernicus: free use, distribution and adaptation with a source note ([licence](https://ads.atmosphere.copernicus.eu/licences/ec-sentinel)) |
| Cloud Score+ (`cs_cdf`) | Google Earth Engine, `GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED` | cloud filter | see its Earth Engine page |
| Sentinel-2 L2A as cloud-optimised files | AWS open data, bucket `sentinel-cogs` | choice of image points only | Copernicus, as above |

Source note: *Contains modified Copernicus Sentinel data 2017-2026.*
The files `*_s2_predictors*.csv` are such modified data: band medians of 3x3 pixel windows.

## Map data

| Data | Source | Terms | File |
|---|---|---|---|
| River and lake areas | OpenStreetMap through Overture Maps, release 2026-12-16 | Open Database License (ODbL): © OpenStreetMap contributors, Overture Maps Foundation | `data/8_paper_figures/water_*.geojson` |
| Land areas | Natural Earth | public domain | `data/8_paper_figures/world_land.geojson` |

## Source notes for papers

- "Turbidity data courtesy of the U.S. Geological Survey."
- "Trübungsdaten, Wasserstraßen- und Schifffahrtsverwaltung des Bundes, www.kuestendaten.de, 29.12.2026", with the measuring bodies named above.
- "Turbidity of the automatic network: National Institute of Environmental Research, South Korea, water.nier.go.kr."
