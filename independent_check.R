# =============================================================================
# independent_check.R
#
# Purpose : independent check of the main results by a second person. The script runs the original scripts of
#           this repository in an empty folder and compares the new numbers with the tables in results/.
#           It changes nothing in the repository.
# Guide   : docs/independent_check.md (step by step, for Windows and RStudio)
# Usage   : open river-turbidity-time-window.Rproj, open this file, set the two lines below, click "Source".
#           Or in a terminal: Rscript independent_check.R "<check folder>" short
# Output  : <check folder>/independent_check_report.csv and .txt
# Needs   : R with the package ranger; Python with pandas and numpy (for step 1)
# =============================================================================
CHECK_FOLDER <- "E:/turbidity_check"      # an empty folder outside the repository
LEVEL        <- "short"                   # "short", or "full" (also trains the large random forests)

arg <- if (interactive()) character() else commandArgs(TRUE); if (length(arg) >= 1) CHECK_FOLDER <- arg[1]; if (length(arg) >= 2) LEVEL <- arg[2]
stopifnot(LEVEL %in% c("short", "full"))
if (!file.exists("00_prepare_data_root.py")) stop("Open river-turbidity-time-window.Rproj first: the working folder must be the repository.")
if (!requireNamespace("ranger", quietly = TRUE)) stop('Please run install.packages("ranger") first.')
dir.create(CHECK_FOLDER, FALSE, TRUE); root <- normalizePath(CHECK_FOLDER, "/"); repo <- normalizePath(".", "/")
if (startsWith(paste0(root, "/"), paste0(repo, "/"))) stop("Choose a check folder outside the repository.")
logs <- file.path(root, "logs"); dir.create(logs, FALSE)
Sys.setenv(FAST_ROOT = file.path(root, "fast_rivers"), FOURTH_ROOT = file.path(root, "fourth_river"), EX_ROOT = file.path(root, "exchange_rate"),
           EX_DATA = file.path(root, "exchange_rate/data"), EX_CODE = file.path(repo, "studies/6_window_vs_samples"))
Sys.setenv(PYTHONUTF8 = "1"); REP <- NULL; t00 <- Sys.time()

run <- function(title, program, script, args = character()) {      # a step that is already finished is not repeated
  id <- gsub("[^A-Za-z0-9]+", "_", paste(basename(script), paste(args[!grepl("[/\\\\]", args)], collapse = "_"))); done <- file.path(logs, paste0(id, ".done")); log <- file.path(logs, paste0(id, ".log"))
  cat(format(Sys.time(), "%H:%M"), title, "... "); if (file.exists(done)) { cat("already done\n"); return(invisible()) }
  t0 <- Sys.time(); s <- system2(program, shQuote(c(script, args)), stdout = log, stderr = sub("log$", "messages.txt", log))
  if (s != 0) stop("This step failed. Please send the folder ", logs)
  file.create(done); cat(round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), "min\n") }
R <- file.path(R.home("bin"), "Rscript")

# new and ref: tables with the same key columns; limit: largest difference that still counts as "same result"
compare <- function(what, paper, new, ref, key, value, limit, unit) {
  k <- function(z) do.call(paste, c(lapply(z[key], as.character), sep = "|")); i <- match(k(new), k(ref))
  if (anyNA(i) || !nrow(new)) { REP <<- rbind(REP, data.frame(check = what, paper = paper, values = nrow(new), largest_difference = NA, unit = unit, result = "ROWS MISSING")); return(invisible()) }
  a <- new[[value]]; b <- ref[[value]][i]; d <- if (unit == "%") 100 * abs(a / b - 1) else abs(a - b); m <- max(d, na.rm = TRUE)
  if (any(is.na(a) != is.na(b))) m <- NA
  REP <<- rbind(REP, data.frame(check = what, paper = paper, values = length(a), largest_difference = signif(m, 2), unit = unit,
    result = if (is.na(m)) "DIFFERENT" else if (m < 1e-6) "identical" else if (m <= limit) "same result" else "DIFFERENT")) }
rd <- function(...) read.csv(file.path(...), check.names = FALSE)

# ---- 1. pairs tables from satellite and field data --------------------------------
py <- Sys.which(c("python", "python3", "py")); py <- py[nzchar(py)]
ok <- vapply(py, function(p) suppressWarnings(system2(p, c("-c", shQuote("import pandas, numpy")), stdout = FALSE, stderr = FALSE)) == 0, NA)
if (!any(ok)) stop("Python with pandas and numpy was not found. See docs/independent_check.md, part 1.")
run("1. Build the pairs tables", py[ok][1], "00_prepare_data_root.py", root)
for (s in c("uc", "oh")) compare(paste("Same-day pairs per station,", c(uc = "Upper Colorado", oh = "Ohio basin")[[s]]), "Table 1, Table S1",
  rd(root, "fast_rivers/pairs", paste0(s, "_pairs_summary.csv")), rd("data/5_fast_rivers", paste0(s, "_pairs_summary.csv")), "station", "same_day_pairs", 0, "pairs")

