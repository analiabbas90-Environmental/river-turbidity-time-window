# =============================================================================
# 02_judge_exchange_rate.R
#
# Purpose : exchange rates, best windows and checks A, B, C of plan
# Input   : tables\<system>_<model>_<first draw>.rds from 01_exchange_rate_tests.R
# Output  : tables\ex_curves.csv, ex_rates.csv, ex_windows.csv, ex_best.csv, ex_checks.txt
# =============================================================================
root <- Sys.getenv("EX_ROOT", "E:/More River Researchs/exchange_rate"); tab <- file.path(root, "tables")
SYS <- c(te = "Tidal Elbe", nk = "Nakdong", dl = "California Delta", oh = "Ohio basin", uc = "Upper Colorado", mk = "Missouri + Kansas")
RATIO <- rbind(te = c(.2238, .3243, .3948), nk = c(.3896, .6041, .7257), dl = c(.5398, .7502, .8682),      # river change / model error,
               oh = c(.6072, 1.0419, 1.3658), uc = c(.8197, 1.1919, 1.4056), mk = c(.7619, 1.2508, 1.5382)) # known before this test
PREDX <- 1 + RATIO^2; MODELS <- c("rf", "rfbig", "lm"); CAP <- 16; set.seed(42)
load1 <- function(s, m) { f <- sort(list.files(tab, sprintf("^%s_%s_[0-9]+\\.rds$", s, m), full.names = TRUE))
  z <- lapply(f, readRDS); list(cs = z[[1]]$cs, cp = z[[1]]$cp, nb = z[[1]]$nb, t1 = do.call(rbind, lapply(z, `[[`, "t1")),
    t2 = do.call(rbind, lapply(z, `[[`, "t2")), N = do.call(rbind, lapply(z, `[[`, "N")), bl = Reduce(`+`, lapply(z, `[[`, "bl"))) }
# pairs with gap k that reach the error of n0 same-day pairs, divided by n0; Inf = not reached
rate <- function(n, e, target, n0) { if (e[1] <= target) return(n[1] / n0)          # already better at the smallest sample
  j <- which(e <= target)[1]; if (is.na(j)) return(Inf)
  exp(approx(log(e[c(j - 1, j)]), log(n[c(j - 1, j)]), log(target))$y) / n0 }
cur <- rat <- win <- best <- NULL
for (m in MODELS) for (s in names(SYS)) {
  z <- load1(s, m); stopifnot(nrow(z$t1) == 200); med <- apply(z$t1, 2, median); cs <- z$cs
  cur <- rbind(cur, data.frame(model = m, system = s, cs, rmse = med))
  bt <- replicate(1000, { b <- tabulate(sample.int(length(z$nb), replace = TRUE), length(z$nb)); sqrt(colSums(z$bl * b) / sum(z$nb * b)) })
  for (n0 in c(50, 200)) for (k in 1:3) { q <- cs$k == k; f <- function(e) rate(cs$n[q], e[q], e[cs$k == 0 & cs$n == n0], n0)
    ci <- quantile(apply(bt, 2, f), c(.025, .975), type = 1)
    rat <- rbind(rat, data.frame(model = m, system = s, n0, k, predicted = PREDX[s, k], observed = f(med), lo = ci[[1]], hi = ci[[2]],
      max_tested = 800 / n0, rise_same_n = 100 * (med[q & cs$n == n0] / med[cs$k == 0 & cs$n == n0] - 1))) }
  t2 <- z$t2; t2[is.na(t2)] <- Inf; md <- apply(t2, 2, median)
  w <- data.frame(model = m, system = s, z$cp, pairs = colMeans(z$N), rmse = md); win <- rbind(win, w)
  for (Y in unique(w$T)) { v <- w[w$T == Y, ]; best <- rbind(best, data.frame(model = m, system = s, years = Y,
    best = v$w[which(v$rmse < 1.03 * min(v$rmse))[1]], gain_vs_same_day = 100 * (1 - min(v$rmse) / v$rmse[1]))) }
}
for (n in c("curves", "rates", "windows", "best")) write.csv(get(c(curves = "cur", rates = "rat", windows = "win", best = "best")[[n]]),
  file.path(tab, paste0("ex_", n, ".csv")), row.names = FALSE)
out <- c("02_judge_exchange_rate.R")
for (m in MODELS) {
  a <- rat[rat$model == m & rat$k == 2 & rat$n0 == 50, ]; x <- pmin(a$observed, CAP)
  hit <- is.finite(a$observed) & abs(log(x / a$predicted)) <= log(1.5)
  const <- sapply(seq_along(x), function(i) exp(mean(log(x[-i])))); e1 <- mean(abs(log(x / a$predicted))); e2 <- mean(abs(log(x / const)))
  b <- rat[rat$model == m & rat$k == 2 & rat$n0 == 200, ]
  up <- ifelse(is.finite(b$observed), b$observed > a$observed, b$max_tested > a$observed)
  y <- best[best$model == m, ]; nar <- sapply(names(SYS), function(s) y$best[y$system == s & y$years == 4] < y$best[y$system == s & y$years == 1])
  out <- c(out, sprintf("%s | A: within 1.5 in %d of 6, error %.3f vs common value %.3f -> %s | B: higher at 200 in %d of 6 -> %s | C: narrower in %d of 6 -> %s",
    m, sum(hit), e1, e2, if (sum(hit) >= 4 && e1 < e2) "PASS" else "FAIL", sum(up), if (sum(up) >= 4) "pass" else "fail",
    sum(nar), if (sum(nar) >= 4) "PASS" else "FAIL"))
}
writeLines(out, file.path(tab, "ex_checks.txt")); cat(out, sep = "\n")
print(rat[rat$k == 2, ], digits = 3, row.names = FALSE); print(reshape(best[, 1:4], idvar = c("model", "system"), timevar = "years", direction = "wide"), row.names = FALSE)
