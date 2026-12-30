# =============================================================================
# 15_delta_q1_days_hours.R
#
# Purpose : California Delta study, step S7, question Q1: which time gap between
#           field value and image is acceptable? Q1a = days, Q1b = hours.
# Design  : plan. Training labels are taken k days (0-5) or h hours
#           (0, 1, 2, 3, 6, 12, 24) from the image, random side, 10 repeats.
#           Test = value without a gap in a year that the model has not seen.
#           Q1a: daily means. Q1b: single 15-minute values.
#           Same images for every gap. Target = log(turbidity).
# Rule    : a gap passes if the rise of the error is <= 10 % and the upper 95 %
#           limit < 20 %, for "single" AND "avg10". Limit = largest gap for
#           which this gap and all smaller gaps pass. General for the Delta only
#           if it passes in each of the five parts. Not informative if the model
#           without a gap has R2 < 0.30.
# Same as 07_q1_time_gap.R (Missouri + Kansas): model, seeds, repeats, blocks, rule.
# Different from 07_q1_time_gap.R:
#           - hours; five parts of the Delta in place of two rivers
#           - model accuracy (R2) of every run is given, for the R2 rule
#           - comparison of 6 with 24 hours, and of the value at the image with
#             the daily mean
# Input   : data\processed\dl_pairs_all_dt.csv, dl_labels_long.csv,
#           dl_pairs_hours.csv, dl_field_daily.csv (11_delta_field_values.py, 13_build_pairs_delta.py)
# Output  : outputs\tables\dl_q1_days_*.csv, dl_q1_hours_*.csv, dl_q1_summary.txt
# Usage   : Rscript 15_delta_q1_days_hours.R          (days, then hours)
#           Rscript 15_delta_q1_days_hours.R days     (only one of them)
# Runtime : about 2 hours with 4 cores for both
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river")
tab  <- file.path(root, "outputs", "tables")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
arg <- commandArgs(TRUE); KINDS <- if (length(arg) && arg[1] %in% c("days", "hours")) arg[1] else c("days", "hours")
# Linux/Mac: several models at the same time, one core each. Windows: one model at
# a time on all cores. The results are the same, because every tree has its own seed.
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
THREADS <- if (CORES > 1) 1 else 0                            # 0 = all cores
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12",
          "NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; N_BOOT <- 2000; LIM <- 10; LIM_UP <- 20; R2_MIN <- 0.30
t0 <- Sys.time()
tick <- function(m) cat(sprintf("%6.1f min  %s\n", as.numeric(difftime(Sys.time(), t0, units = "mins")), m))
FLAGS <- c("matched", "flag_provisional", "flag_sand_b11", "flag_above98", "flag_narrow", "flag_zero_refl")
daily <- read.csv(file.path(root, "data", "processed", "dl_field_daily.csv"))
p90 <- tapply(daily$turbidity, daily$station, quantile, .9)

# ---- data: one row per image, label matrix L with one column per gap -------------
load_days <- function() {
  a <- read.csv(file.path(root, "data", "processed", "dl_pairs_all_dt.csv"))
  img <- a[a$dt == 0, ]; key <- paste(img$station, img$image_date)
  b <- rbind(a[, c("station", "image_date", "dt", "turbidity")],
             read.csv(file.path(root, "data", "processed", "dl_labels_long.csv")))
  L <- sapply(c(-10, -7, -5:5, 7, 10), function(k) {
    z <- b[b$dt == k, ]; log(z$turbidity[match(key, paste(z$station, z$image_date))]) })
  colnames(L) <- c(-10, -7, -5:5, 7, 10)
  list(img = img, L = L, gaps = 0:5)
}
load_hours <- function() {
  img <- read.csv(file.path(root, "data", "processed", "dl_pairs_hours.csv")); H <- c(1, 2, 3, 6, 12, 24)
  L <- log(as.matrix(img[, c(paste0("hm", rev(H)), "h0", paste0("hp", H))])); colnames(L) <- c(-rev(H), 0, H)
  list(img = img, L = L, gaps = c(0, H))
}

