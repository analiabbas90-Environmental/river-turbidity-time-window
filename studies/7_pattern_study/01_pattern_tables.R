# =============================================================================
# 01_pattern_tables.R
#
# Purpose : Pattern study over eight river systems. EXPLORATORY: the questions
#           were chosen after the results of the single rivers were known.
#           This script makes one common table and all numbers for the figures.
#           The figures are made by 02_pattern_figures.R.
# Systems : Vistula, Elbe in Saxony, Missouri + Kansas, California Delta,
#           tidal Elbe, Nakdong (13 stations, Gumi left out as in its plan),
#           Upper Colorado and Ohio basin (added 30 Dec 2026).
# New     : part "newtest" fits the gap rule on the first systems only and
#           tests it on the two added systems.
# Model   : random forest on log(turbidity), 20 Sentinel-2 predictors, mtry 3,
#           min.node.size 5 (same as in the single studies).
# Checks  : every pattern between stations is also calculated inside the rivers
#           and with one whole river left out.
# Input   : copies of the pair tables and result tables in <data root>\patterns\in\
#           Note: the Vistula field data belong to MPWiK. Do not publish.
# Output  : <data root>\patterns\out\*.csv
# Run     : Rscript 01_pattern_tables.R            (all parts)
#           Rscript 01_pattern_tables.R learn      (one part only)
# Parts   : base, transfer, rivers, learn, import, stations
# Runtime : about 15 minutes with 4 cores; on Windows (1 core) about 60 minutes (estimate)
# =============================================================================
library(ranger); library(parallel)
root <- Sys.getenv("PATTERN_ROOT", "E:/More River Researchs/patterns")
inp <- file.path(root, "in"); out <- file.path(root, "out"); dir.create(out, FALSE, TRUE)
CORES <- if (.Platform$OS.type == "windows") 1 else as.integer(Sys.getenv("N_CORES", detectCores()))
want <- commandArgs(TRUE); if (!length(want)) want <- c("base", "transfer", "rivers", "learn", "import", "stations")
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SYS <- c("Vistula","Elbe in Saxony","Missouri + Kansas","Delta","Tidal Elbe","Nakdong","Upper Colorado","Ohio basin")
SEED <- 42; N_BOOT <- 1000
istrue <- function(x) toupper(as.character(x)) %in% "TRUE"
rd <- function(f, ...) read.csv(file.path(inp, f), ...)
sv <- function(x, f) write.csv(x, file.path(out, f), row.names = FALSE)
rf <- function(x, y, trees, seed = SEED, ...) ranger(x = as.matrix(x), y = y, num.trees = trees, mtry = 3,
                                                     min.node.size = 5, seed = seed, num.threads = 1, ...)
pr <- function(m, x) predict(m, as.matrix(x), num.threads = 1)$predictions
rmse <- function(o, p) sqrt(mean((p - o)^2))
r2 <- function(o, p) 1 - sum((p - o)^2) / sum((o - mean(o))^2)

# ---- common table ------------------------------------------------------------
common <- function() {
  std <- function(d, system, unit = d$station, turb = d$turbidity)
    data.frame(system, station = d$station, unit, image_date = d$image_date,
               year = as.integer(substr(d$image_date, 1, 4)), month = as.integer(substr(d$image_date, 6, 7)),
               turbidity = turb, y = log(turb), sun_zenith = d$sun_zenith, d[, PRED])
  v <- rd("vistula_matchups_turbidity.csv", fileEncoding = "UTF-8-BOM"); names(v) <- sub("^B0", "B", names(v))
  v$station <- v$station_id_rule_preview; v$sun_zenith <- v$solar_zenith_angle
  u <- aggregate(cbind(la = latitude, lo = longitude) ~ station, v, mean)     # groups of stations closer than 1 km
  g <- cutree(hclust(dist(cbind(u$lo * 68.1, u$la * 111.2)), "single"), h = 1); names(g) <- u$station
  e <- rd("elbe_matchups_all_dt.csv")
  e <- e[e$role == "mid" & istrue(e$q9) & e$dt == 0 & !istrue(e$flag_interim) & !is.na(e$turb_TEF) & complete.cases(e[, PRED]), ]
  nk <- rd("nk_pairs_dt0.csv"); nk <- nk[istrue(nk$flag_main), ]
  d <- rbind(std(v, SYS[1], paste0("g", g[v$station])), std(e, SYS[2], turb = e$turb_TEF), std(rd("mk_pairs_dt0.csv"), SYS[3]),
             std(rd("dl_pairs_dt0.csv"), SYS[4]), std(rd("te_pairs_dt0.csv"), SYS[5]), std(nk, SYS[6]),
             std(rd("uc_pairs_dt0.csv"), SYS[7]), std(rd("oh_pairs_dt0.csv"), SYS[8]))
  d$block <- paste(d$year, (as.integer(format(as.Date(d$image_date), "%j")) - 1) %/% 14)
  stopifnot(!anyNA(d[, PRED]), all(is.finite(d$y))); d
}
d <- common(); d$system <- factor(d$system, SYS)

