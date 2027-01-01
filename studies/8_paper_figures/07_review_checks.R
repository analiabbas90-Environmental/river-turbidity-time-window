# =============================================================================
# 07_review_checks.R
#
# Purpose : sensitivity checks asked for in an outside review. All were planned AFTER the results
#           were known (post hoc).
#           gapmk  : gap test of Missouri + Kansas again (300 trees), stored for the parts below
#           blocks : intervals of the gap test with blocks of 7, 14, 30 and 60 days
#           high   : high-turbidity periods defined by the median of 11 days, not by the image day
#           refit  : (a) images with a value of 1 or less left out,
#                    (b) turbidity units with and without the smearing factor of Duan (1983)
#           plans  : stability of the field plans over the random draws and stations
#           line   : prediction line without the Elbe in Saxony
#           transfer: transfer without the Nakdong (NTU), and with the mean offset removed
# Usage   : Rscript 07_review_checks.R gapmk refit blocks high plans line transfer
# Input   : folder EX_DATA (*_pairs_all_dt.csv), CHK_IN (stored predictions and result tables)
#           needed in CHK_IN: te/nk/oh/uc_q1_days_predictions.rds, dl_gap.rds, dl_compare_stations.csv, four_tests.csv,
#           transfer.csv, and in ex_tables the files <system>_rf_*.rds of 01_exchange_rate_tests.R and 04_overpass_visits.R
# Output  : folder CHK_OUT, review_*.csv
# =============================================================================
library(ranger); library(parallel)
want <- commandArgs(TRUE); D <- Sys.getenv("EX_DATA", "E:/More River Researchs/exchange_rate/data"); IN <- Sys.getenv("CHK_IN", "E:/More River Researchs/paper2/review_in"); OUT <- Sys.getenv("CHK_OUT", "E:/More River Researchs/paper2/tables")
CORES <- if (.Platform$OS.type == "windows") 1 else 4; SEED <- 42; SYS <- c("te", "nk", "dl", "oh", "mk", "uc")
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
save_t <- function(z, n) { write.csv(z, file.path(OUT, paste0("review_", n, ".csv")), row.names = FALSE); cat("\n==", n, "\n"); print(z, digits = 3, row.names = FALSE) }
load_s <- function(s) { a <- read.csv(file.path(D, paste0(s, "_pairs_all_dt.csv"))); a <- a[a$matched == "True", ]
  if ("flag_main" %in% names(a)) a <- a[a$flag_main == "True", ]; if ("year_group" %in% names(a)) a$year <- a$year_group
  a$key <- paste(a$station, a$image_date); z <- a[a$dt == 0, ]
  L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; b$log_turbidity[match(z$key, b$key)] }); colnames(L) <- -5:5; stopifnot(!anyNA(L))
  list(z = z, X = as.matrix(z[, PRED]), L = L, o = L[, "0"]) }
lab_k <- function(q, k, r) { set.seed(SEED + r); s <- ifelse(runif(length(q$o)) < .5, 1, -1); q$L[cbind(seq_along(q$o), s * k + 6)] }

if ("gapmk" %in% want) { q <- load_s("mk"); g <- expand.grid(r = 1:10, k = 0:5)
  P <- mclapply(seq_len(nrow(g)), function(j) { y <- lab_k(q, g$k[j], g$r[j]); p <- numeric(length(y))
    for (v in unique(q$z$year)) { te <- q$z$year == v; m <- ranger(x = q$X[!te, ], y = y[!te], num.trees = 300, mtry = 3, min.node.size = 5, seed = SEED + g$r[j], num.threads = 1)
      p[te] <- predict(m, q$X[te, ], num.threads = 1)$predictions }; p }, mc.cores = CORES, mc.preschedule = FALSE)
  saveRDS(list(P = lapply(setNames(0:5, 0:5), function(k) do.call(cbind, P[g$k == k])), station = q$z$station, image_date = q$z$image_date), file.path(IN, "mk_gap.rds")) }

