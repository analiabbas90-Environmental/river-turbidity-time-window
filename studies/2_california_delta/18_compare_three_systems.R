# =============================================================================
# 18_compare_three_systems.R
#
# Purpose : Why does the gap limit differ between the Elbe, Missouri + Kansas
#           and the California Delta? Exploratory (plan): for every
#           station, the error rise at a gap of 2 days is compared with the
#           change of the turbidity in 2 days (rank correlation).
# Method  : same design in all three systems: daily means, log scale, unseen
#           years, random side, 10 repeats, 1000 trees, matched images.
#           change2 = median |log(value 2 days away / value of the image day)|,
#           both sides, on the matched images (main measure of the plan).
#           Second measures: rms2 = root mean square of the same change (gives
#           more weight to rare large changes), and rms2 / error without a gap.
# Input   : outputs\tables\q1_main_subsets.csv, dl_q1_days_subsets.csv,
#           data\processed\mk_pairs_all_dt.csv, dl_pairs_all_dt.csv,
#           <data root>\elbe_saxony\data\processed\elbe_matchups_all_dt.csv
# Output  : outputs\tables\dl_compare_stations.csv, dl_compare_correlations.csv,
#           dl_compare_systems.csv
# Runtime : about 3 minutes with 4 cores
# =============================================================================
library(ranger)
root <- Sys.getenv("THIRD_ROOT", "E:/More River Researchs/third_river"); elbe <- Sys.getenv("ELBE_ROOT", "E:/More River Researchs/elbe_saxony")
tab <- file.path(root, "outputs", "tables"); pro <- file.path(root, "data", "processed")
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; KS <- 1:5
istrue <- function(x) toupper(as.character(x)) %in% "TRUE"

# label matrix of the matched images: columns -5..5, log scale
labels <- function(a, col) {
  a$key <- paste(a$station, a$image_date); img <- a[a$dt == 0, ]
  L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; log(b[[col]][match(img$key, b$key)]) })
  colnames(L) <- -5:5; ok <- rowSums(is.na(L)) == 0
  list(img = img[ok, ], L = L[ok, ])
}
change <- function(S, system) do.call(rbind, lapply(c("ALL", unique(S$img$station)), function(s) {
  i <- s == "ALL" | S$img$station == s
  do.call(rbind, lapply(KS, function(k) {
    z <- c(S$L[i, as.character(k)] - S$L[i, "0"], S$L[i, as.character(-k)] - S$L[i, "0"])
    data.frame(system, station = s, k, n = sum(i), median_fnu = exp(median(S$L[i, "0"])), sd_log = sd(S$L[i, "0"]),
               change = median(abs(z)), rms = sqrt(mean(z^2)))
  }))
}))
mk <- labels(read.csv(file.path(pro, "mk_pairs_all_dt.csv")), "turbidity")
dl <- labels(read.csv(file.path(pro, "dl_pairs_all_dt.csv")), "turbidity")
e <- read.csv(file.path(elbe, "data", "processed", "elbe_matchups_all_dt.csv"))
e <- e[e$role == "mid" & istrue(e$q9) & complete.cases(e[, PRED]) & abs(e$dt) <= 5, ]
e$turb <- ifelse(istrue(e$flag_interim), NA, e$turb_TEF); el <- labels(e, "turb")
ch <- rbind(change(el, "Elbe"), change(mk, "Missouri + Kansas"), change(dl, "Delta"))

# Elbe: error per station (the earlier Elbe run saved only the total)
X <- as.matrix(el$img[, PRED]); yr <- substr(el$img$image_date, 1, 4); o <- el$L[, "0"]
P <- lapply(0:5, function(k) sapply(1:10, function(r) {
  set.seed(SEED + r); plus <- runif(length(o)) < 0.5
  y <- ifelse(plus, el$L[, as.character(k)], el$L[, as.character(-k)]); p <- numeric(length(o))
  for (v in unique(yr)) { te <- yr == v
    m <- ranger(x = X[!te, ], y = y[!te], num.trees = 1000, mtry = 3, min.node.size = 5, seed = SEED + r)
    p[te] <- predict(m, X[te, , drop = FALSE])$predictions }
  p }))
er <- do.call(rbind, lapply(c("ALL", unique(el$img$station)), function(s) {
  i <- s == "ALL" | el$img$station == s; f <- function(p) sqrt(colMeans((p[i, ] - o[i])^2))
  do.call(rbind, lapply(KS, function(k) data.frame(system = "Elbe", station = s, k, RMSE0 = mean(f(P[[1]])),
                                                   rise = 100 * mean(f(P[[k + 1]]) / f(P[[1]]) - 1)))) }))
get <- function(files, system, all_name) {
  z <- do.call(rbind, lapply(files, function(f) read.csv(file.path(tab, f))[, c("run", "k", "estimate", "RMSE0", "rise")]))
  z <- z[z$estimate == "single" & (z$run == all_name | grepl("^station ", z$run)), ]
  data.frame(system, station = ifelse(z$run == all_name, "ALL", sub("^station ", "", z$run)), z[, c("k", "RMSE0", "rise")])
}
er <- rbind(er, get(c("q1_main.csv", "q1_main_subsets.csv"), "Missouri + Kansas", "both rivers"),
            get(c("dl_q1_days_main.csv", "dl_q1_days_subsets.csv"), "Delta", "whole Delta"))
z <- merge(ch, er); stopifnot(nrow(z) == nrow(ch))
z$rms_to_error <- z$rms / z$RMSE0
z <- z[order(z$system, z$station, z$k), ]
write.csv(z, file.path(tab, "dl_compare_stations.csv"), row.names = FALSE)
write.csv(z[z$station == "ALL", ], file.path(tab, "dl_compare_systems.csv"), row.names = FALSE)
s <- z[z$station != "ALL", ]
co <- do.call(rbind, lapply(KS, function(k) do.call(rbind, lapply(c("all stations", unique(s$system)), function(g) {
  q <- s[s$k == k & (g == "all stations" | s$system == g), ]
  do.call(rbind, lapply(c("change", "rms", "rms_to_error", "RMSE0", "median_fnu"), function(v) {
    ct <- suppressWarnings(cor.test(q$rise, q[[v]], method = "spearman"))
    data.frame(k, group = g, stations = nrow(q), measure = v, rho = ct$estimate, p = ct$p.value) })) }))))
write.csv(co, file.path(tab, "dl_compare_correlations.csv"), row.names = FALSE)
print(z[z$station == "ALL", ], digits = 3, row.names = FALSE); print(z[z$k == 2, ], digits = 3, row.names = FALSE)
print(co[co$k == 2, ], digits = 3, row.names = FALSE)
