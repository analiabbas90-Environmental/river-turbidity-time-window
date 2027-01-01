# =============================================================================
# 09_strict_trade_off.R
#
# Purpose : post hoc check of the trade-off test (Fig. 4, Table S5): the whole test again, 200 draws, without any
#           training value measured in the test year. Where the gapped value of an image lies inside the test year,
#           the value on the other side of the image is used, so images and numbers of samples stay the same.
#           Same random numbers as 01_exchange_rate_tests.R. Same-day samples cannot cross the year, so k = 0 is not rerun.
# Usage   : Rscript 09_strict_trade_off.R uc 1 25   (system, first and last draw; draws 1-200 in parts of 25)
#           Rscript 09_strict_trade_off.R report
# Input   : EX_DATA (*_pairs_all_dt.csv), EX_CODE (01_exchange_rate_tests.R), EX_ROOT\tables (main runs)
# Output  : CHK_OUT\strict_runs\*.rds, CHK_OUT\review_strict_rates.csv (Table S16)
# =============================================================================
arg <- commandArgs(TRUE); out <- Sys.getenv("CHK_OUT", "E:/More River Researchs/paper2/tables"); runs <- file.path(out, "strict_runs"); dir.create(runs, FALSE, TRUE)
if (arg[1] != "report") {
  library(ranger); S <- arg[1]; MODEL <- "rf"; R <- as.integer(arg[2]):as.integer(arg[3])
  s1 <- readLines(file.path(Sys.getenv("EX_CODE", "E:/More River Researchs/exchange_rate/R"), "01_exchange_rate_tests.R"))
  eval(parse(text = s1[grep("^root <- ", s1):(grep("^# ---- test 1", s1) - 1)]))
  first <- as.integer(as.Date(paste0(yrs, "-01-01"))); if (S == "uc") first[1] <- as.integer(as.Date("2020-01-01"))       # 2020 and 2021 are one group on the Upper Colorado
  last <- c(first[-1] - 1L, as.integer(as.Date(paste0(max(yrs), "-12-31"))))
  inside <- function(i, g, v) { d <- day[i] + g; j <- match(v, yrs); d >= first[j] & d <= last[j] }
  t1 <- s1[grep("^# ---- test 1", s1):(grep("^# ---- test 2", s1) - 1)]
  b <- gsub("lab(p[h], sgn[h] * cs$k[j])", "lab(p[h], ifelse(inside(p[h], sgn[h] * cs$k[j], v), -1L, 1L) * sgn[h] * cs$k[j])", t1, fixed = TRUE); stopifnot(!identical(b, t1))
  KS <- 1:3; eval(parse(text = b)); Q <- lapply(R, one1)
  saveRDS(list(cs = cs, nb = tabulate(block, NB), draws = R, t1 = t(sapply(Q, `[[`, "rmse")), bl = Reduce(`+`, lapply(Q, `[[`, "bl"))), file.path(runs, sprintf("%s_rf_%03d.rds", S, R[1])))
} else {
  SYS <- c("te", "nk", "dl", "oh", "mk", "uc"); tab <- file.path(Sys.getenv("EX_ROOT", "E:/More River Researchs/exchange_rate"), "tables")
  load1 <- function(p, s) { z <- lapply(list.files(p, sprintf("^%s_rf_[0-9]+\\.rds$", s), full.names = TRUE), readRDS); list(cs = z[[1]]$cs, t1 = do.call(rbind, lapply(z, `[[`, "t1"))) }
  rate <- function(n, e, t, n0) { if (e[1] <= t) return(n[1] / n0); j <- which(e <= t)[1]; if (is.na(j)) return(Inf); exp(approx(log(e[c(j - 1, j)]), log(n[c(j - 1, j)]), log(t))$y) / n0 }
  z <- do.call(rbind, lapply(SYS, function(s) { m <- load1(tab, s); x <- load1(runs, s); stopifnot(nrow(m$t1) == 200, nrow(x$t1) == 200); cs <- m$cs
    a <- apply(m$t1, 2, median); b <- a; b[match(paste(x$cs$k, x$cs$n), paste(cs$k, cs$n))] <- apply(x$t1, 2, median); cat(s, "largest change of a median error, %:", round(100 * max(abs(b / a - 1)), 3), "\n")
    do.call(rbind, lapply(c(50, 200), function(n0) do.call(rbind, lapply(1:3, function(k) { q <- cs$k == k; f <- function(e) rate(cs$n[q], e[q], e[cs$k == 0 & cs$n == n0], n0)
      data.frame(system = s, n0, k, main = f(a), strict = f(b)) })))) }))
  write.csv(z, file.path(out, "review_strict_rates.csv"), row.names = FALSE); print(z, digits = 3, row.names = FALSE)
}
