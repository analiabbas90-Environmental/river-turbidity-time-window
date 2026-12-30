# =============================================================================
# 05_judge_overpass.R
#
# Purpose : rules D1 and D2 of test 4, plan
# Input   : tables\*_t4.rds from 04_overpass_visits.R, tables\<system>_<model>_<first draw>.rds from 01_exchange_rate_tests.R
# Output  : tables\ex_overpass.csv, ex_overpass_judgement.csv, ex_overpass_checks.txt
# =============================================================================
root <- Sys.getenv("EX_ROOT", "E:/More River Researchs/exchange_rate"); tab <- file.path(root, "tables")
SYS <- c("te", "nk", "dl", "oh", "uc", "mk"); all <- jud <- NULL
med <- function(x) { x[is.na(x)] <- Inf; apply(x, 2, median) }
bw <- function(e, w) w[which(e < 1.03 * min(e))[1]]
for (m in c("rf", "lm")) for (s in SYS) {
  a <- lapply(sort(list.files(tab, sprintf("^%s_%s_[0-9]+_t4\\.rds$", s, m), full.names = TRUE)), readRDS)
  b <- lapply(sort(list.files(tab, sprintf("^%s_%s_[0-9]+\\.rds$", s, m), full.names = TRUE)), readRDS)
  t4 <- do.call(rbind, lapply(a, `[[`, "t4")); t2 <- do.call(rbind, lapply(b, `[[`, "t2")); stopifnot(nrow(t4) == 200, nrow(t2) == 200)
  k <- a[[1]]$cp$plan != "fixed"
  z <- rbind(data.frame(b[[1]]$cp, plan = "unplanned", pairs = colMeans(do.call(rbind, lapply(b, `[[`, "N"))), rmse = med(t2)),
             data.frame(a[[1]]$cp[k, ], pairs = colMeans(do.call(rbind, lapply(a, `[[`, "N")))[k], rmse = med(t4[, k, drop = FALSE])))
  all <- rbind(all, data.frame(model = m, system = s, z))
  for (Y in c(1, 2, 4)) { u <- z[z$plan == "unplanned" & z$T == Y, ]; p <- z[z$plan == "pass" & z$T == Y, ]; cl <- z$rmse[z$plan == "clear" & z$T == Y]
    wu <- bw(u$rmse, u$w); eu <- u$rmse[u$w == wu]; wp <- bw(p$rmse, p$w)
    jud <- rbind(jud, data.frame(model = m, system = s, years = Y, unplanned_same = u$rmse[1], unplanned_best_w = wu, unplanned_best = eu,
      pass_same = p$rmse[1], pass_best_w = wp, pass_best = p$rmse[p$w == wp], clear_same = cl,
      gain_pass = 100 * (1 - p$rmse[1] / eu), gain_clear = 100 * (1 - cl / eu),
      D1 = p$rmse[1] <= .97 * eu, D2 = wp > 0)) }
}
write.csv(all, file.path(tab, "ex_overpass.csv"), row.names = FALSE); write.csv(jud, file.path(tab, "ex_overpass_judgement.csv"), row.names = FALSE)
out <- "05_judge_overpass.R"
for (m in c("rf", "lm")) for (Y in c(1, 4)) { j <- jud[jud$model == m & jud$years == Y, ]
  out <- c(out, sprintf("%s, %d year(s) | D1 planning replaces widening: %d of 6 -> %s | D2 widening helps after planning: %d of 6 -> %s", m, Y,
    sum(j$D1), if (sum(j$D1) >= 4) "PASS" else "FAIL", sum(j$D2), if (sum(j$D2) >= 4) "PASS" else "FAIL")) }
writeLines(out, file.path(tab, "ex_overpass_checks.txt")); cat(out, sep = "\n"); options(width = 200); print(jud, digits = 3, row.names = FALSE)
print(reshape(all[all$model == "rf" & all$T == 1, c("system", "plan", "w", "pairs")], idvar = c("system", "plan"), timevar = "w", direction = "wide"), digits = 3, row.names = FALSE)
