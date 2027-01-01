# =============================================================================
# 08_year_checks.R
#
# Purpose : post hoc checks of the test year, asked for in the second outside review.
#           strict : no training value may be measured in the test year. In the main tests only the IMAGE of a
#                    training pair was kept out of the test year, so a gap at the turn of the year could reach into it.
#           buffer : in the gap test also no training image or value within 14 days of the test year
#           past   : training with earlier years only (the test year is always later)
# Parts   : gap     gap test, gaps of 0-5 days, 300 trees, 5 repeats
#           plans   field plans, same random numbers as 01_exchange_rate_tests.R and 04_overpass_visits.R
#           trade   trade-off test, 50 and 200 samples, strict against main
#           report  tables from the stored parts
# Usage   : Rscript 08_year_checks.R gap uc | plans uc 1 25 | trade uc 1 25 | report
# Input   : EX_DATA (*_pairs_all_dt.csv), EX_CODE (the two scripts), Output: CHK_OUT
# =============================================================================
library(ranger); arg <- commandArgs(TRUE); PART <- arg[1]
code <- Sys.getenv("EX_CODE", "E:/More River Researchs/exchange_rate/R"); out <- Sys.getenv("CHK_OUT", "E:/More River Researchs/paper2/tables")
runs <- file.path(out, "year_runs"); dir.create(runs, FALSE, TRUE); SYS <- c("te", "nk", "dl", "oh", "mk", "uc")
if (PART != "report") {
  S <- arg[2]; MODEL <- "rf"; R <- if (PART == "gap") 1:5 else as.integer(arg[3]):as.integer(arg[4])
  s1 <- readLines(file.path(code, "01_exchange_rate_tests.R")); s4 <- readLines(file.path(code, "04_overpass_visits.R"))
  eval(parse(text = s1[grep("^root <- ", s1):(grep("^# ---- test 1", s1) - 1)]))
  first <- as.integer(as.Date(paste0(yrs, "-01-01"))); if (S == "uc") first[1] <- as.integer(as.Date("2020-01-01"))       # 2020 and 2021 are one group on the Upper Colorado
  last <- c(first[-1] - 1L, as.integer(as.Date(paste0(max(yrs), "-12-31"))))
  inside <- function(i, g, v, b = 0L) { d <- day[i] + g; j <- match(v, yrs); d >= first[j] - b & d <= last[j] + b }           # value measured in the test year (or up to b days from it)
}
swap <- function(x, a, b) { stopifnot(any(grepl(a, x, fixed = TRUE))); gsub(a, b, x, fixed = TRUE) }

if (PART == "gap") {
  one <- function(j) { k <- J$k[j]; r <- J$r[j]; set.seed(SEED + r); s <- ifelse(runif(length(o)) < .5, 1L, -1L); i <- seq_along(o); y <- lab(i, s * k)
    sapply(c("main", "strict", "buffer", "past"), function(m) { p <- rep(NA_real_, length(o))
      for (v in yrs) { te <- which(img$year == v); tr <- img$year != v
        if (m == "strict") tr <- tr & !inside(i, s * k, v); if (m == "buffer") tr <- tr & !inside(i, s * k, v, 14L) & !inside(i, 0L, v, 14L)
        if (m == "past") { tr <- img$year < v & !inside(i, s * k, v); if (length(unique(img$year[tr])) < 2) next }
        tr <- which(tr); f <- ranger(x = X[tr, ], y = y[tr], num.trees = 300, mtry = 3, min.node.size = 5, seed = SEED + r, num.threads = 1); p[te] <- predict(f, X[te, , drop = FALSE], num.threads = 1)$predictions }
      p }) }
  J <- expand.grid(r = 1:5, k = 0:5); P <- parallel::mclapply(seq_len(nrow(J)), one, mc.cores = as.integer(Sys.getenv("N_CORES", "1")), mc.preschedule = FALSE)
  set.seed(SEED); W <- replicate(2000, tabulate(sample.int(NB, replace = TRUE), NB)[block])
  z <- do.call(rbind, lapply(c("main", "strict", "buffer", "past"), function(m) { g <- function(k) (sapply(which(J$k == k), function(j) P[[j]][, m]) - o)^2; E0 <- g(0); ok <- !is.na(E0[, 1])
    do.call(rbind, lapply(1:5, function(k) { E <- g(k); e <- 100 * (mean(sqrt(colMeans(E[ok, ]) / colMeans(E0[ok, ]))) - 1); b <- 100 * (rowMeans(sqrt(crossprod(W[ok, ], E[ok, ]) / crossprod(W[ok, ], E0[ok, ]))) - 1)
      q <- quantile(b, c(.025, .975)); data.frame(system = S, version = m, k, images = sum(ok), error0 = mean(sqrt(colMeans(E0[ok, ]))), rise = e, lo = q[[1]], hi = q[[2]], pass = e <= 10 & q[[2]] < 20) })) }))
  saveRDS(z, file.path(runs, paste0("gap_", S, ".rds"))); print(z, digits = 3) }

