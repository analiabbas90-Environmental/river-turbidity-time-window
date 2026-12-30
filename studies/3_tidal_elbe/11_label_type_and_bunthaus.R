# =============================================================================
# 11_label_type_and_bunthaus.R   EXPLORATORY (asked after the results)
#
# Purpose : why is the tidal Elbe model weak? (1) daily mean against value at the
#           image as label, same images and same tests; (2) with and without Bunthaus.
# Input   : pairs\te_pairs_hours.csv       Output: tables\te_weakness.csv
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("FOURTH_ROOT", "E:/More River Researchs/fourth_river"); SEED <- 42
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
d <- read.csv(file.path(root, "pairs", "te_pairs_hours.csv")); d <- d[!is.na(d$h0) & !is.na(d$daily_mean), ]
X <- as.matrix(d[, PRED]); Y <- list(daily = log(d$daily_mean), image = log(d$h0)); B <- d$station == "Bunthaus"
pred <- function(y, test, keep) {                       # keep = rows allowed in the training set
  g <- if (test == "year") paste(d$year) else paste(d$station, d$year); p <- rep(NA_real_, nrow(d))
  r <- mclapply(unique(g), function(v) { te <- which(g == v)
    tr <- if (test == "year") keep & d$year != d$year[te[1]] else keep & d$year != d$year[te[1]] & d$station != d$station[te[1]]
    predict(ranger(x = X[tr, ], y = y[tr], num.trees = 300, mtry = 3, min.node.size = 5, seed = SEED, num.threads = 1),
            X[te, , drop = FALSE], num.threads = 1)$predictions }, mc.cores = CORES, mc.preschedule = FALSE)
  for (i in seq_along(r)) p[g == unique(g)[i]] <- r[[i]]; p
}
row <- function(p, y, sel) { e <- p[sel] - y[sel]; data.frame(n = sum(sel), R2 = 1 - sum(e^2) / sum((y[sel] - mean(y[sel]))^2),
  RMSE = sqrt(mean(e^2)), rho = cor(p[sel], y[sel], method = "spearman")) }
all <- rep(TRUE, nrow(d)); out <- NULL
for (lab in names(Y)) for (test in c("year", "station and year")) {
  y <- Y[[lab]]; p1 <- pred(y, test, all); p2 <- pred(y, test, !B)
  out <- rbind(out, cbind(label = lab, unseen = test, trained = "all 8", tested = "all 8", row(p1, y, all)),
    cbind(label = lab, unseen = test, trained = "all 8", tested = "7, no Bunthaus", row(p1, y, !B)),
    cbind(label = lab, unseen = test, trained = "7, no Bunthaus", tested = "7, no Bunthaus", row(p2, y, !B)))
  cat(lab, test, "| Bunthaus share of squared error:", round(sum((p1 - y)[B]^2) / sum((p1 - y)^2), 3),
      "| share of pairs:", round(mean(B), 3), "| bias:", round(mean((p1 - y)[B]), 2), "\n")
}
write.csv(out, file.path(root, "tables", "te_weakness.csv"), row.names = FALSE); print(out, digits = 3, row.names = FALSE)
