# =============================================================================
# 14_delta_local_model.R
#
# Purpose : California Delta study, step S6: local random forest.
#           Target = log(turbidity). Headline = each pair is predicted by a
#           model that has seen neither its station nor its year (plan
#          ). The out-of-bag value is never used as accuracy.
# Same as 06_local_model.R (Missouri + Kansas): model, seeds, tests, intervals.
# Different from 06_local_model.R:
#           - stricter test "part": the whole part of the Delta and the year
#             are unseen, because some stations are only 2 km apart
#           - robustness runs without narrow channels (100 m or less) and
#             without images where a band is zero
# Input   : data\processed\dl_pairs_dt0.csv (13_build_pairs_delta.py)
# Output  : outputs\tables\dl_s6_*.csv, dl_s6_summary.txt
# Runtime : about 1 hour with 4 cores (Windows: longer for the shuffle test)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river")
tab  <- file.path(root, "outputs", "tables")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12",
          "NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; N_BOOT <- 2000; N_SHUF <- 499

d <- read.csv(file.path(root, "data", "processed", "dl_pairs_dt0.csv"))
for (f in c("flag_provisional", "flag_sand_b11", "flag_above98", "flag_narrow", "flag_zero_refl")) d[[f]] <- d[[f]] == "True"
stopifnot(!anyNA(d[, PRED]), !anyDuplicated(d[, c("station", "image_date")]))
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
write.csv(t1, file.path(tab, "dl_s6_tests.csv"), row.names = FALSE); print(t1, digits = 3)
write.csv(data.frame(d[, c("station", "part", "image_date", "year", "block14", "turbidity")],
                     log_obs = o, setNames(as.data.frame(P), paste0("pred_", names(P)))),
          file.path(tab, "dl_s6_predictions.csv"), row.names = FALSE)

# ---- 2. per station, part and turbidity class (headline predictions) ---------
cls <- cut(d$turbidity, c(0, 10, 30, 98, 300, Inf),
           c("up to 10", "10-30", "30-98", "98-300", "above 300"))
grp <- function(g, kind) do.call(rbind, lapply(split(seq_along(o), g, drop = TRUE), function(i)
  data.frame(kind = kind, group = as.character(g[i[1]]), t(met(o[i], P$both[i])))))
t2 <- rbind(grp(d$station, "station"), grp(d$part, "part"), grp(ifelse(d$flag_narrow, "narrow", "wide"), "width"), grp(cls, "class"),
            grp(ifelse(d$flag_above98, "above 98", "up to 98"), "range98"))
write.csv(t2, file.path(tab, "dl_s6_groups.csv"), row.names = FALSE); print(t2, digits = 2, row.names = FALSE)

# ---- 4. robustness (100 trees, compared with all data at 100 trees) ------------
keep <- c(list(all = rep(TRUE, nrow(d))),
          setNames(lapply(unique(d$station), function(s) d$station != s), paste("without", unique(d$station))),
          setNames(lapply(2017:2026, function(a) d$year != a), paste("without", 2017:2026)),
          list(`without provisional` = !d$flag_provisional, `without above 98` = !d$flag_above98,
               `without B11 above 0.05` = !d$flag_sand_b11,
               `without narrow channels` = !d$flag_narrow, `without zero reflectance` = !d$flag_zero_refl))
t4 <- do.call(rbind, lapply(names(keep), function(v) {
  e <- d[keep[[v]], ]
  data.frame(run = v, t(met(e$log_turbidity, cv(e, e$log_turbidity, "both", 100))))
}))
write.csv(t4, file.path(tab, "dl_s6_robustness.csv"), row.names = FALSE); print(t4, digits = 3)

# ---- 3. shuffle test (10 trees for real and shuffled) --------------------------
f <- function(r) {
  y <- o; if (r > 0) { set.seed(SEED + r); y <- sample(o) }
  met(y, cv(d, y, "both", 10, SEED + r, threads = if (CORES > 1) 1 else 0))[c("RMSE_log", "R2_log", "spearman")]
}
t3 <- data.frame(run = 0:N_SHUF, do.call(rbind, mclapply(0:N_SHUF, f, mc.cores = CORES)))
write.csv(t3, file.path(tab, "dl_s6_shuffle.csv"), row.names = FALSE)
p_val <- (1 + sum(t3$RMSE_log[-1] <= t3$RMSE_log[1])) / (N_SHUF + 1)
txt <- c("14_delta_local_model.R", capture.output(print(t1, digits = 3)),
         sprintf("Shuffle test: real R2 %.3f, best shuffled R2 %.3f, p = %.3f",
                 t3$R2_log[1], max(t3$R2_log[-1]), p_val),
         capture.output(print(t4[, 1:6], digits = 3)), capture.output(sessionInfo())[1])
writeLines(txt, file.path(tab, "dl_s6_summary.txt")); cat(txt, sep = "\n")
