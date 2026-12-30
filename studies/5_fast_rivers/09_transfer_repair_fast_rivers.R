# =============================================================================
# 09_transfer_repair_fast_rivers.R
#
# Purpose : second result of protocol: do the old models work here without
#           change, and how many local pairs are needed?
# Same as 08_transfer_repair_nakdong.R (Nakdong): rules, seeds, draws, three ways of repair.
#           Vistula + Elbe ("joint") decides. 12 draws for the large old data sets.
# Different from 08_transfer_repair_nakdong.R: one run per system; the Nakdong is one more old model;
#           the regional model = the other 5 stations; short years joined
# Input   : pairs\<uc|oh>_pairs_dt0.csv, tables\<uc|oh>_s2_predictions.csv, and the pairs of the
#           earlier studies (<data root>\third_river, <data root>\elbe_saxony, <data root>\fourth_river, <data root>\nakdong)
# Output  : tables\<uc|oh>_q2_*.csv, <uc|oh>_q2_summary.txt
# Usage   : Rscript 09_transfer_repair_fast_rivers.R uc   (then oh)
# =============================================================================
library(ranger); library(randomForest); library(parallel)
root <- Sys.getenv("FAST_ROOT", "E:/More River Researchs/fast_rivers"); pre <- commandArgs(TRUE)[1]          # uc = Upper Colorado, oh = Ohio basin
stopifnot(pre %in% c("uc", "oh"))
third <- Sys.getenv("THIRD_DATA", "E:/More River Researchs/third_river/data/processed"); elbe <- Sys.getenv("ELBE_ROOT", "E:/More River Researchs/elbe_saxony")
nakd <- Sys.getenv("NAKDONG_PAIRS", "E:/More River Researchs/nakdong/pairs"); tide <- Sys.getenv("TIDAL_PAIRS", "E:/More River Researchs/fourth_river/pairs")
tab <- file.path(root, "tables")
CORES <- if (.Platform$OS.type == "windows") 1 else detectCores()
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; NS <- c(5, 10, 20, 50, 100); DRAWS <- 100; TREES <- 100; N_BOOT <- 2000; FACTOR <- 1.2
istrue <- function(x) toupper(as.character(x)) %in% "TRUE"

# ---- data ------------------------------------------------------------------------
d <- read.csv(file.path(root, "pairs", paste0(pre, "_pairs_dt0.csv")))
d$year <- d$year_group
s6 <- read.csv(file.path(tab, paste0(pre, "_s2_predictions.csv")))
stopifnot(all(d$station == s6$station), all(d$image_date == s6$image_date))
o <- d$log_turbidity; X <- as.matrix(d[, PRED]); low <- d$turbidity <= 98
v <- read.csv(file.path(elbe, "data", "vistula", "vistula_matchups_turbidity.csv"), fileEncoding = "UTF-8-BOM")
names(v) <- sub("^B0", "B", names(v))
e <- read.csv(file.path(elbe, "data", "processed", "elbe_matchups_all_dt.csv"))
e <- e[e$role == "mid" & istrue(e$q9) & e$dt == 0 & !istrue(e$flag_interim) & !is.na(e$turb_TEF) &
         complete.cases(e[, PRED]), ]
OLD <- list(Vistula = data.frame(v[, PRED], y = v$turbidity), Elbe = data.frame(e[, PRED], y = e$turb_TEF))
OLD$joint <- rbind(OLD$Vistula, OLD$Elbe)
mk <- read.csv(file.path(third, "mk_pairs_dt0.csv")); dl <- read.csv(file.path(third, "dl_pairs_dt0.csv"))
OLD$MK <- data.frame(mk[, PRED], y = mk$turbidity); OLD$Delta <- data.frame(dl[, PRED], y = dl$turbidity)
tt <- read.csv(file.path(tide, "te_pairs_dt0.csv")); OLD$TidalElbe <- data.frame(tt[, PRED], y = tt$turbidity)
nn <- read.csv(file.path(nakd, "nk_pairs_dt0.csv")); nn <- nn[istrue(nn$flag_main), ]; OLD$Nakdong <- data.frame(nn[, PRED], y = nn$turbidity)
OLD$allold <- rbind(OLD$joint, OLD$MK, OLD$Delta, OLD$TidalElbe, OLD$Nakdong)
LOGT <- BIG <- c("MK", "Delta", "TidalElbe", "Nakdong", "allold"); DRAWS_BIG <- 12                                     # models with log target
cat("Training rows:", sapply(OLD, nrow), "| highest value:", sapply(OLD, function(z) max(z$y)),
    "| lowest value:", sapply(OLD, function(z) min(z$y)), "\n")
stopifnot(all(OLD$joint$y > 0))

