# =============================================================================
# 07_q1_time_gap.R
#
# Purpose : Missouri + Kansas study, step S7, question Q1: is a gap of up to
#           2 days between field value and image acceptable at many stations?
# Design  : protocol. Training labels are taken k days from the image
#           (k = 0..5, random side, 10 repeats). Test = same-day value of a
#           year that the model has not seen. Same images for every k.
#           Target = log(turbidity). Rise = RMSE(k) / RMSE(0) - 1.
# Rule    : k passes if the rise is <= 10 % and the upper 95 % limit < 20 %.
#           Limit = largest k for which this k and all smaller k pass.
#           General only if it also passes on each river.
# Fixed before the run (change log of the protocol, 28 Dec 2026):
#   - k must pass for "single" (mean of the 10 separate rises = one field
#     programme) AND "avg10" (error of the mean prediction), as on the Elbe.
#   - Per river = model trained on both rivers, error counted on one river.
#     Training inside one river is a second result.
#   - High-turbidity day = above the 90 % value of the station's own daily means.
#   - Main runs: 1000 trees, 10 repeats. Second results and robustness runs:
#     100 trees, 4 repeats, always compared with a k = 0 model of the same size.
#   - 14-day blocks = column block14; 2,000 draws.
# Input   : data\processed\mk_pairs_all_dt.csv
#           data\processed\usgs_daily_turbidity_2017_2026.csv
# Output  : outputs\tables\q1_*.csv, q1_summary.txt, q1_predictions.rds
# Runtime : about 55 minutes with 4 cores
# =============================================================================
library(ranger)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river")
tab  <- file.path(root, "outputs", "tables")
dir.create(tab, recursive = TRUE, showWarnings = FALSE)
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12",
          "NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; N_BOOT <- 2000; LIM <- 10; LIM_UP <- 20
t0 <- Sys.time()
tick <- function(m) cat(sprintf("%6.1f min  %s\n", as.numeric(difftime(Sys.time(), t0, units = "mins")), m))

# ---- data: one row per image, label matrix L with columns dt = -10..+10 --------
a <- read.csv(file.path(root, "data", "processed", "mk_pairs_all_dt.csv"))
img <- a[a$dt == 0, ]
for (f in c("matched", "flag_provisional", "flag_sand_b11", "flag_above98")) img[[f]] <- img[[f]] == "True"
u <- read.csv(file.path(root, "data", "processed", "usgs_daily_turbidity_2017_2026.csv"),
              colClasses = c(site_no = "character"))
u$site_no <- sub("^USGS_", "", u$site_no); img$site <- sub("^USGS_", "", img$site_no)
stopifnot(all(img$site %in% u$site_no))
key <- paste(u$site_no, u$date); val <- log(u$turbidity_fnu_daily_mean)
DT <- c(-10, -7, -5:5, 7, 10)
L <- sapply(DT, function(k) val[match(paste(img$site, as.Date(img$image_date) + k), key)])
colnames(L) <- DT
stopifnot(isTRUE(all.equal(unname(L[, "0"]), img$log_turbidity)),
          all((rowSums(is.na(L[, as.character(-5:5)])) == 0) == img$matched))
p90 <- tapply(u$turbidity_fnu_daily_mean, u$site_no, quantile, .9)
img$high <- img$turbidity > p90[img$site]
cat("Matched images:", sum(img$matched), "| blocks:", length(unique(img$block14[img$matched])),
    "| high days:", sum(img$high & img$matched), "\n")

# ---- helpers -------------------------------------------------------------------
# predictions for the rows `use`; fold = column that is left out
cv <- function(use, lab, trees, seed, fold = "year") {
  X <- as.matrix(img[use, PRED]); y <- lab[use]; g <- img[[fold]][use]
  p <- rep(NA_real_, length(use))
  for (v in unique(g)) {
    te <- g == v
    m <- ranger(x = X[!te, ], y = y[!te], num.trees = trees, mtry = 3, min.node.size = 5, seed = seed)
    p[te] <- predict(m, X[te, , drop = FALSE])$predictions
  }
  p
}
side <- function(r) { set.seed(SEED + r); runif(nrow(img)) < 0.5 }
label <- function(k, r, mode = "random") {
  plus <- switch(mode, random = side(r), after = rep(TRUE, nrow(img)), before = rep(FALSE, nrow(img)))
  ifelse(plus, L[, as.character(k)], L[, as.character(-k)])
}
runs <- function(use, ks, reps, trees, fold = "year", mode = "random")
  setNames(lapply(ks, function(k) sapply(seq_len(reps), function(r)
    cv(use, label(k, r, mode), trees, SEED + r, fold))), ks)