if (PART == "trade") {
  t1 <- s1[grep("^# ---- test 1", s1):(grep("^# ---- test 2", s1) - 1)]; t1 <- swap(t1, "KS, n = NS", "c(0, 2), n = c(50, 200, 400, 800)")
  t1 <- swap(t1, "list(rmse = sqrt(colMeans(E)), bl = apply(E, 2, bsum))", "sqrt(colMeans(E))"); eval(parse(text = t1)); a <- t(sapply(R, one1))
  t1 <- swap(t1, "lab(p[h], sgn[h] * cs$k[j])", "lab(p[h], ifelse(inside(p[h], sgn[h] * cs$k[j], v), -1L, 1L) * sgn[h] * cs$k[j])"); eval(parse(text = t1)); b <- t(sapply(R, one1))
  saveRDS(list(cs = cs, main = a, strict = b), file.path(runs, sprintf("trade_%s_%03d.rds", S, R[1]))) }

if (PART == "plans") {
  t2 <- s1[(grep("^# ---- test 2", s1)):(grep("^f <- file.path", s1) - 1)]; t4 <- s4[grep("^full <- ", s4):(grep("^t0 <- ", s4) - 1)]
  run <- function(m) { a <- swap(t2, "img$year[u] %in% ys)", "img$year[u] %in% ys & !inside(u, g, v))"); b <- swap(t4, "img$year[z$i] %in% ys, ]", "img$year[z$i] %in% ys & !inside(z$i, z$g, v), ]")
    if (m == "past") { for (n in c("a", "b")) { x <- get(n); x <- swap(x, "ty <- setdiff(full, v)", "ty <- full[full < v]"); x <- swap(x, "T <- cp$T[j]; first", "T <- cp$T[j]; if (length(ty) < T) next; first"); assign(n, x) } }
    for (n in c("a", "b")) assign(n, swap(get(n), "rmse = sqrt(colMeans(E))", "rmse = sqrt(colMeans(E, na.rm = TRUE)), years = colSums(!is.na(E))"))
    e <- new.env(parent = globalenv()); eval(parse(text = a), e); A <- lapply(R, get("one2", e)); ca <- get("cp", e); eval(parse(text = b), e); B <- lapply(R, get("one4", e)); cb <- get("cp", e)
    cbind(rbind(cbind(plan = "unplanned", ca[c("w", "T")]), cb[c("plan", "w", "T")]), rbind(sapply(A, `[[`, "rmse"), sapply(B, `[[`, "rmse"))) }
  saveRDS(list(strict = run("strict"), past = run("past")), file.path(runs, sprintf("plans_%s_%03d.rds", S, R[1]))) }

if (PART == "report") {
  sv <- function(z, n) { write.csv(z, file.path(out, paste0("review_", n, ".csv")), row.names = FALSE); cat("\n==", n, "\n"); print(z, digits = 3, row.names = FALSE) }
  sv(do.call(rbind, lapply(SYS, function(s) readRDS(file.path(runs, paste0("gap_", s, ".rds"))))), "year_gap")
  md <- function(x) { x[!is.finite(x)] <- Inf; median(x) }
  z <- do.call(rbind, lapply(SYS, function(s) { q <- lapply(list.files(runs, paste0("^plans_", s, "_"), full.names = TRUE), readRDS); do.call(rbind, lapply(c("strict", "past"), function(m) { k <- q[[1]][[m]][1:3]; E <- do.call(cbind, lapply(q, function(x) as.matrix(x[[m]][-(1:3)])))
    data.frame(system = s, version = m, k, draws = ncol(E), error = apply(E, 1, md)) })) })); sv(z, "year_plans")
  sv(do.call(rbind, lapply(split(z, list(z$system, z$version, z$T)), function(x) { u <- x[x$plan == "unplanned", ]; u <- u[order(u$w), ]; c0 <- x$error[x$plan == "clear"]; data.frame(system = x$system[1], version = x$version[1], years = x$T[1], draws = x$draws[1], best = u$w[which(u$error < 1.03 * min(u$error))[1]], w1 = u$error[2] / u$error[1], w2 = u$error[3] / u$error[1], gain = 100 * (1 - min(u$error) / u$error[1]),
    same_day_worst = which.max(u$error) == 1, clear_best = c0 <= min(x$error), clear_vs_best = c0 / min(u$error)) })), "year_plans_short")
  rate <- function(n, e, t) { j <- which(e <= t)[1]; if (is.na(j)) return(Inf); if (j == 1) return(n[1]); exp(approx(log(e[c(j - 1, j)]), log(n[c(j - 1, j)]), log(t))$y) }
  sv(do.call(rbind, lapply(SYS, function(s) { q <- lapply(list.files(runs, paste0("^trade_", s, "_"), full.names = TRUE), readRDS); cs <- q[[1]]$cs; do.call(rbind, lapply(c("main", "strict"), function(m) { e <- apply(do.call(rbind, lapply(q, `[[`, m)), 2, median); h <- cs$k == 2
    data.frame(system = s, version = m, rise50 = 100 * (e[h & cs$n == 50] / e[!h & cs$n == 50] - 1), rise200 = 100 * (e[h & cs$n == 200] / e[!h & cs$n == 200] - 1), rate50 = rate(cs$n[h], e[h], e[!h & cs$n == 50]) / 50) })) })), "year_trade") }
