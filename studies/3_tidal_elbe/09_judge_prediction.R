# =============================================================================
# 09_judge_prediction.R
#
# Purpose : Tidal Elbe study, step 5: compare the observed error rise with the
#           prediction, by the three checks of plan (2-day gap decides).
# Input   : tables\te_prediction.csv, te_q1_days_main.csv, te_q1_days_subsets.csv
#           BASE = mean rise at 2 days of the 36 earlier stations (written in the plan)
# Output  : tables\te_judgement.csv
# =============================================================================
root <- Sys.getenv("FOURTH_ROOT", "E:/More River Researchs/fourth_river"); tab <- file.path(root, "tables")
rd <- function(f) read.csv(file.path(tab, f)); BASE <- 7.088567
p <- rd("te_prediction.csv"); q <- rbind(rd("te_q1_days_main.csv"), rd("te_q1_days_subsets.csv"))
q <- q[q$estimate == "single" & (q$run == "whole tidal Elbe" | grepl("^station ", q$run)), ]
q$station <- ifelse(q$run == "whole tidal Elbe", "ALL", sub("^station ", "", q$run))
z <- merge(p, q[, c("station", "k", "rise", "lo", "hi", "RMSE0")], by = c("station", "k"), suffixes = c("", "_gaprun"))
stopifnot(nrow(z) == 45, max(abs(z$RMSE0 - z$RMSE0_gaprun)) < 0.01)
print(z[order(z$station, z$k), c("station", "k", "ratio", "predicted_rise", "rise", "lo", "hi")], digits = 3, row.names = FALSE)
for (k in 1:5) { s <- z[z$k == k & z$station != "ALL", ]; w <- z[z$k == k & z$station == "ALL", ]
  t <- cor.test(s$ratio, s$rise, method = "spearman", alternative = "greater")
  r <- data.frame(k, rho = t$estimate, p_one_sided = t$p.value, A = t$estimate >= .64, predicted = w$predicted_rise, observed = w$rise,
    B = abs(w$rise - w$predicted_rise) <= 5, mae_line = mean(abs(s$rise - s$predicted_rise)), mae_constant = if (k == 2) mean(abs(s$rise - BASE)) else NA)
  r$C <- r$mae_line < r$mae_constant; if (k == 1) R <- r else R <- rbind(R, r) }
print(R, digits = 3, row.names = FALSE); write.csv(R, file.path(tab, "te_judgement.csv"), row.names = FALSE)