# rise in percent; w = weights (rows = images, columns = draws)
rise <- function(Pk, P0, o, w, est) {
  if (est == "avg10") { Pk <- cbind(rowMeans(Pk)); P0 <- cbind(rowMeans(P0)) }
  100 * rowMeans(sqrt(crossprod(w, (Pk - o)^2) / crossprod(w, (P0 - o)^2)) - 1)
}
weights <- function(block) {
  b <- match(block, unique(block)); n <- max(b); set.seed(SEED)
  replicate(N_BOOT, tabulate(sample.int(n, replace = TRUE), nbins = n)[b])
}
assess <- function(P, use, run, sel = rep(TRUE, length(use))) {
  o <- img$log_turbidity[use][sel]; W <- weights(img$block14[use][sel]); one <- matrix(1, length(o), 1)
  do.call(rbind, lapply(setdiff(names(P), "0"), function(k) do.call(rbind, lapply(c("single", "avg10"), function(est) {
    A <- P[[k]][sel, , drop = FALSE]; B <- P[["0"]][sel, , drop = FALSE]
    q <- quantile(rise(A, B, o, W, est), c(.025, .975), na.rm = TRUE)
    e <- rise(A, B, o, one, est)
    data.frame(run = run, n = length(o), k = as.integer(k), estimate = est,
               RMSE0 = mean(sqrt(colMeans((B - o)^2))), RMSEk = mean(sqrt(colMeans((A - o)^2))),
               rise = e, lo = q[[1]], hi = q[[2]], pass = e <= LIM & q[[2]] < LIM_UP)
  }))))
}
limit_of <- function(t) {                    # both estimates must pass
  ok <- tapply(t$pass, t$k, all); s <- 0
  if (!"1" %in% names(ok)) return(NA)      # the run with gaps to 10 days has no k = 1
  for (k in names(ok)) if (ok[[k]]) s <- as.integer(k) else break
  s
}

# ---- 1. main test --------------------------------------------------------------
M <- which(img$matched)
main <- runs(M, 0:5, 10, 1000)
saveRDS(list(use = M, P = main), file.path(tab, "q1_predictions.rds")); tick("main test")
riv <- img$river[M]; hi <- img$high[M]
t1 <- rbind(assess(main, M, "both rivers"),
            assess(main, M, "Missouri", riv == "Missouri"),
            assess(main, M, "Kansas", riv == "Kansas"))
t1b <- rbind(assess(main, M, "high days", hi), assess(main, M, "normal days", !hi),
             do.call(rbind, lapply(unique(img$station[M]), function(s)
               assess(main, M, paste("station", s), img$station[M] == s))))
write.csv(t1, file.path(tab, "q1_main.csv"), row.names = FALSE)
write.csv(t1b, file.path(tab, "q1_main_subsets.csv"), row.names = FALSE)
print(t1, digits = 3, row.names = FALSE)
lim <- sapply(unique(t1$run), function(r) limit_of(t1[t1$run == r, ]))

# ---- 2. second results (100 trees, 4 repeats) ----------------------------------
base <- runs(M, 0:5, 4, 100); tick("same test, small forests")
sec <- list(assess(base, M, "both rivers, small forests"))
for (m in c("before", "after")) {
  P <- c(base["0"], runs(M, 1:5, 4, 100, mode = m)); sec[[m]] <- assess(P, M, paste("only", m, "the image"))
}
tick("before / after")
sec$station <- assess(runs(M, 0:5, 4, 100, fold = "station"), M, "unseen stations"); tick("unseen stations")
for (r in c("Missouri", "Kansas")) {
  U <- M[img$river[M] == r]
  sec[[r]] <- assess(runs(U, 0:5, 4, 100), U, paste("trained only on", r))
}
F10 <- which(img$matched & rowSums(is.na(L)) == 0)
sec$long <- assess(runs(F10, c(0, 2, 5, 7, 10), 4, 100), F10, "gaps to 10 days"); tick("own river, long gaps")
t2 <- do.call(rbind, sec)
write.csv(t2, file.path(tab, "q1_second_results.csv"), row.names = FALSE)
print(t2, digits = 3, row.names = FALSE)

# ---- 3. robustness ---------------------------------------------------------------
drop <- c(setNames(lapply(unique(img$station), function(s) img$station != s), paste("without", unique(img$station))),
          setNames(lapply(2017:2026, function(y) img$year != y), paste("without", 2017:2026)),
          list(`without provisional` = !img$flag_provisional, `without above 98` = !img$flag_above98,
               `without possible sand` = !img$flag_sand_b11))
t3 <- do.call(rbind, lapply(names(drop), function(v) {
  U <- which(img$matched & drop[[v]]); z <- assess(runs(U, 0:5, 4, 100), U, v); tick(v); z
}))
write.csv(t3, file.path(tab, "q1_robustness.csv"), row.names = FALSE)

all <- rbind(t1, t1b, t2, t3)
limits <- data.frame(limit_days = sapply(unique(all$run), function(r) limit_of(all[all$run == r, ])))
write.csv(limits, file.path(tab, "q1_limits.csv"))
txt <- c("07_q1_time_gap.R", capture.output(print(t1, digits = 3, row.names = FALSE)),
         sprintf("Limit (days): both rivers %d, Missouri %d, Kansas %d", lim[1], lim[2], lim[3]),
         sprintf("General limit by the protocol rule: %d days", min(lim)),
         "Limits of every run:", capture.output(print(limits)))
writeLines(txt, file.path(tab, "q1_summary.txt")); cat(txt, sep = "\n")
