# =============================================================================
# 10_stations_or_dates_fast_rivers.R
#
# Purpose : second result (descriptive) of protocol: with 200 pairs in
#           total, are more stations or more dates better?
# Same as 09_stations_or_dates_nakdong.R (Nakdong): draws, seeds, measure.
# Different from 09_stations_or_dates_nakdong.R: one run per system; 1, 2, 3 or 5 other stations (6 exist);
#           with 1 station, only stations with at least 200 pairs are drawn
# Input   : pairs\<uc|oh>_pairs_dt0.csv, tables\<uc|oh>_s2_predictions.csv
# Output  : tables\<uc|oh>_q3_stations.csv, <uc|oh>_q3_draws.csv
# Usage   : Rscript 10_stations_or_dates_fast_rivers.R uc   (then oh)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("FAST_ROOT", "E:/More River Researchs/fast_rivers"); pre <- commandArgs(TRUE)[1]          # uc = Upper Colorado, oh = Ohio basin
stopifnot(pre %in% c("uc", "oh"))
tab <- file.path(root, "tables")
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
TOTAL <- 200; DRAWS <- 100; SEED <- 42
d <- read.csv(file.path(root, "pairs", paste0(pre, "_pairs_dt0.csv")))
s6 <- read.csv(file.path(tab, paste0(pre, "_s2_predictions.csv"))); stopifnot(all(d$image_date == s6$image_date))
o <- d$log_turbidity; X <- as.matrix(d[, PRED]); n <- table(d$station); STN <- names(n); BIG <- STN[n >= TOTAL]
reg <- (s6$pred_station - o)^2
G <- data.frame(pool = "all", m = c(1, 2, 3, 5))
one <- function(r) do.call(rbind, lapply(seq_len(nrow(G)), function(g) {
  m <- G$m[g]; se <- 0
  for (s in STN) {
    set.seed(SEED + 1000 * r + 30 * g + match(s, STN))
    from <- setdiff(if (G$pool[g] == "large" || m == 1) BIG else STN, s)
    pick <- from[sample.int(length(from), m)]
    k <- rep(TOTAL %/% m, m); k[seq_len(TOTAL %% m)] <- k[seq_len(TOTAL %% m)] + 1
    tr <- unlist(lapply(seq_len(m), function(j) { i <- which(d$station == pick[j]); i[sample.int(length(i), k[j])] }))
    te <- d$station == s
    f <- ranger(x = X[tr, ], y = o[tr], num.trees = 500, mtry = 3, min.node.size = 5, seed = SEED + r, num.threads = 1)
    se <- se + sum((predict(f, X[te, ], num.threads = 1)$predictions - o[te])^2)
  }
  data.frame(draw = r, G[g, ], ratio = sqrt(se / sum(reg)))
}))
z <- do.call(rbind, mclapply(seq_len(DRAWS), one, mc.cores = CORES))
write.csv(z, file.path(tab, paste0(pre, "_q3_draws.csv")), row.names = FALSE)
a <- do.call(rbind, lapply(split(z, list(z$pool, z$m), drop = TRUE), function(q)
  data.frame(q[1, c("pool", "m")], pairs_per_station = TOTAL / q$m[1], median_ratio = median(q$ratio),
             q05 = quantile(q$ratio, .05)[[1]], q95 = quantile(q$ratio, .95)[[1]])))
a <- a[order(a$pool, a$m), ]; write.csv(a, file.path(tab, paste0(pre, "_q3_stations.csv")), row.names = FALSE)
print(a, digits = 3, row.names = FALSE)
