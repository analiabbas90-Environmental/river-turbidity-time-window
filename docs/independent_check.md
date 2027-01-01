# Independent check: guide for a second person

**Goal.** A person who did not write the scripts runs them once and sees whether the numbers of the paper come
out again. You do not need to understand the code. One script does the work and writes a report.

| | Level "short" | Level "full" |
|---|---|---|
| What is checked | data tables, written predictions, trade-off test and field plans with linear regression (all 200 draws, five systems) | the same, plus R², gap test and stations test of the Upper Colorado, and the random forest for trade-off test and field plans (draws 1-25, two systems) |
| Computer time | 11 minutes on our test computer (Linux, 4 cores); plan 15-30 minutes on a laptop | about 20 minutes more on our test computer; plan 1-2 hours on a Windows laptop |

Please run **"short" first**. If it works, run **"full"**: it checks the main results of the paper. Steps that are
finished are not repeated, so you can stop and start again.

## Part 1. Prepare the computer (once)

1. Install **R** (version 4.3 or newer) from <https://cran.r-project.org> and **RStudio Desktop** from
   <https://posit.co/download/rstudio-desktop/>.
2. Install **Python** (version 3.10 or newer) from <https://www.python.org/downloads/>. On the first page of the
   installer, tick **"Add python.exe to PATH"**.
3. Open the Windows **Command Prompt** (Start menu, type `cmd`, press Enter), and run:
   ```
   python -m pip install pandas numpy
   ```
4. Open RStudio. In the **Console** (bottom left), run:
   ```
   install.packages("ranger")
   ```

## Part 2. Get the repository

1. Open the repository page on GitHub. While it is private, you need an invitation from the owner.
2. Click the green button **Code**, then **Download ZIP**.
3. Right-click the ZIP file, then **Extract All**. A short folder such as `E:\check\` is best, because Windows
   has problems with long paths.

## Part 3. Run the check

1. In the extracted folder, double-click **`river-turbidity-time-window.Rproj`**. RStudio opens.
2. In RStudio: **File → Open File…** and choose **`independent_check.R`**.
3. Near the top, set the two lines:
   ```r
   CHECK_FOLDER <- "E:/turbidity_check"      # an empty folder outside the repository
   LEVEL        <- "short"
   ```
   Use `/` and not `\` in the path.
4. Click **Source** (top right of the script window). The Console shows every step and its time.
5. When it is finished, change `LEVEL` to `"full"`, save, and click **Source** again.

## Part 4. Read the report

The report is `independent_check_report.txt` in the check folder. There is one line for each check.

| Result | Meaning |
|---|---|
| IDENTICAL | same numbers |
| SAME RESULT | small difference, for example from another version of R or `ranger`. Limits: 1 percentage point for error rises, 2 % for errors, 0.01 for R², 0.02 for the stations ratio |
| DIFFERENT, ROWS MISSING | please do not change anything, and send the report and the folder `logs` to the first author |

If a step stops with an error, send the folder `logs` that is named in the message.

## Part 5. Compare with the paper by eye

Please open the manuscript and check these numbers against the new tables in the check folder.

| Number in the paper | Where in the paper | New table (after "full") | What to look for |
|---|---|---|---|
| 1,582 pairs, Upper Colorado | Table 1 | `fast_rivers/pairs/uc_pairs_summary.csv` | sum of `same_day_pairs` |
| R² 0.75 (0.72-0.79) | Table 1 | `fast_rivers/tables/uc_s2_tests.csv` | row `both`: `R2_log`, `R2_lo`, `R2_hi` |
| +16.2 % (11.7-21.2) at 2 days | Section 3.2 | `fast_rivers/tables/uc_q1_days_main.csv` | row `whole Upper Colorado`, `k` = 2, `single`: `rise`, `lo`, `hi` |
| predicted rise 11.9 % | Table S4 | `fast_rivers/tables/uc_prediction.csv` | row `ALL`, `k` = 2: `predicted_rise` |
| predicted rise -1.9 %, tidal Elbe | Table S4 | `fourth_river/tables/te_prediction.csv` | row `ALL`, `k` = 2: `predicted_rise` |
| error ratio 1.29 to 1.04 | Table S7 | `fast_rivers/tables/uc_q3_stations.csv` | `median_ratio`, `m` = 1 and 5 |

## Part 6. Tell the authors

Write your name and the date in the last line of the report and send it by email. Please also write what
you did **not** check.

## What this check does not cover

- The Nakdong: its single field values are not in the repository.
- The download of the satellite and field data. The check starts from the stored data.
- The random forest with all 200 draws and for all systems (about 3 hours on 4 cores).
- The transfer of older models, which needs data that are not public.
- Whether the study design and the conclusions are right. That needs reading the paper.

## Test of this guide

On 31 December 2026 the script ran from start to end at level "full" on Linux (R 4.3.3, `ranger` 0.16.0): 21 of 21 checks
were identical. It was made with an AI assistant and has not been tested on Windows yet. It does not replace the
check by a person.
