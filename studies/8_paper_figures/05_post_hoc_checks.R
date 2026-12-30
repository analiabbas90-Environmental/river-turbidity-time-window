# =============================================================================
# 05_post_hoc_checks.R
#
# Purpose : three checks planned AFTER the results were known (post hoc), for reviewers and Supplement:
#           A  Fig. 5a without the shared model error in both axes
#           B  main results in raw turbidity units (FNU/NTU) next to the log scale
#           C  number of independent field samples per system
# Input   : stored gap predictions (PRJ = project folder), *_pairs_all_dt.csv and *_pairs_dt0.csv (EX_DATA),
#           raw_runs of 04_raw_unit_runs.R (RAW_OUT), tables\gap_cost.csv and ratio_2days.csv
# Output  : tables\check_*.csv
# =============================================================================
set.seed(42)
prj <- Sys.getenv("PRJ", "E:/More River Researchs"); dat <- Sys.getenv("EX_DATA", "E:/More River Researchs/exchange_rate/data")
raw <- Sys.getenv("RAW_OUT", "E:/More River Researchs/paper2/raw_runs"); tab <- file.path(Sys.getenv("P2_ROOT", "E:/More River Researchs/paper2"), "tables")
SYS <- c("te", "nk", "dl", "oh", "mk", "uc"); w <- function(z, n) { write.csv(z, file.path(tab, paste0("check_", n, ".csv")), row.names = FALSE); cat("\n==", n, "\n"); print(z, digits = 3, row.names = FALSE) }
PF <- c(te = "fourth_river/tables/te_q1_days_predictions.rds", nk = "nakdong/tables/nk_q1_days_predictions.rds", oh = "fast_rivers/tables/oh_q1_days_predictions.rds",
        uc = "fast_rivers/tables/uc_q1_days_predictions.rds", mk = "third_river/outputs/tables/q1_predictions.rds", dl = NA)

# ---- the gap test again from the stored predictions: P = predictions for gap k, o = observed, both on the log scale ----
G <- lapply(setNames(SYS, SYS), function(s) {
  a <- read.csv(file.path(dat, paste0(s, "_pairs_all_dt.csv"))); if ("flag_main" %in% names(a) ) am <- a$flag_main == "True" else am <- TRUE
  a <- a[a$matched == "True" & am, ]; key <- paste(a$station, a$image_date); z <- a[a$dt == 0, ]; kz <- paste(z$station, z$image_date)
  L <- sapply(-5:5, function(k) a$log_turbidity[a$dt == k][match(kz, key[a$dt == k])]); colnames(L) <- -5:5
  q <- if (s == "dl") readRDS(file.path(raw, "dl_gap.rds")) else readRDS(file.path(prj, PF[[s]]))
  if (is.null(q$station)) stopifnot(nrow(q$P[[1]]) == nrow(z)) else { i <- match(paste(q$station, q$image_date), kz); stopifnot(!anyNA(i), length(i) == nrow(z)); z <- z[i, ]; L <- L[i, ] }
  list(P = q$P, o = L[, "0"], L = L, block = match(z$block14, unique(z$block14)), station = z$station) })
st <- function(P, o, m) switch(m, log = sqrt(colMeans((P - o)^2)), rmse = sqrt(colMeans((exp(P) - exp(o))^2)), mae = colMeans(abs(exp(P) - exp(o))))

# ---- B1 gap test: error rise in % on three scales, with 14-day block intervals ----
B1 <- do.call(rbind, lapply(SYS, function(s) { g <- G[[s]]; nb <- max(g$block); W <- replicate(1000, tabulate(sample.int(nb, replace = TRUE), nb)[g$block]); do.call(rbind, lapply(c("log", "rmse", "mae"), function(m) {
  E <- lapply(g$P, function(P) if (m == "log") (P - g$o)^2 else if (m == "rmse") (exp(P) - exp(g$o))^2 else abs(exp(P) - exp(g$o))); rt <- if (m == "mae") identity else sqrt
  do.call(rbind, lapply(1:5, function(k) { A <- E[[as.character(k)]]; B <- E[["0"]]; r <- 100 * (mean(rt(colMeans(A)) / rt(colMeans(B))) - 1)
    b <- 100 * (rowMeans(rt(crossprod(W, A)) / rt(crossprod(W, B))) - 1); q <- quantile(b, c(.025, .975)); data.frame(system = s, scale = m, k, error0 = mean(rt(colMeans(B))), rise = r, lo = q[[1]], hi = q[[2]], pass = r <= 10 & q[[2]] < 20) })) })) }))
w(B1, "raw_gap")