if ("refit" %in% want) {
  J <- rbind(expand.grid(s = SYS, k = 0:2, r = 1:5, low = TRUE, stringsAsFactors = FALSE), expand.grid(s = c("nk", "dl", "uc"), k = 0:2, r = 1:5, low = FALSE, stringsAsFactors = FALSE))
  Q <- lapply(setNames(SYS, SYS), load_s)
  one <- function(j) { q <- Q[[J$s[j]]]; keep <- if (J$low[j]) rep(TRUE, length(q$o)) else rowSums(q$L <= 0) == 0
    y <- lab_k(q, J$k[j], J$r[j]); o <- q$o; p <- s <- rep(NA_real_, length(o))
    for (v in unique(q$z$year)) { te <- keep & q$z$year == v; tr <- keep & q$z$year != v
      m <- ranger(x = q$X[tr, ], y = y[tr], num.trees = 300, mtry = 3, min.node.size = 5, seed = SEED + J$r[j], num.threads = 1)
      p[te] <- predict(m, q$X[te, , drop = FALSE], num.threads = 1)$predictions; s[te] <- mean(exp(y[tr] - m$predictions)) }      # Duan: mean of exp(out-of-bag residuals)
    p <- p[keep]; s <- s[keep]; o <- o[keep]; T <- exp(o)
    data.frame(J[j, ], n = length(o), log = sqrt(mean((p - o)^2)), rmse = sqrt(mean((exp(p) - T)^2)), mae = mean(abs(exp(p) - T)), rmse_duan = sqrt(mean((s * exp(p) - T)^2)), mae_duan = mean(abs(s * exp(p) - T)),
      factor = mean(s), bias = mean(exp(p)) / mean(T), bias_duan = mean(s * exp(p)) / mean(T)) }
  a <- do.call(rbind, mclapply(seq_len(nrow(J)), one, mc.cores = CORES, mc.preschedule = FALSE)); write.csv(a, file.path(OUT, "review_refit_runs.csv"), row.names = FALSE)
  M <- c("log", "rmse", "mae", "rmse_duan", "mae_duan")
  save_t(do.call(rbind, lapply(split(a, list(a$s, a$low), drop = TRUE), function(z) do.call(rbind, lapply(1:2, function(k) { b <- z[z$k == 0, ]; b <- b[order(b$r), ]; c <- z[z$k == k, ]; c <- c[order(c$r), ]
    data.frame(system = z$s[1], low_values = if (z$low[1]) "kept" else "left out", n = z$n[1], k, t(sapply(M, function(m) 100 * (mean(c[[m]] / b[[m]]) - 1))), factor0 = mean(b$factor), factor_k = mean(c$factor), bias0 = mean(b$bias), bias0_duan = mean(b$bias_duan)) })))), "refit") }

if (any(c("blocks", "high") %in% want)) {
  F <- c(te = "te_q1_days_predictions.rds", nk = "nk_q1_days_predictions.rds", dl = "dl_gap.rds", oh = "oh_q1_days_predictions.rds", mk = "mk_gap.rds", uc = "uc_q1_days_predictions.rds")
  G <- lapply(setNames(SYS, SYS), function(s) { q <- load_s(s); p <- readRDS(file.path(IN, F[[s]])); i <- match(q$z$key, paste(p$station, p$image_date)); stopifnot(!anyNA(i), length(i) == nrow(p$P[[1]]))
    q$P <- lapply(p$P, function(m) m[i, , drop = FALSE]); q$day <- as.integer(as.Date(q$z$image_date)); q })
  rise <- function(q, k, w) { A <- crossprod(w, (q$P[[as.character(k)]] - q$o)^2); B <- crossprod(w, (q$P[["0"]] - q$o)^2); 100 * (rowMeans(sqrt(A / B)) - 1) }
  bw <- function(q, len, n = 2000) { b <- match(q$day %/% len, unique(q$day %/% len)); set.seed(SEED); replicate(n, tabulate(sample.int(max(b), replace = TRUE), max(b))[b]) }
  if ("blocks" %in% want) save_t(do.call(rbind, lapply(SYS, function(s) do.call(rbind, lapply(c(7, 14, 30, 60), function(len) { q <- G[[s]]; W <- bw(q, len); do.call(rbind, lapply(1:5, function(k) { e <- rise(q, k, matrix(1, length(q$o), 1)); z <- quantile(rise(q, k, W), c(.025, .975))
    data.frame(system = s, block_days = len, blocks = length(unique(q$day %/% len)), k, rise = e, lo = z[[1]], hi = z[[2]], pass = e <= 10 & z[[2]] < 20) })) })))), "blocks")
  if ("high" %in% want) save_t(do.call(rbind, lapply(SYS, function(s) { q <- G[[s]]; W <- bw(q, 14); m <- apply(q$L, 1, median); m10 <- apply(q$L[, colnames(q$L) != "0"], 1, median)
    grp <- list("image day in top 10 %" = ave(q$o, q$z$station, FUN = function(x) x > quantile(x, .9)) == 1, "11-day median in top 10 %" = ave(m, q$z$station, FUN = function(x) x > quantile(x, .9)) == 1,
                "median of the 10 other days in top 10 %" = ave(m10, q$z$station, FUN = function(x) x > quantile(x, .9)) == 1); grp[["other days (by the 10 other days)"]] <- !grp[[3]]
    do.call(rbind, lapply(names(grp), function(g) { h <- grp[[g]]; r <- lapply(1:2, function(k) c(rise(q, k, matrix(as.numeric(h))), quantile(rise(q, k, W * h), c(.025, .975), na.rm = TRUE)))
      e <- (q$P[["0"]] - q$o)[h, ]; data.frame(system = s, group = g, n = sum(h), R2_no_gap = 1 - mean(colSums(e^2)) / sum((q$o[h] - mean(q$o[h]))^2), rise1 = r[[1]][1], lo1 = r[[1]][2], hi1 = r[[1]][3], rise2 = r[[2]][1], lo2 = r[[2]][2], hi2 = r[[2]][3]) })) })), "high") }