# ---- helpers ---------------------------------------------------------------------
cv <- function(use, lab, trees, seed, fold = "year") {
  X <- as.matrix(img[use, PRED]); y <- lab[use]; g <- img[[fold]][use]
  p <- rep(NA_real_, length(use))
  for (v in unique(g)) {
    te <- g == v
    m <- ranger(x = X[!te, ], y = y[!te], num.trees = trees, mtry = 3, min.node.size = 5, seed = seed,
                num.threads = THREADS)
    p[te] <- predict(m, X[te, , drop = FALSE], num.threads = THREADS)$predictions
  }
  p
}
side <- function(r) { set.seed(SEED + r); runif(nrow(img)) < 0.5 }
label <- function(k, r, mode = "random") {
  plus <- switch(mode, random = side(r), after = rep(TRUE, nrow(img)), before = rep(FALSE, nrow(img)))
  ifelse(plus, L[, as.character(k)], L[, as.character(-k)])
}
runs <- function(use, ks, reps, trees, fold = "year", mode = "random")
{
  g <- expand.grid(r = seq_len(reps), k = ks)
  p <- mclapply(seq_len(nrow(g)), function(i) cv(use, label(g$k[i], g$r[i], mode), trees, SEED + g$r[i], fold),
                mc.cores = CORES, mc.preschedule = FALSE)
  stopifnot(all(lengths(p) == length(use)))
  setNames(lapply(ks, function(k) do.call(cbind, p[g$k == k])), ks)
}
rise <- function(Pk, P0, o, w, est) {
  if (est == "avg10") { Pk <- cbind(rowMeans(Pk)); P0 <- cbind(rowMeans(P0)) }
  100 * rowMeans(sqrt(crossprod(w, (Pk - o)^2) / crossprod(w, (P0 - o)^2)) - 1)
}
weights <- function(block) {
  b <- match(block, unique(block)); n <- max(b); set.seed(SEED)
  replicate(N_BOOT, tabulate(sample.int(n, replace = TRUE), nbins = n)[b])
}
r2 <- function(p, o) 1 - sum((p - o)^2) / sum((o - mean(o))^2)
assess <- function(P, use, run, sel = rep(TRUE, length(use))) {
  o <- L[use, "0"][sel]; W <- weights(img$block14[use][sel]); one <- matrix(1, length(o), 1)
  do.call(rbind, lapply(setdiff(names(P), "0"), function(k) do.call(rbind, lapply(c("single", "avg10"), function(est) {
    A <- P[[k]][sel, , drop = FALSE]; B <- P[["0"]][sel, , drop = FALSE]
    q <- quantile(rise(A, B, o, W, est), c(.025, .975), na.rm = TRUE)
    e <- rise(A, B, o, one, est)
    data.frame(run = run, n = length(o), k = as.integer(k), estimate = est, R2_0 = mean(apply(B, 2, r2, o)),
               RMSE0 = mean(sqrt(colMeans((B - o)^2))), RMSEk = mean(sqrt(colMeans((A - o)^2))),
               rise = e, lo = q[[1]], hi = q[[2]], pass = e <= LIM & q[[2]] < LIM_UP)
  }))))
}
limit_of <- function(t) {
  ok <- tapply(t$pass, t$k, all); s <- 0
  if (!"1" %in% names(ok)) return(NA)
  for (k in names(ok)) if (ok[[k]]) s <- as.integer(k) else break
  s
}
do_limits <- function(z) do.call(rbind, lapply(unique(z$run), function(r) {
  t <- z[z$run == r, ]; data.frame(run = r, n = t$n[1], R2_no_gap = t$R2_0[1], limit = limit_of(t),
                                   informative = t$R2_0[1] >= R2_MIN) }))