# ---- A coupling ----
c0 <- read.csv(file.path(tab, "gap_cost.csv")); c0 <- c0[c0$unit == "days" & c0$days == "all days" & c0$k == 2, ]; rt <- read.csv(file.path(tab, "ratio_2days.csv"))
E0 <- c(te = .4764436, nk = .5360090, dl = .3716578, oh = .4083640, mk = NA, uc = .6784840, sx = NA); RMS <- sapply(SYS, function(s) sqrt(mean((G[[s]]$L[, c("-2", "2")] - G[[s]]$o)^2)))
e <- read.csv(file.path(prj, "third_river/outputs/tables/dl_compare_systems.csv")); e <- e[e$k == 2, ]
SX <- e[grepl("Elbe", e$system), ]; stopifnot(nrow(SX) == 1); MK <- mean(st(G$mk$P[["0"]], G$mk$o, "log")); E0[["mk"]] <- MK; E0[["sx"]] <- SX$RMSE0; RMS[["sx"]] <- SX$rms
SD <- c(sapply(SYS, function(s) sd(G[[s]]$o)), sx = SX$sd_log)
d <- data.frame(system = names(E0), change = RMS[names(E0)], error0 = E0, sd_river = SD[names(E0)], ratio = rt$ratio[match(names(E0), rt$system)], rise = c0$rise[match(names(E0), c0$system)])
d$added <- d$error0^2 * ((1 + d$rise / 100)^2 - 1)                                 # added squared error, not divided by the model error
d$change_sd <- d$change / d$sd_river; w(d, "coupling_data")
rho <- function(a, b) cor(a, b, method = "spearman")
perm <- function(n) { if (n == 1) return(matrix(1)); p <- perm(n - 1); do.call(rbind, lapply(1:n, function(i) cbind(i, p + (p >= i)))) }; Q <- perm(nrow(d))
test <- function(name, x, y) { r <- rho(x, y); z <- apply(Q, 1, function(q) rho(x, y[q])); data.frame(test = name, spearman = r, p_exact = mean(z >= r - 1e-9), null_mean = 0) }
A1 <- rbind(test("ratio against rise in % (Fig. 5a)", d$ratio, d$rise), test("change alone against rise in %", d$change, d$rise), test("change / spread of the river against rise in %", d$change_sd, d$rise), test("change alone against added squared error", d$change, d$added), test("model error alone against rise in %", -d$error0, d$rise))
r0 <- rho(d$ratio, d$rise); z <- apply(Q, 1, function(q) rho(d$ratio, sqrt(pmax(1 + d$added[q] / d$error0^2, 0)))); A1 <- rbind(A1, data.frame(test = "Fig. 5a, added error shuffled between systems, division by the model error kept", spearman = r0, p_exact = mean(z >= r0 - 1e-9), null_mean = mean(z)))
w(A1, "coupling_tests")
# split halves: model error of the ratio from one half of the 14-day blocks, error rise from the other half
H <- t(replicate(500, { v <- sapply(SYS, function(s) { g <- G[[s]]; h <- (sample.int(max(g$block)) %% 2 == 0)[g$block]; P0 <- g$P[["0"]]; P2 <- g$P[["2"]]
  c(sqrt(mean((g$L[h, c("-2", "2")] - g$o[h])^2)) / mean(st(P0[h, ], g$o[h], "log")), mean(st(P2[!h, ], g$o[!h], "log") / st(P0[!h, ], g$o[!h], "log")) - 1) }); c(rho(v[1, ], v[2, ]), v[1, ], v[2, ]) }))
w(data.frame(systems = 6, spearman_all_data = rho(d$ratio[1:6], d$rise[1:6]), spearman_median = median(H[, 1]), lo = quantile(H[, 1], .05), hi = quantile(H[, 1], .95)), "coupling_split_half")
# leave one system out: rise = sqrt(1 + c * ratio^2) - 1 against change alone and against the mean of the others
LO <- do.call(rbind, lapply(seq_len(nrow(d)), function(i) { t <- d[-i, ]; f1 <- optimize(function(c) sum((100 * (sqrt(1 + c * t$ratio^2) - 1) - t$rise)^2), c(0, 3))$minimum
  f2 <- optimize(function(c) sum((c * t$change^2 - t$rise)^2), c(0, 500))$minimum; f3 <- optimize(function(c) sum((c * t$change_sd^2 - t$rise)^2), c(0, 1000))$minimum
  data.frame(system = d$system[i], found = d$rise[i], c = f1, ratio_rule = 100 * (sqrt(1 + f1 * d$ratio[i]^2) - 1), change_alone = f2 * d$change[i]^2, change_by_spread = f3 * d$change_sd[i]^2, mean_of_others = mean(t$rise)) }))
