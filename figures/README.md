# Figures and captions

Main text: Table 1 and Figures 1 to 7. Supplement: Figures S1 to S5.

**Table 1** River systems and field data. Every same-day pair is one satellite image and one daily mean of one station, so the pairs are unique station-days. They are not fully independent: values of one station on two following images are correlated (r = 0.65 to 0.78 on the log scale), and one image serves several stations. All intervals are therefore calculated from blocks of 14 days. R² is for stations and years unseen in training, on the log scale.

|System|Stations|Same-day pairs (unique station-days)|Image days|14-day blocks|Median turbidity (5 to 95%)|R²|
|---|---|---|---|---|---|---|
|Tidal Elbe|8|2,192|562|202|80.6 (23.5 to 210)|0.36|
|Nakdong|13|5,086|763|214|4.3 (1.4 to 16.8)|0.44|
|California Delta|21|6,343|580|247|6.3 (1.7 to 35.4)|0.82|
|Ohio basin|6|2,428|1,337|255|21.4 (3.3 to 115)|0.81|
|Missouri + Kansas|12|4,067|1,197|256|33.3 (9.9 to 266)|0.83|
|Upper Colorado|6|1,582|601|162|51.5 (4.9 to 799)|0.75|

![Figure 1](Figure_1.png)

**Fig. 1** Study areas. (a) Position of the six river systems (coloured circles) and of the Elbe in Saxony (white circle), which is not one of the six: it serves for comparison, and its three stations were among the 36 stations used to fit the 2-day rule of Eq. (1). (b to h) Stations of each system, placed at the image point in mid-channel. In the California Delta only the stations named in the text are labelled. (i) One station of each system (white ring) in two true-colour Sentinel-2 images of the matched data, 3 or 5 days apart, and the change of its daily mean turbidity. The examples are rises close to the 90% value of all changes between images at most 5 days apart in that system; cloud-free pairs on a wide river were picked by eye. Images are 5.6 km wide, with the same brightness factor and no other change. Each system has one fixed colour in all figures; the systems are ordered from low to high loss with the time gap, from cool to warm colours. Map lines delineate study areas and do not necessarily depict accepted national boundaries. Water: © OpenStreetMap contributors, Overture Maps Foundation (release 2026-12-16). Land: Natural Earth. Relief: Terrain Tiles (Mapzen, AWS Open Data; sources in the Supplementary Material); shading is exaggerated and differs between the maps. Satellite images: contains modified Copernicus Sentinel data (2017 to 2025), processed to level 2A by ESA. No AI tool was used to create or change the satellite images. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 2](Figure_2.png)

**Fig. 2** Design of the five tests. (a) Gap test: the field value used for training is taken 0 to 5 days before or after the image; the test always uses the value of the image day in a year that was left out. (b) Trade-off test: models trained with few same-day samples or with more samples and a gap are compared; the curves are a sketch. Darker blue: shorter gap. (c) Three field plans with the same effort, shown on ten real Sentinel-2 overpasses at one station; white images are fully covered by cloud, and an image counts as clear when it passed the cloud filter at the station. The visit days are an example. (d) Local samples test and (e) stations test, drawn on the Missouri + Kansas and the Nakdong; the marked stations are examples. Satellite images: contains modified Copernicus Sentinel data (2020), same brightness factor and no other change; no AI tool was used to create or change them. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 3](Figure_3.png)

**Fig. 3** Cost of a time gap in days: rise of the model error in % when the training values are taken 1 to 5 days from the image. (a) All days. (b) Normal days. (c) High-turbidity days, above the 90% value of the station. The error is the root mean squared error of the natural logarithm of turbidity; in raw units a gap costs more in the muddy systems (Fig. S5). Cross: fails the rule fixed before the runs. The darkest colour stands for 40% or more. Colour bars at the left: colours of the systems as in Fig. 1. High days were chosen by the value of the image day, so a part of their rise is expected. In the Ohio basin, 2 days pass for the whole system but not for the tributaries. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 4](Figure_4.png)

**Fig. 4** Few same-day samples or more samples with a time gap. Random forest, daily mean turbidity on the log scale, tested on same-day values in unseen years. (a) Median error of 200 draws against the number of training samples, relative to 50 same-day samples of the same system (dashed line). Each panel uses the colour of its system; darker means a shorter gap. (b) Number of samples with a 2-day gap that give the same error as one same-day sample, predicted before the test and found. Dashed line: prediction equals result; grey band: within a factor of 1.5; bars: 95% range from 14-day blocks (too narrow to see for some systems); arrows: no upper value within the 800 samples tested. In raw units, no tested number of 2-day samples replaced 200 same-day samples in the Ohio basin, Missouri + Kansas and the Upper Colorado. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 5](Figure_5.png)

