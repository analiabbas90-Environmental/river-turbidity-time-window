# =============================================================================
# 05_local_model_fast_rivers.R
#
# Purpose : step 3 of protocol: random forest WITHOUT a time gap.
#           Target = log(turbidity). Headline = station and year both unseen.
# Same as 04_local_model_nakdong.R (Nakdong): model, seeds, tests, intervals, shuffle test.
# Different from 04_local_model_nakdong.R: one run per system; short years are joined
#           (year_group); turbidity classes are higher, because the water is muddy
# Input   : pairs\<uc|oh>_pairs_dt0.csv (04_build_pairs_fast_rivers.py)
# Output  : tables\<uc|oh>_s2_*.csv, <uc|oh>_s2_summary.txt
# Usage   : Rscript 05_local_model_fast_rivers.R uc   (then oh)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("FAST_ROOT", "E:/More River Researchs/fast_rivers"); pre <- commandArgs(TRUE)[1]          # uc = Upper Colorado, oh = Ohio basin
stopifnot(pre %in% c("uc", "oh")); SYS <- c(uc = "whole Upper Colorado", oh = "whole Ohio basin")[[pre]]
tab  <- file.path(root, "tables")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12",
          "NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; N_BOOT <- 2000; N_SHUF <- 499

d <- read.csv(file.path(root, "pairs", paste0(pre, "_pairs_dt0.csv")))
d$year <- d$year_group
for (f in c("flag_b11", "flag_zero_band", "flag_narrow", "flag_provisional")) d[[f]] <- d[[f]] == "True"
stopifnot(length(unique(d$station)) == 6, !anyNA(d[, PRED]), !anyDuplicated(d[, c("station", "image_date")]))
cat("Pairs:", nrow(d), "| stations:", length(unique(d$station)),
    "| station-years:", length(unique(paste(d$station, d$year))), "\n")

# predictions for every pair; test = "both", "station", "year" or "part"
cv <- function(d, y, test, trees, seed = SEED, threads = 0) {
  id <- switch(test, both = paste(d$station, d$year), station = d$station, year = d$year, part = paste(d$part, d$year))
  X <- as.matrix(d[, PRED]); p <- rep(NA_real_, nrow(d))
  for (g in unique(id)) {
    te <- which(id == g); s <- d$station[te[1]]; w <- d$part[te[1]]; a <- d$year[te[1]]
    tr <- switch(test, both = d$station != s & d$year != a,
                 station = d$station != s, year = d$year != a,
                 part = d$part != w & d$year != a)
    m <- ranger(x = X[tr, ], y = y[tr], num.trees = trees, mtry = 3, min.node.size = 5,
                seed = seed, num.threads = threads)
    p[te] <- predict(m, X[te, , drop = FALSE], num.threads = max(threads, 1))$predictions
  }
  p
}
met <- function(o, p) {
  c(n = length(o), RMSE_log = sqrt(mean((p - o)^2)),
    R2_log = 1 - sum((p - o)^2) / sum((o - mean(o))^2),
    bias_log = mean(p - o), spearman = cor(o, p, method = "spearman"),
    RMSE_FNU = sqrt(mean((exp(p) - exp(o))^2)),
    median_error_pct = 100 * (exp(median(abs(p - o))) - 1))
}
# 95 % intervals: 14-day blocks, all stations of a block kept together
block_ci <- function(o, p, block) {
  ids <- split(seq_along(o), block); set.seed(SEED)
  b <- replicate(N_BOOT, {
    i <- unlist(ids[sample.int(length(ids), replace = TRUE)], use.names = FALSE)
    met(o[i], p[i])[c("RMSE_log", "R2_log", "spearman")]
  })
  apply(b, 1, quantile, c(.025, .975))
}

# ---- 1. three tests -----------------------------------------------------------
o <- d$log_turbidity
P <- list(both = cv(d, o, "both", 1000), station = cv(d, o, "station", 1000),
          year = cv(d, o, "year", 1000), part = cv(d, o, "part", 1000))