if ("plans" %in% want) {
  rd <- function(s, end) lapply(sprintf(file.path(IN, "ex_tables", "%s_rf_%03d%s.rds"), s, seq(1, 176, 25), end), readRDS)
  md1 <- function(x) { x[is.na(x)] <- Inf; median(x) }; med <- function(x) apply(x, 2, md1)       # a draw without any usable sample counts as the worst error
  save_t(do.call(rbind, lapply(SYS, function(s) { a <- rd(s, ""); b <- rd(s, "_t4"); E <- do.call(rbind, lapply(a, `[[`, "t2")); H <- do.call(rbind, lapply(b, `[[`, "t4")); cp <- a[[1]]$cp; c4 <- b[[1]]$cp
    ns <- length(unique(load_s(s)$z$station)); do.call(rbind, lapply(c(1, 2, 4), function(T) { U <- E[, cp$T == T]; U[is.na(U)] <- Inf; O <- H[, c4$T == T & c4$plan == "pass" & c4$w == 0]; C <- H[, c4$T == T & c4$plan == "clear"]
      best <- function(i) { m <- med(U[i, ]); (0:3)[which(m < 1.03 * min(m))[1]] }; set.seed(SEED)
      bt <- replicate(2000, { i <- sample.int(nrow(U), replace = TRUE); c(best(i), md1(U[i, 3]) / md1(U[i, 1]), md1(C[i]) / min(med(U[i, ]))) })
      m <- med(U)
      data.frame(system = s, stations = ns, station_sets = choose(ns, 5), years = T, draws = nrow(U), draws_without_sample = sum(is.infinite(U)), best = best(1:200), best_1_100 = best(1:100), best_101_200 = best(101:200), best_same_in_resamples = mean(bt[1, ] == best(1:200)),
        w2_vs_w0 = m[3] / m[1], lo = quantile(bt[2, ], .025), hi = quantile(bt[2, ], .975), share_draws_w1_better = mean(U[, 2] < U[, 1]), share_draws_w2_better = mean(U[, 3] < U[, 1]), clear_vs_best = md1(C) / min(m), clo = quantile(bt[3, ], .025), chi = quantile(bt[3, ], .975), share_clear_better_w2 = mean(C < U[, 3]),
        same_day_worst = which.max(m) == 1, clear_best = md1(C) < min(c(m, md1(O)))) })) })), "plans") }

if ("line" %in% want) { z <- read.csv(file.path(IN, "dl_compare_stations.csv")); z <- z[z$station != "ALL" & z$k == 2, ]; f <- read.csv(file.path(IN, "four_tests.csv")); f <- f[f$k == 2, ]
  save_t(do.call(rbind, lapply(list(all = TRUE, "without the Elbe in Saxony" = z$system != "Elbe"), function(i) { q <- z[i, ]; m <- lm(rise ~ rms_to_error, q)
    a <- f[f$station == "ALL", ]; p <- coef(m)[1] + coef(m)[2] * a$ratio; data.frame(stations = nrow(q), intercept = coef(m)[1], slope = coef(m)[2], system = a$system, ratio = a$ratio, predicted = p, observed = a$observed, difference = p - a$observed, constant = mean(q$rise), diff_constant = mean(q$rise) - a$observed) })), "line") }

if ("transfer" %in% want) { t <- read.csv(file.path(IN, "transfer.csv")); N <- c("Tidal Elbe", "Nakdong", "Delta", "Ohio basin", "Missouri + Kansas", "Upper Colorado"); t <- t[t$train %in% N & t$test %in% N & t$train != t$test, ]
  t$ratio_no_offset <- sqrt((1 - t$R2_no_bias) * t$sd_log^2 * (t$n - 1) / t$n) / t$RMSE_own; nk <- t$train == "Nakdong" | t$test == "Nakdong"
  save_t(do.call(rbind, lapply(list("all 30" = TRUE, "FNU only" = !nk, "with the Nakdong (NTU)" = nk), function(i) { q <- t[i, ]; data.frame(transfers = nrow(q), failed = sum(q$error_ratio > 1.2), failed_no_offset = sum(q$ratio_no_offset > 1.2), median = median(q$error_ratio), max = max(q$error_ratio), median_no_offset = median(q$ratio_no_offset), max_no_offset = max(q$ratio_no_offset)) })), "transfer")
  write.csv(t, file.path(OUT, "review_transfer_all.csv"), row.names = FALSE) }