# ---- A. unchanged models ------------------------------------------------------------
fA <- file.path(tab, paste0(pre, "_q2_old_predictions.rds"))          # saved, so that an interrupted run can go on
A <- if (file.exists(fA)) readRDS(fA) else sapply(names(OLD), function(nm) {
  z <- OLD[[nm]]; if (nm %in% LOGT) z$y <- log(z$y)
  set.seed(SEED)
  if (nrow(z) == 1423) cat("Vistula model check: ")
  m <- randomForest(x = z[, PRED],
                    y = z$y, ntree = 1000, mtry = 3, importance = TRUE)
  cat(sprintf("OOB R2 %.3f (only to identify the model)\n", 1 - tail(m$mse, 1) / var(z$y)))
  p <- predict(m, d[, PRED]); if (nm %in% LOGT) p else log(p)
}, simplify = FALSE)
saveRDS(A, fA)
rmse <- function(p, i = TRUE) sqrt(mean((p[i] - o[i])^2))
regional <- s6$pred_station; strict <- s6$pred_both
blocks <- split(seq_along(o), d$block14)
partA <- do.call(rbind, lapply(names(A), function(m) do.call(rbind, lapply(c("all", "up to 98"), function(g) {
  i <- if (g == "all") rep(TRUE, length(o)) else low; p <- A[[m]]
  set.seed(SEED)
  b <- replicate(N_BOOT, { j <- unlist(blocks[sample.int(length(blocks), replace = TRUE)], use.names = FALSE)
    j <- j[i[j]]; sqrt(sum((p[j] - o[j])^2) / sum((regional[j] - o[j])^2)) })
  rho <- cor(p[i], o[i], method = "spearman"); r <- rmse(p, i) / rmse(regional, i)
  data.frame(model = m, pairs = g, n = sum(i), rho = rho, RMSE_log = rmse(p, i),
             R2_log = 1 - rmse(p, i)^2 / mean((o[i] - mean(o[i]))^2), bias_log = mean(p[i] - o[i]),
             RMSE_FNU = sqrt(mean((exp(p[i]) - d$turbidity[i])^2)),
             regional_RMSE = rmse(regional, i), ratio = r, ratio_lo = quantile(b, .025)[[1]],
             ratio_hi = quantile(b, .975)[[1]], ratio_strict = rmse(p, i) / rmse(strict, i),
             usable = rho >= .5 & r <= FACTOR)
}))))
write.csv(partA, file.path(tab, paste0(pre, "_q2_unchanged.csv")), row.names = FALSE); print(partA, digits = 3, row.names = FALSE)
st <- do.call(rbind, lapply(names(A), function(m) do.call(rbind, lapply(unique(d$station), function(s) {
  i <- d$station == s
  data.frame(model = m, station = s, rho = cor(A[[m]][i], o[i], method = "spearman"), RMSE_log = rmse(A[[m]], i),
             bias_log = mean(A[[m]][i] - o[i]), ratio = rmse(A[[m]], i) / rmse(regional, i))
}))))
write.csv(st, file.path(tab, paste0(pre, "_q2_unchanged_stations.csv")), row.names = FALSE)

# ---- B. repair -----------------------------------------------------------------------
STN <- unique(d$station)
rf <- function(x, y, seed, new) predict(ranger(x = x, y = y, num.trees = TREES, mtry = 3, min.node.size = 5,
        seed = seed, num.threads = 1), new, num.threads = 1)$predictions
