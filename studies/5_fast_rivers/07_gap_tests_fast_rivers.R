# =============================================================================
# 07_gap_tests_fast_rivers.R
#
# Purpose : step 5 of protocol: models with a gap of 0-5 days. Run only
#           after the prediction was written in the protocol.
# Same as 06_gap_tests_nakdong.R (Nakdong): model, seeds, random side, repeats, blocks, rule.
# Different from 06_gap_tests_nakdong.R: one run per system, short years joined (year_group), no
#           code for hours, extra robustness runs (provisional values, narrow
#           stations, published medians for the Upper Colorado)
# Input   : pairs\<uc|oh>_pairs_all_dt.csv (04_build_pairs_fast_rivers.py), data\fr_field_daily.csv (03_field_daily_fast_rivers.py)
# Output  : tables\<uc|oh>_q1_days_*.csv, <uc|oh>_q1_summary_days.txt
# Usage   : Rscript 07_gap_tests_fast_rivers.R uc   (then oh)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("FAST_ROOT", "E:/More River Researchs/fast_rivers"); pre <- commandArgs(TRUE)[1]          # uc = Upper Colorado, oh = Ohio basin
stopifnot(pre %in% c("uc", "oh")); SYS <- c(uc = "whole Upper Colorado", oh = "whole Ohio basin")[[pre]]
tab  <- file.path(root, "tables")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
KINDS <- "days"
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
FLAGS <- c("matched", "flag_b11", "flag_zero_band", "flag_provisional", "flag_narrow")
daily <- read.csv(file.path(root, "data", "fr_field_daily.csv"), colClasses = c(site_no = "character"))
daily$turbidity <- pmax(daily$turbidity, 1); daily$site_no <- paste0("USGS_", daily$site_no)
daily$median_value <- ifelse(is.na(daily$published_median), daily$turbidity, pmax(daily$published_median, 1))
p90 <- tapply(daily$turbidity, daily$site_no, quantile, .9)

# ---- data: one row per image, label matrix L with one column per gap -------------
load_days <- function() {
  a <- read.csv(file.path(root, "pairs", paste0(pre, "_pairs_all_dt.csv")))
  img <- a[a$dt == 0, ]; where <- paste(daily$site_no, daily$date)
  get <- function(v) sapply(c(-10, -7, -5:5, 7, 10), function(k)
    log(v[match(paste(img$site_no, as.Date(img$image_date) + k), where)]))
  L <- get(daily$turbidity); LM <- get(daily$median_value); colnames(LM) <- c(-10, -7, -5:5, 7, 10)
  colnames(L) <- c(-10, -7, -5:5, 7, 10)
  list(img = img, L = L, LM = LM, gaps = 0:5)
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

txt <- "07_gap_tests_fast_rivers.R"
for (kind in KINDS) {
  S <- load_days(); img <- S$img; L <- S$L; G <- S$gaps
  for (f in FLAGS) img[[f]] <- img[[f]] == "True"
  stopifnot(all((rowSums(is.na(L[, as.character(unique(c(-rev(G), G)))])) == 0) == img$matched))
  img$year <- img$year_group
  img$high <- exp(L[, "0"]) > p90[img$site_no]
  M <- which(img$matched); out <- function(z, name) write.csv(z, file.path(tab, sprintf("%s_q1_%s_%s.csv", pre, kind, name)), row.names = FALSE)
  cat("====", kind, "| images:", length(M), "| blocks:", length(unique(img$block14[M])), "| high:", sum(img$high[M]), "\n")

  # 1. main test
  rds <- file.path(tab, sprintf("%s_q1_%s_predictions.rds", pre, kind)); old <- if (file.exists(rds)) readRDS(rds)
  # a finished main test is used again, so that an interrupted run can go on
  main <- if (identical(old$use, M) && identical(names(old$P), as.character(G))) old$P else runs(M, G, 10, 1000)
  saveRDS(list(use = M, P = main, station = img$station[M], image_date = img$image_date[M]),
          rds); tick("main test")
  PARTS <- unique(img$part)
  t1 <- rbind(assess(main, M, SYS),
              do.call(rbind, lapply(PARTS, function(q) assess(main, M, q, img$part[M] == q))))
  t1b <- rbind(assess(main, M, "high days", img$high[M]), assess(main, M, "normal days", !img$high[M]),
               do.call(rbind, lapply(unique(img$station[M]), function(s)
                 assess(main, M, paste("station", s), img$station[M] == s))))
  out(t1, "main"); out(t1b, "subsets"); print(t1, digits = 3, row.names = FALSE); tick("intervals")

  # 2. second results (100 trees, 4 repeats)
  base <- runs(M, G, 4, 100)
  sec <- list(assess(base, M, paste0(SYS, ", small forests")))
  for (m in c("before", "after"))
    sec[[m]] <- assess(c(base["0"], runs(M, G[-1], 4, 100, mode = m)), M, paste("only", m, "the image"))
  sec$station <- assess(runs(M, G, 4, 100, fold = "station"), M, "unseen stations")
  if (kind == "days") {
    F10 <- which(img$matched & rowSums(is.na(L)) == 0)
    sec$long <- assess(runs(F10, c(0, 2, 5, 7, 10), 4, 100), F10, "gaps to 10 days")
  }
  t2 <- do.call(rbind, sec); out(t2, "second"); tick("second results")

  # 3. robustness (100 trees, 4 repeats)
  drop <- c(setNames(lapply(unique(img$station[M]), function(s) img$station != s), paste("without", unique(img$station[M]))),
            setNames(lapply(unique(img$year[M]), function(y) img$year != y), paste("without", unique(img$year[M]))),
            list(`without B11 above 0.05` = !img$flag_b11, `without a zero band` = !img$flag_zero_band,
                 `without provisional` = !img$flag_provisional, `without narrow stations` = !img$flag_narrow))
  t3 <- do.call(rbind, lapply(names(drop), function(v) {
    f <- file.path(tab, sprintf("%s_q1_%s_part_%s.rds", pre, kind, gsub("[^A-Za-z0-9]", "_", v)))   # saved one by one
    if (file.exists(f)) return(readRDS(f))
    U <- which(img$matched & drop[[v]]); z <- assess(runs(U, G, 4, 100), U, v); saveRDS(z, f); tick(v); z }))
  if (pre == "uc") {                          # second run with the published daily medians
    keep_mean <- L; L <- S$LM; U <- which(img$matched & rowSums(is.na(L[, as.character(-5:5)])) == 0)
    t3 <- rbind(t3, assess(runs(U, G, 4, 100), U, "with published medians")); L <- keep_mean
  }
  out(t3, "robustness"); tick("robustness")

  limits <- do_limits(rbind(t1, t1b, t2, t3)); out(limits, "limits")
  part_lim <- limits[limits$run %in% PARTS, ]
  txt <- c(txt, sprintf("---- %s ----", toupper(kind)), capture.output(print(t1, digits = 3, row.names = FALSE)),
           sprintf("Limit for the %s: %d %s; smallest limit of the two parts: %d %s",
                   SYS, limits$limit[1], kind, min(part_lim$limit), kind),
           capture.output(print(limits, digits = 3, row.names = FALSE)),
           NULL)
  writeLines(txt, file.path(tab, sprintf("%s_q1_summary_%s.txt", pre, kind)))
}
cat(txt, sep = "\n")