# ---- base: station and year both unseen, for every river ------------------------
if ("base" %in% want) {
  d$pred <- NA_real_
  old <- list("Missouri + Kansas" = "s6_predictions.csv", "Delta" = "dl_s6_predictions.csv",
              "Tidal Elbe" = "te_s2_predictions.csv", "Nakdong" = "nk_s2_predictions.csv",
              "Upper Colorado" = "uc_s2_predictions.csv", "Ohio basin" = "oh_s2_predictions.csv")
  for (s in names(old)) {                    # already calculated in the single studies (1000 trees)
    p <- rd(old[[s]]); i <- which(d$system == s); j <- match(paste(d$station, d$image_date)[i], paste(p$station, p$image_date))
    stopifnot(!anyNA(j), !anyDuplicated(j), max(abs(p$log_obs[j] - d$y[i])) < 1e-6); d$pred[i] <- p$pred_both[j]
  }
  for (s in SYS[1:2]) {                      # Vistula: stations within 1 km are left out together
    q <- which(d$system == s); id <- paste(d$unit, d$year)[q]
    f <- mclapply(unique(id), function(g) { te <- q[id == g]; tr <- q[d$unit[q] != d$unit[te[1]] & d$year[q] != d$year[te[1]]]
      pr(rf(d[tr, PRED], d$y[tr], 1000), d[te, PRED]) }, mc.cores = CORES)
    for (k in seq_along(f)) d$pred[q[id == unique(id)[k]]] <- f[[k]]
  }
  sv(d, "common_table_PRIVATE.csv")
  boot <- function(o, p, b) { ids <- split(seq_along(o), b); set.seed(SEED)
    quantile(replicate(N_BOOT, { i <- unlist(ids[sample.int(length(ids), replace = TRUE)]); r2(o[i], p[i]) }), c(.025, .975)) }
  t <- do.call(rbind, lapply(SYS, function(s) { z <- d[d$system == s, ]; b <- boot(z$y, z$pred, z$block)
    data.frame(system = s, stations = length(unique(z$station)), pairs = nrow(z), years = length(unique(z$year)), median = median(z$turbidity),
               p05 = quantile(z$turbidity, .05), p95 = quantile(z$turbidity, .95), max = max(z$turbidity), sd_log = sd(z$y),
               RMSE_log = rmse(z$y, z$pred), typical_error_pct = 100 * (exp(median(abs(z$pred - z$y))) - 1), R2 = r2(z$y, z$pred),
               R2_lo = b[1], R2_hi = b[2], rho = cor(z$y, z$pred, method = "spearman")) }))
  sv(t, "systems.csv"); print(t, digits = 3, row.names = FALSE)
  # confusion matrices: fixed classes and thirds of each river
  cf <- do.call(rbind, lapply(SYS, function(s) { z <- d[d$system == s, ]
    f <- function(kind, br, lab) { a <- cut(z$turbidity, br, lab); b <- cut(exp(z$pred), br, lab)
      data.frame(system = s, kind, setNames(as.data.frame(table(a, b)), c("observed", "predicted", "n"))) }
    rbind(f("fixed", c(0, 5, 15, 50, Inf), c("up to 5", "5-15", "15-50", "above 50")),
          f("thirds", c(0, quantile(z$turbidity, 1:2 / 3), Inf), c("low", "middle", "high"))) }))
  sv(cf, "confusion.csv")
  # season
  d$season <- c("Winter","Winter","Spring","Spring","Spring","Summer","Summer","Summer","Autumn","Autumn","Autumn","Winter")[d$month]
  se <- do.call(rbind, lapply(split(d, list(d$system, d$season), drop = TRUE), function(z)
    data.frame(system = z$system[1], season = z$season[1], n = nrow(z), RMSE_log = rmse(z$y, z$pred), bias = mean(z$pred - z$y), R2 = r2(z$y, z$pred))))
  sv(se, "season.csv")
  # mean spectrum per river and turbidity class
  cl <- cut(d$turbidity, c(0, 5, 15, 50, Inf), c("up to 5", "5-15", "15-50", "above 50")); B <- PRED[1:10]
  sp <- do.call(rbind, lapply(split(seq_len(nrow(d)), list(d$system, cl), drop = TRUE), function(i) if (length(i) >= 20)
    data.frame(system = d$system[i[1]], class = cl[i[1]], n = length(i), band = B, reflectance = sapply(B, function(b) median(d[i, b])))))
  sv(sp, "spectra.csv")
}