one_draw <- function(r) {
  res <- list()
  for (s in STN) {
    yrs <- sort(unique(d$year[d$station == s]))
    y <- yrs[(r - 1) %% length(yrs) + 1]
    te <- which(d$station == s & d$year == y); pool <- which(d$station == s & d$year != y)
    set.seed(SEED + 1000 * r + match(s, STN)); ord <- pool[sample.int(length(pool))]
    base <- data.frame(draw = r, station = s, id = te)
    for (n in NS) {
      loc <- ord[seq_len(min(n, length(ord)))]
      add <- function(way, start, p) res[[length(res) + 1]] <<- cbind(base, n, way, start, se = (p - o[te])^2)
      add("local", "none", rf(X[loc, , drop = FALSE], o[loc], SEED + r, X[te, , drop = FALSE]))
      for (m in names(OLD)) {
        f <- lm.fit(cbind(1, A[[m]][loc]), o[loc])$coefficients; f[is.na(f)] <- 0
        add("line", m, f[1] + f[2] * A[[m]][te])
        if (m %in% BIG && r > DRAWS_BIG) next
        add("mix", m, rf(rbind(as.matrix(OLD[[m]][, PRED]), X[loc, , drop = FALSE]),
                         c(log(OLD[[m]]$y), o[loc]), SEED + r, X[te, , drop = FALSE]))
      }
    }
  }
  z <- do.call(rbind, res)
  z$reg <- (regional[z$id] - o[z$id])^2; z$str <- (strict[z$id] - o[z$id])^2; z$low <- low[z$id]
  sm <- function(z, pairs, by) { k <- z[c("draw", "n", "way", "start", by)]
    a <- aggregate(z[c("se", "reg", "str")], k, sum); a$pairs <- pairs; a }
  list(total = rbind(sm(z, "all", NULL), sm(z[z$low, ], "up to 98", NULL)), station = sm(z, "all", "station"))
}
# every finished draw is saved, so that an interrupted run can go on
dir.create(tmp <- file.path(tab, paste0(pre, "_q2_parts")), showWarnings = FALSE)
D <- mclapply(rev(seq_len(DRAWS)), function(r) {
  f <- file.path(tmp, sprintf("draw_%03d.rds", r)); if (file.exists(f)) return(readRDS(f))
  z <- one_draw(r); saveRDS(z, f); z
}, mc.cores = CORES, mc.preschedule = FALSE)
stopifnot(!any(sapply(D, function(z) is.null(z) || inherits(z, "try-error"))))   # a lost worker must stop the run; run again to go on
tot <- do.call(rbind, lapply(D, `[[`, "total")); sta <- do.call(rbind, lapply(D, `[[`, "station"))
tot$ratio <- sqrt(tot$se / tot$reg); tot$ratio_strict <- sqrt(tot$se / tot$str); sta$ratio <- sqrt(sta$se / sta$reg)
partB <- do.call(rbind, lapply(split(tot, list(tot$pairs, tot$way, tot$start, tot$n), drop = TRUE), function(z)
  data.frame(z[1, c("pairs", "way", "start", "n")], draws = nrow(z), median_ratio = median(z$ratio),
             q05 = quantile(z$ratio, .05)[[1]], q95 = quantile(z$ratio, .95)[[1]],
             median_ratio_strict = median(z$ratio_strict), pass = median(z$ratio) <= FACTOR)))
partB <- partB[order(partB$pairs, partB$way, partB$start, partB$n), ]
write.csv(partB, file.path(tab, paste0(pre, "_q2_repair.csv")), row.names = FALSE); print(partB, digits = 3, row.names = FALSE)
partS <- aggregate(ratio ~ station + n + way + start, sta, median)
write.csv(partS, file.path(tab, paste0(pre, "_q2_repair_stations.csv")), row.names = FALSE)
write.csv(tot, file.path(tab, paste0(pre, "_q2_repair_draws.csv")), row.names = FALSE)
need <- do.call(rbind, lapply(split(partB, list(partB$pairs, partB$way, partB$start), drop = TRUE), function(z) {
  k <- rev(cumprod(rev(z$pass))) == 1
  data.frame(z[1, c("pairs", "way", "start")], pairs_needed = if (any(k)) min(z$n[k]) else NA)
}))
write.csv(need, file.path(tab, paste0(pre, "_q2_pairs_needed.csv")), row.names = FALSE)
txt <- c(paste("09_transfer_repair_fast_rivers.R", pre), "A. Unchanged models", capture.output(print(partA, digits = 3, row.names = FALSE)),
         "B. Median error / regional error", capture.output(print(partB, digits = 3, row.names = FALSE)),
         "Local pairs needed (NA = more than 100)", capture.output(print(need, row.names = FALSE)))
writeLines(txt, file.path(tab, paste0(pre, "_q2_summary.txt"))); cat(txt, sep = "\n")

# ---- C. control added after the first run (exploratory, does not decide) ---------------
# Is the gain of "mix" at small n caused by the local pairs or by the log target?
# Same test years as part B, with 0 local pairs: unchanged model and old data on the log scale.
ctl <- do.call(rbind, lapply(names(OLD), function(m) {
  p0 <- rowMeans(sapply(1:10, function(r) rf(as.matrix(OLD[[m]][, PRED]), log(OLD[[m]]$y), SEED + r, X)))
  do.call(rbind, lapply(c("unchanged", "old data, log target"), function(w) {
    p <- if (w == "unchanged") A[[m]] else p0
    do.call(rbind, lapply(c("all", "up to 98"), function(g) {
      q <- sapply(seq_len(DRAWS), function(r) {
        i <- unlist(lapply(STN, function(s) { y <- sort(unique(d$year[d$station == s]))
          which(d$station == s & d$year == y[(r - 1) %% length(y) + 1]) }))
        if (g != "all") i <- i[low[i]]
        sqrt(sum((p[i] - o[i])^2) / sum((regional[i] - o[i])^2))
      })
      data.frame(start = m, way = w, pairs = g, n = 0, median_ratio = median(q),
                 ratio_all_pairs = if (g == "all") rmse(p) / rmse(regional) else rmse(p, low) / rmse(regional, low))
    }))
  }))
}))
write.csv(ctl, file.path(tab, paste0(pre, "_q2_control_no_local.csv")), row.names = FALSE); print(ctl, digits = 3, row.names = FALSE)