# ---- 2. predictions that were written before the gap tests -------------------------
run("2. Prediction, tidal Elbe", R, "studies/3_tidal_elbe/05_predict_before_gap_tests.R")
run("2. Prediction, Upper Colorado", R, "studies/5_fast_rivers/06_predict_before_gap_tests_fast_rivers.R", "uc")
compare("Predicted error rise, tidal Elbe", "Table S4, Fig. S2", rd(root, "fourth_river/tables/te_prediction.csv"), rd("results/3_tidal_elbe/te_prediction.csv"), c("station", "k"), "predicted_rise", 1, "points")
compare("Predicted error rise, Upper Colorado", "Table S4, Fig. S2", rd(root, "fast_rivers/tables/uc_prediction.csv"), rd("results/5_fast_rivers/uc_prediction.csv"), c("station", "k"), "predicted_rise", 1, "points")

# ---- 3. trade-off test and field plans with linear regression, all 200 draws -------
tab <- file.path(root, "exchange_rate/tables"); med <- function(x) { x[is.na(x)] <- Inf; apply(x, 2, median) }
NAME <- c(te = "tidal Elbe", dl = "California Delta", oh = "Ohio basin", mk = "Missouri + Kansas", uc = "Upper Colorado")
exchange <- function(s, model, last, refs) {
  for (f in c("01_exchange_rate_tests.R", "04_overpass_visits.R")) run(paste0(if (model == "lm") "3. Linear regression, " else "6. Random forest, ", NAME[[s]], ", ", if (grepl("^01", f)) "trade-off and unplanned visits" else "overpass visits"), R, file.path("studies/6_window_vs_samples", f), c(s, model, 1, last))
  a <- readRDS(file.path(tab, sprintf("%s_%s_001.rds", s, model))); b <- readRDS(file.path(tab, sprintf("%s_%s_001_t4.rds", s, model))); j <- b$cp$plan != "fixed"
  n1 <- data.frame(model = model, system = s, a$cs, rmse = med(a$t1)); n2 <- rbind(data.frame(model = model, system = s, a$cp, plan = "unplanned", rmse = med(a$t2)), data.frame(model = model, system = s, b$cp[j, ], rmse = med(b$t4[, j, drop = FALSE])))
  nm <- paste0(NAME[[s]], if (model == "lm") ", linear regression (200 draws)" else paste0(", random forest (draws 1-", last, ")"))
  compare(paste0("Trade-off test, ", nm), if (model == "lm") "Section 3.4, other models" else "Fig. 4", n1, refs[[1]], c("model", "system", "k", "n"), "rmse", 2, "%")
  compare(paste0("Field plans, ", nm), if (model == "lm") "Section 3.5, other models" else "Fig. 5, Table S6", n2, refs[[2]], c("model", "system", "w", "T", "plan"), "rmse", 2, "%") }
for (s in names(NAME)) exchange(s, "lm", 200, list(rd("results/6_window_vs_samples/ex_curves.csv"), rd("results/6_window_vs_samples/ex_overpass.csv")))

if (LEVEL == "full") {
  # ---- 4. accuracy without a gap, 5. gap test, stations test: Upper Colorado --------
  run("4. Accuracy, Upper Colorado", R, "studies/5_fast_rivers/05_local_model_fast_rivers.R", "uc")
  compare("R2 for unseen stations and years, Upper Colorado", "Table 1", rd(root, "fast_rivers/tables/uc_s2_tests.csv"), rd("results/5_fast_rivers/uc_s2_tests.csv"), "test", "R2_log", 0.01, "R2")
  run("5. Gap test, Upper Colorado (the longest step)", R, "studies/5_fast_rivers/07_gap_tests_fast_rivers.R", "uc")
  compare("Error rise with a gap of 1-5 days, Upper Colorado", "Fig. 3a, Table S2", rd(root, "fast_rivers/tables/uc_q1_days_main.csv"), rd("results/5_fast_rivers/uc_q1_days_main.csv"), c("run", "k", "estimate"), "rise", 1, "points")
  # ---- 6. random forest, first 25 of the 200 draws ----------------------------------
  ref <- rd("results/6_window_vs_samples/ex_reference_draws_1_25.csv")
  for (s in c("uc", "te")) exchange(s, "rf", 25, list(ref[ref$test == "trade-off", ], ref[ref$test == "field plan", ]))
  run("7. Stations or dates, Upper Colorado", R, "studies/5_fast_rivers/10_stations_or_dates_fast_rivers.R", "uc")
  compare("Number of stations, Upper Colorado", "Fig. 6b, Table S7", rd(root, "fast_rivers/tables/uc_q3_stations.csv"), rd("results/5_fast_rivers/uc_q3_stations.csv"), c("pool", "m"), "median_ratio", 0.02, "ratio")
}

# ---- report ------------------------------------------------------------------------
write.csv(REP, file.path(root, "independent_check_report.csv"), row.names = FALSE)
txt <- c("Independent check of river-turbidity-time-window", paste("Date:", format(Sys.time(), "%Y-%m-%d %H:%M")), paste("Level:", LEVEL),
  paste("System:", R.version.string, "|", Sys.info()[["sysname"]], "| ranger", as.character(packageVersion("ranger"))),
  paste("Result:", sum(REP$result == "identical"), "identical,", sum(REP$result == "same result"), "same result with small differences,", sum(!REP$result %in% c("identical", "same result")), "different"), "",
  sprintf("%-14s %s [%s]: %d values, largest difference %s %s", toupper(REP$result), REP$check, REP$paper, REP$values, format(REP$largest_difference), REP$unit), "", "Checked by (name, date): ")
writeLines(txt, file.path(root, "independent_check_report.txt")); cat("\n", paste0(txt, "\n"), sep = "")
cat("Report saved in", root, "\nTotal time:", round(as.numeric(difftime(Sys.time(), t00, units = "mins"))), "min\n")