w(LO, "coupling_loso"); w(data.frame(rule = names(LO)[4:7], mean_abs_error = colMeans(abs(LO[4:7] - LO$found)), worst = apply(abs(LO[4:7] - LO$found), 2, max)), "coupling_loso_error")

# ---- C independent field samples ----
C <- do.call(rbind, lapply(SYS, function(s) { a <- read.csv(file.path(dat, paste0(s, "_pairs_all_dt.csv"))); z <- read.csv(file.path(dat, paste0(s, "_pairs_dt0.csv")))
  if ("flag_main" %in% names(a)) a <- a[a$flag_main == "True", ]; if ("flag_main" %in% names(z)) z <- z[z$flag_main == "True", ]; a <- a[a$matched == "True", ]; id <- paste(a$station, as.Date(a$image_date) + a$dt); n <- table(id)
  z <- z[order(z$station, z$image_date), ]; r1 <- mean(tapply(seq_len(nrow(z)), z$station, function(i) { x <- z$log_turbidity[i]; if (length(x) > 20) cor(x[-1], x[-length(x)]) else NA }), na.rm = TRUE)
  data.frame(system = s, stations = length(unique(z$station)), same_day_pairs = nrow(z), unique_station_days = nrow(unique(z[c("station", "image_date")])), image_days = length(unique(z$image_date)), blocks14 = length(unique(z$block14)),
    gap_images = sum(a$dt == 0), gap_values_used = nrow(a), gap_unique_station_days = length(n), mean_reuse = nrow(a) / length(n), max_reuse = max(n), autocorrelation_next_image = r1) }))
w(C, "independent_samples")

# ---- B2 trade-off test and field plans on three scales, medians of the draws in raw_runs ----
RW <- lapply(setNames(SYS, SYS), function(s) { z <- lapply(sort(list.files(raw, paste0("^", s, "_[0-9]+\\.rds$"), full.names = TRUE)), readRDS); if (!length(z)) return(NULL)
  list(cs = z[[1]]$cs, cp = z[[1]]$cp, cp4 = z[[1]]$cp4, d = lapply(c(t1 = "t1", t2 = "t2", t4 = "t4"), function(t) sapply(c("log", "rmse", "mae"), function(m) do.call(rbind, lapply(z, function(q) q[[t]][[m]])), simplify = FALSE))) })
RW <- RW[!sapply(RW, is.null)]
rate <- function(n, e, target, n0) { if (e[1] <= target) return(n[1] / n0); j <- which(e <= target)[1]; if (is.na(j)) return(Inf); exp(approx(log(e[c(j - 1, j)]), log(n[c(j - 1, j)]), log(target))$y) / n0 }
D1 <- D2 <- D3 <- NULL
for (s in names(RW)) for (m in c("log", "rmse", "mae")) { q <- RW[[s]]; md <- function(x) { x[is.na(x)] <- Inf; apply(x, 2, median) }; e1 <- md(q$d$t1[[m]]); cs <- q$cs
  for (n0 in c(50, 200)) for (k in 1:2) { h <- cs$k == k; D1 <- rbind(D1, data.frame(system = s, scale = m, draws = nrow(q$d$t1[[m]]), n0, k, rise_same_n = 100 * (e1[h & cs$n == n0] / e1[cs$k == 0 & cs$n == n0] - 1), samples_for_one = rate(cs$n[h], e1[h], e1[cs$k == 0 & cs$n == n0], n0))) }
  w1 <- data.frame(system = s, scale = m, plan = "unplanned", q$cp, error = md(q$d$t2[[m]])); w4 <- data.frame(system = s, scale = m, q$cp4, error = md(q$d$t4[[m]])); v <- rbind(w1[c("system", "scale", "plan", "w", "T", "error")], w4[c("system", "scale", "plan", "w", "T", "error")])
  v$rel <- v$error / ave(ifelse(v$plan == "unplanned" & v$w == 0, v$error, NA), v$T, FUN = function(x) x[!is.na(x)][1]); D2 <- rbind(D2, v)
  for (Y in c(1, 2, 4)) { u <- v[v$T == Y & v$plan == "unplanned", ]; D3 <- rbind(D3, data.frame(system = s, scale = m, years = Y, same_day = 1, w1 = u$rel[2], w2 = u$rel[3], w3 = u$rel[4], best_window = u$w[which(u$error < 1.03 * min(u$error))[1]], overpass_same_day = v$rel[v$T == Y & v$plan == "pass" & v$w == 0], clear = v$rel[v$T == Y & v$plan == "clear"])) } }
w(D1, "raw_tradeoff"); write.csv(D2, file.path(tab, "check_raw_plans.csv"), row.names = FALSE); w(D3, "raw_windows")