# ---- transfer: train on one river, test on another; and all other rivers together ---
if ("transfer" %in% want) {
  if (is.null(d$pred)) d <- transform(rd("../out/common_table_PRIVATE.csv"), system = factor(system, SYS))
  X <- as.matrix(d[, PRED]); score <- function(tr, s, p) { i <- d$system == s; o <- d$y[i]
    data.frame(train = tr, test = s, n = sum(i), R2 = r2(o, p), rho = cor(o, p, method = "spearman"), RMSE_log = rmse(o, p),
               bias = mean(p - o), R2_no_bias = r2(o, p - mean(p - o)), RMSE_own = rmse(o, d$pred[i]), sd_log = sd(o)) }
  one <- mclapply(c(SYS, paste("not", SYS)), function(tr) {
    i <- if (tr %in% SYS) d$system == tr else d$system != sub("not ", "", tr)
    w <- if (tr %in% SYS) NULL else as.numeric(1 / table(d$system)[as.character(d$system[i])])     # each river has the same weight
    m <- rf(X[i, ], d$y[i], 500, case.weights = w)
    if (tr %in% SYS) do.call(rbind, lapply(setdiff(SYS, tr), function(s) score(tr, s, pr(m, X[d$system == s, ]))))
    else { s <- sub("not ", "", tr); score("All other rivers", s, pr(m, X[d$system == s, ])) }
  }, mc.cores = CORES)
  t <- rbind(do.call(rbind, one), do.call(rbind, lapply(SYS, function(s) score(s, s, d$pred[d$system == s]))))
  t$error_ratio <- t$RMSE_log / t$RMSE_own; sv(t, "transfer.csv"); print(t, digits = 2, row.names = FALSE)
  # does the difference between two rivers explain the loss? exact test: all 40,320 orders of the eight systems
  Z <- scale(X[, 1:10]); C <- t(sapply(SYS, function(s) colMeans(Z[d$system == s, ]))); DS <- as.matrix(dist(C))
  M <- sapply(SYS, function(s) median(d$y[d$system == s])); DM <- abs(outer(M, M, "-"))
  L <- matrix(NA, length(SYS), length(SYS), dimnames = list(SYS, SYS)); for (k in seq_len(nrow(t))) if (t$train[k] %in% SYS && t$train[k] != t$test[k]) L[t$train[k], t$test[k]] <- log(t$error_ratio[k])
  off <- row(L) != col(L); perms <- function(v) if (length(v) == 1) list(v) else do.call(c, lapply(v, function(a) lapply(perms(setdiff(v, a)), function(z) c(a, z))))
  P <- perms(seq_along(SYS)); rl <- rank(L[off])
  ts <- do.call(rbind, lapply(list(spectrum = DS, turbidity = DM), function(D) { a <- cor(D[off], L[off], method = "spearman")
    RD <- D; RD[off] <- rank(D[off]); q <- vapply(P, function(v) cor(RD[v, v][off], rl), 0); data.frame(rho = a, p = mean(q >= a - 1e-12)) }))
  sv(cbind(distance = rownames(ts), ts), "transfer_distance_test.csv"); print(ts)
  k <- which(off, arr.ind = TRUE)
  sv(data.frame(train = SYS[k[, 1]], test = SYS[k[, 2]], d_spectrum = DS[off], d_turbidity = DM[off], log_loss = L[off]), "transfer_distance.csv")
}

