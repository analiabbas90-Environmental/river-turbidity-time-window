# =============================================================================
# 08_elbe_gap_log_scale.R
#
# Purpose : Missouri + Kansas study, end of Q1. Repeats the ELBE time-gap test
#           once with the design of 07_q1_time_gap.R, on the log scale and on
#           the normal scale, so that the limits of the rivers can be compared.
# Design  : mid-channel, 9/9 clear water pixels, a field value on all days
#           -5..+5, unseen years, random side, 10 repeats, 1000 trees,
#           14-day blocks with all stations together, 2,000 draws.
# Rule    : rise <= 10 % and upper 95 % limit < 20 %, for one field programme
#           (single) and for the average of 10 models (avg10).
# Input   : <data root>\elbe_saxony\data\processed\elbe_matchups_all_dt.csv
# Output  : outputs\tables\q1_elbe_scales.csv, q1_elbe_summary.txt
# Runtime : about 10 minutes with 4 cores
# =============================================================================
library(ranger)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river"); elbe <- Sys.getenv("ELBE_ROOT", "E:/More River Researchs/elbe_saxony")
tab <- file.path(root, "outputs", "tables"); dir.create(tab, recursive = TRUE, showWarnings = FALSE)
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; N_BOOT <- 2000; TREES <- 1000; REPS <- 10

a <- read.csv(file.path(elbe, "data", "processed", "elbe_matchups_all_dt.csv"))
istrue <- function(x) toupper(as.character(x)) %in% "TRUE"
a <- a[a$role == "mid" & istrue(a$q9) & complete.cases(a[, PRED]) & abs(a$dt) <= 5, ]
a$turb <- ifelse(istrue(a$flag_interim), NA, a$turb_TEF)
a$key <- paste(a$station, a$image_date)
img <- a[!duplicated(a$key), c("key", "station", "image_date", PRED)]
L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; b$turb[match(img$key, b$key)] })
colnames(L) <- -5:5
cat("Images:", nrow(img), "| same-day values:", sum(!is.na(L[, "0"])), "| lowest value:", min(L, na.rm = TRUE), "\n")
ok <- rowSums(is.na(L)) == 0; img <- img[ok, ]; L <- L[ok, ]
img$year <- as.integer(substr(img$image_date, 1, 4))
img$block <- as.integer(as.Date(img$image_date) - as.Date("2017-01-01")) %/% 14
cat("Matched images:", nrow(img), "| blocks:", length(unique(img$block)), "\n"); print(table(img$station))

X <- as.matrix(img[, PRED])
cv <- function(y, seed) {
  p <- numeric(length(y))
  for (v in unique(img$year)) {
    te <- img$year == v
    m <- ranger(x = X[!te, ], y = y[!te], num.trees = TREES, mtry = 3, min.node.size = 5, seed = seed)
    p[te] <- predict(m, X[te, , drop = FALSE])$predictions
  }
  p
}
b <- match(img$block, unique(img$block)); set.seed(SEED)
W <- replicate(N_BOOT, tabulate(sample.int(max(b), replace = TRUE), nbins = max(b))[b])
rise <- function(A, B, o, w) 100 * rowMeans(sqrt(crossprod(w, (A - o)^2) / crossprod(w, (B - o)^2)) - 1)
out <- NULL
for (scale in c("log", "normal")) {
  f <- if (scale == "log") log else identity; Y <- f(L); o <- Y[, "0"]
  P <- lapply(0:5, function(k) sapply(seq_len(REPS), function(r) {
    set.seed(SEED + r); plus <- runif(nrow(img)) < 0.5
    cv(ifelse(plus, Y[, as.character(k)], Y[, as.character(-k)]), SEED + r)
  }))
  r2 <- mean(apply(P[[1]], 2, function(p) 1 - sum((p - o)^2) / sum((o - mean(o))^2)))
  for (k in 1:5) for (est in c("single", "avg10")) {
    A <- P[[k + 1]]; B <- P[[1]]
    if (est == "avg10") { A <- cbind(rowMeans(A)); B <- cbind(rowMeans(B)) }
    q <- quantile(rise(A, B, o, W), c(.025, .975)); e <- rise(A, B, o, matrix(1, length(o), 1))
    out <- rbind(out, data.frame(scale, k, estimate = est, n = length(o), R2_same_day = r2,
                                 rise = e, lo = q[[1]], hi = q[[2]], pass = e <= 10 & q[[2]] < 20))
  }
}
write.csv(out, file.path(tab, "q1_elbe_scales.csv"), row.names = FALSE)
lim <- sapply(split(out, out$scale), function(t) { p <- tapply(t$pass, t$k, all); sum(cumprod(p)) })
txt <- c("08_elbe_gap_log_scale.R", capture.output(print(out, digits = 3, row.names = FALSE)),
         sprintf("Elbe limit in days: log scale %d, normal scale %d", lim[["log"]], lim[["normal"]]))
writeLines(txt, file.path(tab, "q1_elbe_summary.txt")); cat(txt, sep = "\n")
