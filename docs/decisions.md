# Main decisions

| Decision | Why |
|---|---|
| Separate from the Elbe (Saxony) study | That study asks about one river with daily data. This one asks how to plan samples for a river that has no data yet |
| Missouri + Kansas first, California Delta second | Both passed a rule written before the count: at least 8 stations about 80 m wide or more, each with at least 100 same-day pairs. The Delta is a contrast: tidal, clearer, 15-minute data |
| Tidal Elbe, then Nakdong | To test the explanation on data that were not used to make it. The tidal Elbe is the lower part of the river of the Saxony study, not a new river |
| Upper Colorado and Ohio basin | Added on 30 December 2026, **after** the Nakdong had been called the last river, to test systems where a larger loss was expected |
| Four Kansas River points moved | At Ogden, Wamego, Topeka and DeSoto moving sand bars touched the first windows. The old rows stay in `mk_s2_predictors_kansas.csv`, but `05_build_pairs.py` replaces them |
| Delta stations Marker 5 and Marker 10 left out | Their only sensor is 4 ft above the river bed |
| Gumi (Nakdong) left out of the main analysis | It stands where a side stream with treated wastewater joins the river. Its missing satellite signal had been seen before this choice. Results with Gumi are reported too |
| Four narrow stations kept (Cameo, State Line, Gunnison, Lockport) | 60-80 m wide at low water; results without them are in the robustness tables |
| Logarithm as target | Turbidity covers three orders of magnitude. The main results are therefore on the log scale, and raw units are reported as a check |
| Sen2Cor L2A only | Same product in all systems and in the earlier studies |
| Main runs keep the year of the **image** apart | This was the rule in the plans. The check `08_year_checks.R` shows that training values from the test year change the 2-day rise by 0.1 points at most |
| Words "gap-sensitive" and "gap-tolerant" | They describe the model error, not the water. The tidal Elbe is gap-tolerant although its turbidity changes strongly within hours. The dated study plans still use "fast" and "slow" |
| Data root outside the repository | Large files and private data stay out of git |

## Folder names

The working folders keep their first names: `third_river` = studies 1 and 2, `fourth_river` = study 3,
`nakdong` = study 4, `fast_rivers` = study 5, `exchange_rate` = study 6, `patterns` = study 7,
`paper2` = study 8.