# ---- rivers: how many other rivers help for a new river? all combinations ----------
if ("rivers" %in% want) {
  X <- as.matrix(d[, PRED]); PER <- 500; set.seed(SEED)
  DR <- 2; take <- lapply(1:DR, function(r) lapply(setNames(SYS, SYS), function(s) { i <- which(d$system == s); i[sample.int(length(i), min(PER, length(i)))] }))
  J <- do.call(c, lapply(SYS, function(s) { o <- setdiff(SYS, s); do.call(c, lapply(seq_along(o), function(k) lapply(combn(o, k, simplify = FALSE), function(q) list(s, q)))) }))
  t <- do.call(rbind, mclapply(J, function(j) do.call(rbind, lapply(1:DR, function(r) { i <- unlist(take[[r]][j[[2]]]); te <- d$system == j[[1]]
    p <- pr(rf(X[i, ], d$y[i], 100, SEED + r), X[te, ]); o <- d$y[te]
    data.frame(test = j[[1]], rivers = length(j[[2]]), train = paste(j[[2]], collapse = " | "), draw = r, R2 = r2(o, p), RMSE_log = rmse(o, p), rho = cor(o, p, method = "spearman")) })), mc.cores = CORES, mc.preschedule = TRUE))
  sv(t, "rivers_curve.csv"); print(aggregate(cbind(R2, RMSE_log, rho) ~ rivers + test, t, median), digits = 2)
}

# ---- learn: how many stations of the same river are needed? ------------------------
if ("learn" %in% want) {
  X <- as.matrix(d[, PRED]); PER <- 60; TOTAL <- 180; DRAWS <- 20
  jobs <- do.call(c, lapply(SYS, function(s) lapply(1:DRAWS, function(r) list(s, r))))
  t <- do.call(rbind, mclapply(jobs, function(j) { s <- j[[1]]; r <- j[[2]]; q <- which(d$system == s); n <- table(d$unit[q])
    U <- names(n)[n >= PER]; big <- names(n)[n >= TOTAL]; ms <- unique(c(intersect(c(1, 2, 3, 4, 5, 6, 8, 11, 15, 20), 1:(length(U) - 1)), length(U) - 1))
    do.call(rbind, lapply(ms, function(m) do.call(rbind, lapply(c("60 pairs per station", "180 pairs in total"), function(way) {
      se <- 0; ne <- 0; o <- numeric(0); sst <- 0; my <- mean(d$y[q])
      for (u in U) { set.seed(SEED + 1000 * r + 20 * m + match(u, U)); from <- setdiff(if (m <= 2 && way != "60 pairs per station") intersect(U, big) else U, u)
        if (length(from) < m) return(NULL); pick <- from[sample.int(length(from), m)]
        k <- if (way == "60 pairs per station") PER else ceiling(TOTAL / m)
        i <- unlist(lapply(pick, function(a) { z <- q[d$unit[q] == a]; z[sample.int(length(z), min(k, length(z)))] })); te <- q[d$unit[q] == u]
        p <- pr(rf(X[i, ], d$y[i], 200, SEED + r), X[te, , drop = FALSE]); se <- se + sum((p - d$y[te])^2); sst <- sst + sum((d$y[te] - my)^2); ne <- ne + length(te) }
      data.frame(system = s, draw = r, m, way, RMSE_log = sqrt(se / ne), R2 = 1 - se / sst) })))) }, mc.cores = CORES, mc.preschedule = FALSE))
  sv(t, "learning.csv"); print(aggregate(cbind(R2, RMSE_log) ~ m + system + way, t, median), digits = 3)
}

# ---- import: which predictors carry the signal in each river? ------------------------
if ("import" %in% want) {
  t <- do.call(rbind, mclapply(SYS, function(s) { z <- d[d$system == s, ]; m <- rf(z[, PRED], z$y, 500, importance = "permutation")
    data.frame(system = s, predictor = PRED, importance = pmax(m$variable.importance, 0) / max(m$variable.importance),
               rho = sapply(PRED, function(b) cor(z[[b]], z$y, method = "spearman"))) }, mc.cores = CORES))
  sv(t, "importance.csv")
}