txt <- "15_delta_q1_days_hours.R"
for (kind in KINDS) {
  S <- if (kind == "days") load_days() else load_hours(); img <- S$img; L <- S$L; G <- S$gaps
  for (f in FLAGS) img[[f]] <- img[[f]] == "True"
  stopifnot(all((rowSums(is.na(L[, as.character(unique(c(-rev(G), G)))])) == 0) == img$matched))
  img$high <- exp(L[, "0"]) > p90[img$station]
  M <- which(img$matched); out <- function(z, name) write.csv(z, file.path(tab, sprintf("dl_q1_%s_%s.csv", kind, name)), row.names = FALSE)
  cat("====", kind, "| images:", length(M), "| blocks:", length(unique(img$block14[M])), "| high:", sum(img$high[M]), "\n")

  # 1. main test
  rds <- file.path(tab, sprintf("dl_q1_%s_predictions.rds", kind)); old <- if (file.exists(rds)) readRDS(rds)
  # a finished main test is used again, so that an interrupted run can go on
  main <- if (identical(old$use, M) && identical(names(old$P), as.character(G))) old$P else runs(M, G, 10, 1000)
  saveRDS(list(use = M, P = main, station = img$station[M], image_date = img$image_date[M]),
          rds); tick("main test")
  PARTS <- unique(img$part)
  t1 <- rbind(assess(main, M, "whole Delta"),
              do.call(rbind, lapply(PARTS, function(q) assess(main, M, q, img$part[M] == q))))
  t1b <- rbind(assess(main, M, "high days", img$high[M]), assess(main, M, "normal days", !img$high[M]),
               do.call(rbind, lapply(unique(img$station[M]), function(s)
                 assess(main, M, paste("station", s), img$station[M] == s))))
  out(t1, "main"); out(t1b, "subsets"); print(t1, digits = 3, row.names = FALSE); tick("intervals")

  # 2. second results (100 trees, 4 repeats)
  base <- runs(M, G, 4, 100)
  sec <- list(assess(base, M, "whole Delta, small forests"))
  for (m in c("before", "after"))
    sec[[m]] <- assess(c(base["0"], runs(M, G[-1], 4, 100, mode = m)), M, paste("only", m, "the image"))
  sec$station <- assess(runs(M, G, 4, 100, fold = "station"), M, "unseen stations")
  if (kind == "days") {
    F10 <- which(img$matched & rowSums(is.na(L)) == 0)
    sec$long <- assess(runs(F10, c(0, 2, 5, 7, 10), 4, 100), F10, "gaps to 10 days")
  }
  t2 <- do.call(rbind, sec); out(t2, "second"); tick("second results")

  extra <- NULL
  if (kind == "hours") {
    o <- L[M, "0"]; W <- weights(img$block14[M]); one <- matrix(1, length(o), 1)
    # does a gap of 6 hours cost more than 24 hours?
    x1 <- do.call(rbind, lapply(c("single", "avg10"), function(e) {
      q <- quantile(rise(main[["6"]], main[["24"]], o, W, e), c(.025, .975))
      data.frame(question = "error with 6 h gap against 24 h gap, %", estimate = e,
                 value = rise(main[["6"]], main[["24"]], o, one, e), lo = q[[1]], hi = q[[2]]) }))
    # value at the image or daily mean as training value (same images)
    U <- which(img$matched & !is.na(img$daily_mean)); dm <- log(img$daily_mean)
    ten <- function(y) do.call(cbind, mclapply(1:10, function(r) cv(U, y, 1000, SEED + r), mc.cores = CORES, mc.preschedule = FALSE))
    Pi <- ten(L[, "0"]); Pd <- ten(dm)
    Wu <- weights(img$block14[U]); ou <- matrix(1, length(U), 1)
    x2 <- do.call(rbind, lapply(c("image", "daily"), function(target) {
      z <- if (target == "image") L[U, "0"] else dm[U]
      q <- quantile(rise(Pd, Pi, z, Wu, "single"), c(.025, .975))
      data.frame(question = paste("trained on daily mean against value at the image, % error, tested on", target),
                 estimate = "single", value = rise(Pd, Pi, z, ou, "single"), lo = q[[1]], hi = q[[2]]) }))
    x3 <- data.frame(question = c("R2, trained and tested on value at the image", "R2, trained and tested on daily mean"),
                     estimate = "single", value = c(mean(apply(Pi, 2, r2, L[U, "0"])), mean(apply(Pd, 2, r2, dm[U]))), lo = NA, hi = NA)
    extra <- rbind(x1, x2, x3); out(extra, "extra"); print(extra, digits = 3); tick("image value or daily mean")
  }

  # 3. robustness (100 trees, 4 repeats)
  drop <- c(setNames(lapply(unique(img$station), function(s) img$station != s), paste("without", unique(img$station))),
            setNames(lapply(2017:2026, function(y) img$year != y), paste("without", 2017:2026)),
            list(`without provisional` = !img$flag_provisional, `without above 98` = !img$flag_above98,
                 `without B11 above 0.05` = !img$flag_sand_b11, `without narrow channels` = !img$flag_narrow,
                 `without zero reflectance` = !img$flag_zero_refl))
  t3 <- do.call(rbind, lapply(names(drop), function(v) {
    f <- file.path(tab, sprintf("dl_q1_%s_part_%s.rds", kind, gsub("[^A-Za-z0-9]", "_", v)))   # saved one by one
    if (file.exists(f)) return(readRDS(f))
    U <- which(img$matched & drop[[v]]); z <- assess(runs(U, G, 4, 100), U, v); saveRDS(z, f); tick(v); z }))
  out(t3, "robustness"); tick("robustness")

  limits <- do_limits(rbind(t1, t1b, t2, t3)); out(limits, "limits")
  part_lim <- limits[limits$run %in% PARTS, ]
  txt <- c(txt, sprintf("---- %s ----", toupper(kind)), capture.output(print(t1, digits = 3, row.names = FALSE)),
           sprintf("Limit for the whole Delta: %d %s; smallest limit of the five parts: %d %s",
                   limits$limit[1], kind, min(part_lim$limit), kind),
           capture.output(print(limits, digits = 3, row.names = FALSE)),
           if (!is.null(extra)) capture.output(print(extra, digits = 3, row.names = FALSE)))
  writeLines(txt, file.path(tab, sprintf("dl_q1_summary_%s.txt", kind)))
}
cat(txt, sep = "\n")
