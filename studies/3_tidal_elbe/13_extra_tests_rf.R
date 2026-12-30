# =============================================================================
# 13_extra_tests_rf.R   EXPLORATORY: random forests of the three extra tests
# Rules  : plan, written before this run. 1000 trees for the tidal Elbe as planned; 300 for the Delta to save time (reported as a difference).
# Input  : pairs\te_extra.csv, dl_extra.csv (12_extra_tests_data.py)
# Output : tables\te_extra_rf_<system>.csv (predictions, one column per version)
# Usage  : Rscript 13_extra_tests_rf.R tidal   (or delta)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("FOURTH_ROOT", "E:/More River Researchs/fourth_river"); a <- commandArgs(TRUE); sys <- if (length(a)) a[1] else "tidal"
NT <- if (sys == "tidal") 1000 else 300
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
TIDE <- c("tide_sin", "tide_cos", "tide_level", "tide_range")
d <- read.csv(file.path(root, "pairs", if (sys == "tidal") "te_extra.csv" else "dl_extra.csv"))
Y <- list(image = log(pmax(d$h0, 1)), hour = log(pmax(d$h1m, 1)), daily = log(pmax(d$daily_mean, 1)))
run <- function(y, vars, test) {
  X <- as.matrix(d[, vars]); g <- if (test == "year") paste(d$year) else paste(d$station, d$year); u <- unique(g); p <- rep(NA_real_, nrow(d))
  r <- mclapply(u, function(v) { te <- which(g == v); i <- te[1]
    tr <- d$year != d$year[i] & (test == "year" | d$station != d$station[i])
    predict(ranger(x = X[tr, ], y = y[tr], num.trees = NT, mtry = 3, min.node.size = 5, seed = 42, num.threads = 1),
            X[te, , drop = FALSE], num.threads = 1)$predictions }, mc.cores = CORES, mc.preschedule = FALSE)
  for (k in seq_along(u)) p[g == u[k]] <- r[[k]]
  stopifnot(!anyNA(p)); p
}
out <- d[, c("station", "part", "image_date", "year", "block14")]
for (l in names(Y)) { out[[paste0("y_", l)]] <- Y[[l]]
  for (t in c("both", "year")) out[[paste("rf", l, t, sep = "_")]] <- run(Y[[l]], PRED, t); cat(l, "done\n") }
if (sys == "tidal") for (l in names(Y)) for (t in c("both", "year")) out[[paste("rftide", l, t, sep = "_")]] <- run(Y[[l]], c(PRED, TIDE), t)
write.csv(out, file.path(root, "tables", paste0("te_extra_rf_", sys, ".csv")), row.names = FALSE); cat("finished\n")