# ---- stations: features and results of every station, and their correlations --------------
if ("stations" %in% want) {
  if (is.null(d$pred)) d <- transform(rd("../out/common_table_PRIVATE.csv"), system = factor(system, SYS))
  lab <- function(a) { a$key <- paste(a$station, a$image_date); g <- a[a$dt == 0, ]
    L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; b$y[match(g$key, b$key)] }); colnames(L) <- -5:5; ok <- rowSums(is.na(L)) == 0; list(s = g$station[ok], L = L[ok, ]) }
  chg <- function(q, s) do.call(rbind, lapply(unique(q$s), function(u) { i <- q$s == u
    f <- function(k, fun) fun(c(q$L[i, as.character(k)] - q$L[i, "0"], q$L[i, as.character(-k)] - q$L[i, "0"]))
    rms <- function(z) sqrt(mean(z^2)); med <- function(z) median(abs(z))
    data.frame(system = s, station = u, rms1 = f(1, rms), rms2 = f(2, rms), rms5 = f(5, rms), med2 = f(2, med), med5 = f(5, med)) }))
  small <- function(f, main = FALSE) { a <- rd(f); if (main) a <- a[istrue(a$flag_main), ]; data.frame(station = a$station, image_date = a$image_date, dt = a$dt, y = log(a$turbidity)) }
  e <- rd("elbe_matchups_all_dt.csv"); e <- e[e$role == "mid" & istrue(e$q9) & abs(e$dt) <= 5, ]; e <- data.frame(station = e$station, image_date = e$image_date, dt = e$dt, y = ifelse(istrue(e$flag_interim), NA, log(e$turb_TEF)))
  ch <- rbind(chg(lab(e), SYS[2]), chg(lab(small("mk_pairs_all_dt.csv")), SYS[3]), chg(lab(small("dl_pairs_all_dt.csv")), SYS[4]),
              chg(lab(small("te_pairs_all_dt.csv")), SYS[5]), chg(lab(small("nk_pairs_all_dt.csv", TRUE)), SYS[6]),
              chg(lab(small("uc_pairs_all_dt.csv")), SYS[7]), chg(lab(small("oh_pairs_all_dt.csv")), SYS[8]))
  gp <- function(f, s) { z <- rd(f); z <- z[z$estimate == "single" & grepl("^station ", z$run), ]; z$station <- sub("^station ", "", z$run)
    a <- z[z$k == 2, ]; b <- z[z$k == 5, ]; data.frame(system = s, station = a$station, err_gap0 = a$RMSE0, rise2 = a$rise, rise5 = b$rise[match(a$station, b$station)]) }
  z <- rd("dl_compare_stations.csv"); z <- z[z$system == "Elbe" & z$station != "ALL", ]; a <- z[z$k == 2, ]; b <- z[z$k == 5, ]
  gap <- rbind(data.frame(system = SYS[2], station = a$station, err_gap0 = a$RMSE0, rise2 = a$rise, rise5 = b$rise[match(a$station, b$station)]),
               gp("q1_main_subsets.csv", SYS[3]), gp("dl_q1_days_subsets.csv", SYS[4]), gp("te_q1_days_subsets.csv", SYS[5]), gp("nk_q1_days_subsets.csv", SYS[6]),
               gp("uc_q1_days_subsets.csv", SYS[7]), gp("oh_q1_days_subsets.csv", SYS[8]))
  w1 <- rd("tr_station_width.csv"); w2 <- rd("elbe_points_auto.csv"); w3 <- rd("te_image_points.csv"); w4 <- rd("nk_image_points.csv"); w5 <- rd("fr_image_points.csv"); wd <- rd("dl_pairs_dt0.csv"); wd <- unique(wd[, c("station", "width_m")])
  TEN <- c(Bunthaus_WGMN = "Bunthaus", Seemannshoeft_WGMN = "Seemannshoeft", Blankenese_WGMN = "Blankenese", LZ_hanskalbsand_oberflaeche = "D1_Hanskalbsand",
           LZ_juelsand_oberflaeche = "D2_Juelsand", FGG_Elbe_012 = "Grauerort", LZ_pagensand_nord_oberflaeche = "D3_Pagensand", LZ_rhinplate_nord_oberflaeche = "D4_Rhinplate")
  W <- rbind(data.frame(station = w1$station[w1$river != "Delta"], width = w1$width_approx_m[w1$river != "Delta"]), data.frame(station = wd$station, width = wd$width_m),
             data.frame(station = w2$station, width = w2$width_approx_m), data.frame(station = unname(TEN[w3$station]), width = 2 * w3$dist_land_m), data.frame(station = w4$station, width = 2 * w4$dist_land_m), data.frame(station = w5$station, width = w5$width_median_m))
  st <- do.call(rbind, lapply(split(d, paste(d$system, d$unit)), function(z) { if (nrow(z) < 30) return(NULL)
    data.frame(system = z$system[1], station = if (z$system[1] == "Vistula") names(sort(-table(z$station)))[1] else z$station[1], pairs = nrow(z),
      median = median(z$turbidity), log_median = median(z$y), sd_log = sd(z$y), peak = unname(quantile(z$y, .95) - median(z$y)), sun = mean(z$sun_zenith),
      zero_share = mean(apply(z[, PRED[1:10]], 1, min) <= 0), signal = cor(z$B4, z$y, method = "spearman"), red = median(z$B4), nir = median(z$B8A),
      RMSE_log = rmse(z$y, z$pred), R2 = r2(z$y, z$pred), rho = cor(z$y, z$pred, method = "spearman"), bias = mean(z$pred - z$y)) }))
  st <- merge(merge(st, ch, all.x = TRUE), gap, all.x = TRUE); st$width <- W$width[match(st$station, W$station)]
  st$log_width <- log(st$width); st$ratio2 <- st$rms2 / st$err_gap0; st$ratio5 <- st$rms5 / st$err_gap0
  print(table(st$system, is.na(st$rise2))); print(st$station[is.na(st$width) & st$system != "Vistula"]); sv(st, "stations.csv")
  # newtest: the gap rule fitted on the first systems, tested on the two systems added later
  nw <- do.call(rbind, lapply(c("rise2", "rise5"), function(y) { x <- if (y == "rise2") "ratio2" else "ratio5"; a <- st[!is.na(st[[y]]) & !st$system %in% SYS[7:8], ]; f <- lm(reformulate(x, y), a)
    do.call(rbind, lapply(SYS[7:8], function(s) { b <- st[st$system == s, ]; p <- predict(f, b)
      data.frame(target = y, system = s, stations = nrow(b), predicted = mean(p), observed = mean(b[[y]]), err_rule = rmse(b[[y]], p), err_mean = rmse(b[[y]], mean(a[[y]])),
                 rho = cor(p, b[[y]], method = "spearman")) })) }))
  sv(nw, "new_systems_test.csv"); print(nw, digits = 3, row.names = FALSE)
  # correlations: all stations, inside rivers, and with one whole river left out
  V <- c("log_median","sd_log","peak","rms2","med2","log_width","pairs","sun","zero_share","signal","RMSE_log","R2","rho","rise2","rise5")
  inrank <- function(a, s) { r <- ave(a, s, FUN = rank) / ave(a, s, FUN = length); r - ave(r, s) }      # rank inside the river, centred
  co <- do.call(rbind, combn(V, 2, simplify = FALSE, FUN = function(v) { z <- st[complete.cases(st[, v]), ]; s <- as.character(z$system); a <- z[[v[1]]]; b <- z[[v[2]]]
    cs <- function(i) cor(a[i], b[i], method = "spearman"); lo <- sapply(unique(s), function(u) cs(s != u)); ia <- inrank(a, s); ib <- inrank(b, s); w <- cor(ia, ib); set.seed(SEED)
    g <- split(seq_along(s), s); nul <- replicate(1999, { k <- ib; for (i in g) k[i] <- ib[i[sample.int(length(i))]]; cor(ia, k) })      # shuffled inside rivers
    data.frame(x = v[1], y = v[2], n = nrow(z), rivers = length(lo), rho = cs(TRUE), rho_min = min(lo), rho_max = max(lo), rho_inside = w, p_inside = (1 + sum(abs(nul) >= abs(w))) / 2000,
               same_sign_rivers = sum(sign(tapply(seq_along(s), s, function(i) cs(i))) == sign(cs(TRUE)), na.rm = TRUE)) }))
  co$q_inside <- p.adjust(co$p_inside, "BH"); sv(co, "station_correlations.csv")
  # can one simple feature predict a river that was left out?
  lr <- do.call(rbind, lapply(c("RMSE_log","R2","rise2","rise5"), function(y) do.call(rbind, lapply(setdiff(c(V[1:10], "ratio2", "ratio5"), y), function(x) {
    z <- st[!is.na(st[[y]]) & !is.na(st[[x]]), ]; p <- b <- numeric(nrow(z))
    for (s in unique(z$system)) { i <- z$system == s; tr <- z[!i, ]; f <- lm(reformulate(x, y), tr); p[i] <- predict(f, z[i, ]); b[i] <- mean(tr[[y]]) }
    data.frame(target = y, feature = x, stations = nrow(z), rivers = length(unique(z$system)), err_feature = rmse(z[[y]], p), err_mean = rmse(z[[y]], b), skill = 1 - sum((z[[y]] - p)^2) / sum((z[[y]] - b)^2)) }))))
  sv(lr, "leave_river_out.csv"); print(lr[order(lr$target, -lr$skill), ], digits = 2, row.names = FALSE)
}
cat("Finished:", want, "| pairs:", nrow(d), "| stations:", length(unique(paste(d$system, d$station))), "\n")
