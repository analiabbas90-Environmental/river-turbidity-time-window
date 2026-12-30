# =============================================================================
# 17_delta_q3_stations_or_dates.R
#
# Purpose : California Delta study, step S9, question Q3 (descriptive, no pass
#           limit): with 200 pairs in total, is it better to use more stations
#           or more dates per station? Repeats Appendix B of the thesis.
# Design  : plan. For each target station, 100 draws of 1, 2, 4, 8, 11
#           or 20 other stations; 200 pairs shared equally; test on all pairs of
#           the target station. Measure = error of the 21 stations together
#           divided by the regional error (all pairs of the other 20 stations).
#           Pool "all"  : every other station (with 1 station: only >= 200 pairs)
#           Pool "large": only stations with >= 200 pairs (1, 2, 4, 8, 11)
# Same as 10_q3_stations_or_dates.R (Missouri + Kansas), with 20 stations as one more step.
# Input   : data\processed\dl_pairs_dt0.csv, outputs\tables\dl_s6_predictions.csv
# Output  : outputs\tables\dl_q3_stations.csv, dl_q3_draws.csv
# Runtime : about 15 minutes with 4 cores
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river"); tab <- file.path(root, "outputs", "tables")
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
TOTAL <- 200; DRAWS <- 100; SEED <- 42
d <- read.csv(file.path(root, "data", "processed", "dl_pairs_dt0.csv"))
s6 <- read.csv(file.path(tab, "dl_s6_predictions.csv")); stopifnot(all(d$image_date == s6$image_date))
o <- d$log_turbidity; X <- as.matrix(d[, PRED]); n <- table(d$station); STN <- names(n); BIG <- STN[n >= TOTAL]
reg <- (s6$pred_station - o)^2
G <- rbind(data.frame(pool = "all", m = c(1, 2, 4, 8, 11, 20)), data.frame(pool = "large", m = c(1, 2, 4, 8, 11)))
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
write.csv(z, file.path(tab, "dl_q3_draws.csv"), row.names = FALSE)
a <- do.call(rbind, lapply(split(z, list(z$pool, z$m), drop = TRUE), function(q)
  data.frame(q[1, c("pool", "m")], pairs_per_station = TOTAL / q$m[1], median_ratio = median(q$ratio),
             q05 = quantile(q$ratio, .05)[[1]], q95 = quantile(q$ratio, .95)[[1]])))
a <- a[order(a$pool, a$m), ]; write.csv(a, file.path(tab, "dl_q3_stations.csv"), row.names = FALSE)
print(a, digits = 3, row.names = FALSE)