**Fig. 5** Three field plans with the same effort, one visit every 14 days at 5 stations for one year: median error of 200 random draws of stations and start days against the time window that is accepted between field sample and image. Baseline (dashed line): unplanned visits with same-day samples only. Bar and background of each panel: colour of the system as in Fig. 1. The clear-sky plan assumes a perfect weather forecast, so it is the best case and not a plan that a programme can always follow. Errors are on the log scale; Fig. S5 shows raw units. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 6](Figure_6.png)

**Fig. 6** Number of samples and number of stations. (a) Error of a model trained only on samples of the tested station, divided by the error of a regional model trained on the other stations of the system. Dashed line: limit of 1.2. The number of samples needed is relative to this regional model: to come close to a weak model does not mean enough accuracy for monitoring. On the Upper Colorado 20 samples pass for the whole system, but 50 are needed for every station. (b) Error of a model trained on 200 samples from 1 to 20 other stations, divided by the same regional error. Lines: median of 100 random draws; colours: systems as in Fig. 1. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure 7](Figure_7.png)

**Fig. 7** Evidence-based guide for a field programme on a river without data. (a) Choice of the time window. (b) Rules for every programme. Italic text: how many of the tested systems support each rule. For the time windows, the rule is the smallest window whose error is within 3% of the lowest error. Dark blue, blue and light blue stand for the time windows and violet for planned overpass visits, as in Fig. 2; the other colours only separate the rules. Failed transfer: error above 1.2 times the error of the river's own model; among the five systems measured in FNU 19 of 20 transfers failed, and 24 of all 30 still failed after the mean offset was removed. The advice comes from six systems and must be checked on other rivers. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure S1](Figure_S1.png)

**Fig. S1** Accuracy without a time gap. (a) Predicted against observed turbidity for pairs whose station and year were both unseen in training. Dashed line: perfect agreement. Darker cells hold more pairs; colours: systems as in Fig. 1. R² is calculated on the natural logarithm of turbidity. Units differ between the systems (FNU, NTU), so raw values must not be compared between panels. (b) R² inside each station (dots) and in the whole system (open diamonds). Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure S2](Figure_S2.png)

**Fig. S2** Can the cost of a gap be predicted? (a) Error rise at a 2-day gap against the typical large change of turbidity in 2 days divided by the model error without a gap (exploratory). The model error is part of both axes; Fig. S4 shows the check without it. Open circle: Elbe in Saxony. Bars: 95% range from 14-day blocks. (b) Error rise predicted before the gap test and found, in the four test systems. (c) Single stations at a 2-day gap. Rank correlation is between the ratio of (a) and the rise found; the written check needed 0.48 to 0.83, depending on the number of stations, and failed in all four systems. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure S3](Figure_S3.png)

**Fig. S3** Cost of a time gap in hours in the two tidal systems. (a) All days. (b) High-turbidity and normal days in the California Delta. Dashed line: limit of 10%. Bars: 95% range from 14-day blocks. The axis shows the tested gaps as categories; their distances are not to scale. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure S4](Figure_S4.png)

**Fig. S4** Fig. S2a without the shared model error (post hoc check, planned after the results were known). (a) Error rise against the change of turbidity alone. (b) Added squared error, which is not divided by the model error. The rank correlation stays high in both. (c) Error rise predicted for each system by a rule fitted to the other systems, with and without the model error; mean miss in percentage points. Open circle: Elbe in Saxony. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).

![Figure S5](Figure_S5.png)

**Fig. S5** Main results in raw turbidity units (post hoc check, planned after the results were known). The models are the same; predictions are transformed back before the error is calculated. (a) Rise of the error with the gap, with 95% ranges from 14-day blocks. Dashed line: limit of 10%. (b) Error of unplanned visits against the accepted time window, relative to same-day samples only, median of 40 draws. After 4 years, same-day samples from visits planned on overpass days (not shown) had a lower mean absolute error than every unplanned window in four systems: 0.78 against 0.80 in the California Delta, 0.86 against 0.87 in the Ohio basin, 0.82 against 0.88 in Missouri + Kansas and 0.87 against 0.93 on the Upper Colorado. Drawn with AI-assisted code (see "Use of AI tools" in the main README and the declaration in the paper).
