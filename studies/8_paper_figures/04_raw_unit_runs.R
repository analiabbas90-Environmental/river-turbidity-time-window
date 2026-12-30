# =============================================================================
# 04_raw_unit_runs.R
#
# Purpose : repeats the trade-off test, the field plans and the gap test of the California Delta with the same
#           models and random numbers as before, and also stores the errors in raw turbidity units (FNU/NTU).
#           Post hoc sensitivity analysis: planned after the main results were known.
# Input   : *_pairs_all_dt.csv (folder EX_DATA), 01_exchange_rate_tests.R and 04_overpass_visits.R (folder EX_CODE)
# Output  : <RAW_OUT>\<system>_<first draw>.rds and dl_gap.rds
# Usage   : Rscript 04_raw_unit_runs.R uc 1 25     (system, first and last draw; the paper uses draws 1-40, in parts of 10)
#           Rscript 04_raw_unit_runs.R gap         (gap test of the California Delta, 4 cores)
# =============================================================================
library(ranger); arg <- commandArgs(TRUE); GAP <- arg[1] == "gap"
S <- if (GAP) "dl" else arg[1]; MODEL <- "rf"; R <- if (GAP) 1:10 else as.integer(arg[2]):as.integer(arg[3])
code <- Sys.getenv("EX_CODE", "E:/More River Researchs/exchange_rate/R"); out <- Sys.getenv("RAW_OUT", "E:/More River Researchs/paper2/raw_runs"); dir.create(out, FALSE, TRUE)
src <- readLines(file.path(code, "01_exchange_rate_tests.R")); eval(parse(text = src[grep("^root <- ", src):(grep("^# ---- test 1", src) - 1)]))

if (GAP) {                                   # ---- gap test of the Delta: predictions for gaps of 0-5 days ----
  g <- expand.grid(r = R, k = 0:5)
  P <- parallel::mclapply(seq_len(nrow(g)), function(j) { set.seed(SEED + g$r[j]); s <- ifelse(runif(length(o)) < .5, 1L, -1L); y <- lab(seq_along(o), s * g$k[j]); p <- numeric(length(o))
    for (v in yrs) { tr <- which(img$year != v); te <- which(img$year == v)
      m <- ranger(x = X[tr, ], y = y[tr], num.trees = 300, mtry = 3, min.node.size = 5, seed = SEED + g$r[j], num.threads = 1); p[te] <- predict(m, X[te, ], num.threads = 1)$predictions }
    p }, mc.cores = 4, mc.preschedule = FALSE)
  saveRDS(list(P = lapply(setNames(0:5, 0:5), function(k) do.call(cbind, P[g$k == k])), o = o, block14 = img$block14, station = img$station, image_date = img$image_date), file.path(out, "dl_gap.rds")); quit("no") }

# every function below is the original one; only the summary of the errors is extended
raw <- function(E, y = o) { P <- E; list(log = sqrt(colMeans((P - y)^2)), rmse = sqrt(colMeans((exp(P) - exp(y))^2)), mae = colMeans(abs(exp(P) - exp(y)))) }
patch <- function(txt) { txt <- gsub(" - o[te])^2", ")", txt, fixed = TRUE); txt <- gsub("<- (fit(", "<- (fit(", txt, fixed = TRUE); txt }   # E now holds predictions, not squared errors
t12 <- patch(src[(grep("^# ---- test 1", src)):(grep("^f <- file.path", src) - 1)])
t12 <- sub("list(rmse = sqrt(colMeans(E)), bl = apply(E, 2, bsum))", "raw(E)", t12, fixed = TRUE); t12 <- sub("list(rmse = sqrt(colMeans(E)), N = colMeans(N))", "raw(E)", t12, fixed = TRUE); eval(parse(text = t12)); cpT2 <- cp
s4 <- readLines(file.path(code, "04_overpass_visits.R")); t4 <- patch(s4[grep("^full <- ", s4):(grep("^t0 <- ", s4) - 1)]); t4 <- sub("list(rmse = sqrt(colMeans(E)), N = colMeans(N))", "raw(E)", t4, fixed = TRUE); eval(parse(text = t4)); cp4 <- cp
f <- file.path(out, sprintf("%s_%03d.rds", S, R[1])); if (file.exists(f)) quit("no"); t0 <- Sys.time()
z1 <- lapply(R, one1); z4 <- lapply(R, one4); cp <- cpT2; z2 <- lapply(R, one2)
b <- function(z) sapply(c("log", "rmse", "mae"), function(m) t(sapply(z, `[[`, m)), simplify = FALSE)
saveRDS(list(cs = cs, cp = cpT2, cp4 = cp4, draws = R, t1 = b(z1), t2 = b(z2), t4 = b(z4)), f); cat(S, range(R), format(Sys.time() - t0), "\n")
