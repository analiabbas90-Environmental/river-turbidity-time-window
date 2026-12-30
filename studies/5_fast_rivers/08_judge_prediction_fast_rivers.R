# =============================================================================
# 08_judge_prediction_fast_rivers.R
#
# Purpose : compare the observed error rise with the prediction, by the three checks
#           of protocol (2-day gap decides). Second result: 12 stations together.
# Input   : tables\<uc|oh>_prediction.csv, <uc|oh>_q1_days_main.csv, <uc|oh>_q1_days_subsets.csv
#           BASE = mean rise at 2 days of the 36 earlier stations (written in the protocol)
# Output  : tables\<uc|oh>_judgement.csv, fr_stations_12.csv
# Usage   : Rscript 08_judge_prediction_fast_rivers.R   (both systems)
# =============================================================================
root <- Sys.getenv("FAST_ROOT", "E:/More River Researchs/fast_rivers"); tab <- file.path(root, "tables")
rd <- function(f) read.csv(file.path(tab, f)); BASE <- 7.088567
both <- NULL
for (pre in c("uc", "oh")) {
SYS <- c(uc = "whole Upper Colorado", oh = "whole Ohio basin")[[pre]]
p <- rd(paste0(pre, "_prediction.csv")); q <- rbind(rd(paste0(pre, "_q1_days_main.csv")), rd(paste0(pre, "_q1_days_subsets.csv")))
q <- q[q$estimate == "single" & (q$run == SYS | grepl("^station ", q$run)), ]
q$station <- ifelse(q$run == SYS, "ALL", sub("^station ", "", q$run))
z <- merge(p, q[, c("station", "k", "rise", "lo", "hi", "RMSE0")], by = c("station", "k"), suffixes = c("", "_gaprun"))
stopifnot(nrow(z) == 35, max(abs(z$RMSE0 - z$RMSE0_gaprun)) < 0.01)
print(z[order(z$station, z$k), c("station", "k", "ratio", "predicted_rise", "rise", "lo", "hi")], digits = 3, row.names = FALSE)
for (k in 1:5) { s <- z[z$k == k & z$station != "ALL", ]; w <- z[z$k == k & z$station == "ALL", ]
  t <- cor.test(s$ratio, s$rise, method = "spearman", alternative = "greater")
  r <- data.frame(k, rho = t$estimate, p_one_sided = t$p.value, A = t$estimate >= .828, predicted = w$predicted_rise, observed = w$rise,
    B = abs(w$rise - w$predicted_rise) <= 5, mae_line = mean(abs(s$rise - s$predicted_rise)), mae_constant = if (k == 2) mean(abs(s$rise - BASE)) else NA)
  r$C <- r$mae_line < r$mae_constant; if (k == 1) R <- r else R <- rbind(R, r) }
print(R, digits = 3, row.names = FALSE); write.csv(R, file.path(tab, paste0(pre, "_judgement.csv")), row.names = FALSE)
both <- rbind(both, cbind(system = pre, z[z$station != "ALL", ])); rm(R) }
write.csv(both, file.path(tab, "fr_stations_12.csv"), row.names = FALSE)
for (k in 1:5) { s <- both[both$k == k, ]; cat("12 stations, gap", k, ": rank correlation", round(cor(s$ratio, s$rise, method = "spearman"), 2), "\n") }