t1 <- do.call(rbind, lapply(names(P), function(v) {
  q <- block_ci(o, P[[v]], d$block14)
  data.frame(test = v, t(met(o, P[[v]])), RMSE_lo = q[1, 1], RMSE_hi = q[2, 1],
             R2_lo = q[1, 2], R2_hi = q[2, 2], rho_lo = q[1, 3], rho_hi = q[2, 3])
}))
write.csv(t1, file.path(tab, paste0(pre, "_s2_tests.csv")), row.names = FALSE); print(t1, digits = 3)
write.csv(data.frame(d[, c("station", "part", "image_date", "year", "block14", "turbidity")],
                     log_obs = o, setNames(as.data.frame(P), paste0("pred_", names(P)))),
          file.path(tab, paste0(pre, "_s2_predictions.csv")), row.names = FALSE)

# ---- 2. per station, part and turbidity class (headline predictions) ---------
cls <- cut(d$turbidity, c(0, 10, 50, 200, 1000, Inf),
           c("up to 10", "10-50", "50-200", "200-1000", "above 1000"))
grp <- function(g, kind) do.call(rbind, lapply(split(seq_along(o), g, drop = TRUE), function(i)
  data.frame(kind = kind, group = as.character(g[i[1]]), t(met(o[i], P$both[i])))))
t2 <- rbind(grp(d$station, "station"), grp(d$part, "part"), grp(cls, "class"))
write.csv(t2, file.path(tab, paste0(pre, "_s2_groups.csv")), row.names = FALSE); print(t2, digits = 2, row.names = FALSE)

# ---- 4. robustness (100 trees, compared with all data at 100 trees) ------------
keep <- c(list(all = rep(TRUE, nrow(d))),
          setNames(lapply(unique(d$station), function(s) d$station != s), paste("without", unique(d$station))),
          setNames(lapply(unique(d$year), function(a) d$year != a), paste("without", unique(d$year))),
          list(`without B11 above 0.05` = !d$flag_b11,
               `without a zero band` = !d$flag_zero_band,
               `without provisional` = !d$flag_provisional, `without narrow stations` = !d$flag_narrow))
t4 <- do.call(rbind, lapply(names(keep), function(v) {
  e <- d[keep[[v]], ]
  data.frame(run = v, t(met(e$log_turbidity, cv(e, e$log_turbidity, "both", 100))))
}))
write.csv(t4, file.path(tab, paste0(pre, "_s2_robustness.csv")), row.names = FALSE); print(t4, digits = 3)

# ---- 3. shuffle test (10 trees for real and shuffled) --------------------------
f <- function(r) {
  y <- o; if (r > 0) { set.seed(SEED + r); y <- sample(o) }
  met(y, cv(d, y, "both", 10, SEED + r, threads = if (CORES > 1) 1 else 0))[c("RMSE_log", "R2_log", "spearman")]
}
t3 <- data.frame(run = 0:N_SHUF, do.call(rbind, mclapply(0:N_SHUF, f, mc.cores = CORES)))
write.csv(t3, file.path(tab, paste0(pre, "_s2_shuffle.csv")), row.names = FALSE)
p_val <- (1 + sum(t3$RMSE_log[-1] <= t3$RMSE_log[1])) / (N_SHUF + 1)
txt <- c("05_local_model_fast_rivers.R", SYS, capture.output(print(t1, digits = 3)),
         sprintf("Shuffle test: real R2 %.3f, best shuffled R2 %.3f, p = %.3f",
                 t3$R2_log[1], max(t3$R2_log[-1]), p_val),
         capture.output(print(t4[, 1:6], digits = 3)), capture.output(sessionInfo())[1])
writeLines(txt, file.path(tab, paste0(pre, "_s2_summary.txt"))); cat(txt, sep = "\n")
