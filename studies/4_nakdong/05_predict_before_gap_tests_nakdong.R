# =============================================================================
# 05_predict_before_gap_tests_nakdong.R
#
# Purpose : Nakdong study, step 3: write the predicted error rise and the
#           predicted gap limit BEFORE any model with a gap is run.
# Method  : ratio = root mean square log change in k days (both sides, matched
#           images) / error of the model without a gap (unseen year, 10 repeats),
#           exactly as in 05_predict_before_gap_tests.R. Predicted rise = a + b * ratio with the
#           frozen numbers of plan.
# Input   : pairs\nk_pairs_all_dt.csv, data\prediction_line_frozen.csv
# Output  : tables\nk_prediction.csv, tables\nk_prediction_nogap.rds
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("NAKDONG_ROOT", "E:/More River Researchs/nakdong"); tab <- file.path(root, "tables")
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores(); SEED <- 42
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
line <- read.csv(file.path(root, "data", "prediction_line_frozen.csv"))
a <- read.csv(file.path(root, "pairs", "nk_pairs_all_dt.csv")); a <- a[a$matched == "True" & a$flag_main == "True", ]
img <- a[a$dt == 0, ]; key <- paste(img$station, img$image_date)
L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; log(b$turbidity[match(key, paste(b$station, b$image_date))]) })
colnames(L) <- -5:5; stopifnot(!anyNA(L)); X <- as.matrix(img[, PRED]); o <- L[, "0"]
P <- do.call(cbind, mclapply(1:10, function(r) { p <- numeric(length(o))
  for (v in unique(img$year)) { te <- img$year == v
    m <- ranger(x = X[!te, ], y = o[!te], num.trees = 1000, mtry = 3, min.node.size = 5, seed = SEED + r, num.threads = 1)
    p[te] <- predict(m, X[te, , drop = FALSE], num.threads = 1)$predictions }
  p }, mc.cores = CORES))
saveRDS(list(P = P, key = key), file.path(tab, "nk_prediction_nogap.rds"))
z <- do.call(rbind, lapply(c("ALL", unique(img$station)), function(s) { i <- s == "ALL" | img$station == s
  e <- mean(sqrt(colMeans((P[i, ] - o[i])^2))); r2 <- mean(1 - colSums((P[i, ] - o[i])^2) / sum((o[i] - mean(o[i]))^2))
  do.call(rbind, lapply(1:5, function(k) { q <- c(L[i, as.character(k)] - o[i], L[i, as.character(-k)] - o[i])
    rms <- sqrt(mean(q^2)); ab <- line[line$k == k, ]
    data.frame(station = s, k, n = sum(i), R2_no_gap = r2, RMSE0 = e, median_change = median(abs(q)), rms = rms,
               ratio = rms / e, predicted_rise = ab$a + ab$b * rms / e) })) }))
write.csv(z, file.path(tab, "nk_prediction.csv"), row.names = FALSE); print(z[z$station == "ALL" | z$k == 2, ], digits = 3, row.names = FALSE)
for (s in unique(z$station)) { t <- z[z$station == s, ]; f <- which(t$predicted_rise > 10)
  cat(s, "predicted limit:", if (length(f)) t$k[min(f)] - 1 else 5, "days\n") }
