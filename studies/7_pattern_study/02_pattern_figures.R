# =============================================================================
# 02_pattern_figures.R
#
# Purpose : 16 figures of the pattern study over eight river systems. No model is
#           trained here. All numbers come from 01_pattern_tables.R.
# Input   : <data root>\patterns\out\*.csv and <data root>\patterns\in\gap_summary.csv
# Output  : <data root>\patterns\figures\P01_... to P16_... (PNG, 300 dpi)
# Packages: ggplot2, patchwork, ggrepel
# Colours : blue = more / higher, orange = opposite sign, grey = context
# =============================================================================
library(ggplot2); library(patchwork); library(ggrepel)
root <- Sys.getenv("PATTERN_ROOT", "E:/More River Researchs/patterns"); fig <- file.path(root, "figures"); dir.create(fig, FALSE, TRUE)
rd <- function(f) read.csv(file.path(root, "out", f))
SYS <- c("Vistula","Elbe in Saxony","Missouri + Kansas","Delta","Tidal Elbe","Nakdong","Upper Colorado","Ohio basin"); NEW <- SYS[7:8]
SHORT <- c("Vistula","Elbe\n(Saxony)","Missouri +\nKansas","California\nDelta","Tidal\nElbe","Nakdong","Upper\nColorado","Ohio\nbasin"); names(SHORT) <- SYS
LONG <- c("Vistula","Elbe in Saxony","Missouri + Kansas","California Delta","Tidal Elbe","Nakdong","Upper Colorado","Ohio basin"); names(LONG) <- SYS
INK <- "#191919"; INK2 <- "#666666"; BLUE <- "#257de0"; ORANGE <- "#f47230"; GREY <- "#d5d5d5"
SEQ <- c("#f3f8fe","#cce3fd","#9dc8f7","#6aabf1","#338ced","#2370cd","#1757ac","#0e3d7e")
DIV <- c("#b5430a","#f47230","#f9b896","#efefef","#9dc8f7","#257de0","#0f4a96")
theme_set(theme_minimal(base_size = 11) + theme(text = element_text(colour = INK), axis.text = element_text(colour = INK2),
  panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#ececec", linewidth = .3), plot.title = element_text(face = "bold", size = 14),
  plot.subtitle = element_text(colour = INK2, size = 10.5, margin = margin(b = 8)), plot.caption = element_text(colour = INK2, size = 8.5, hjust = 0),
  plot.title.position = "plot", plot.caption.position = "plot", strip.text = element_text(face = "bold", hjust = 0, colour = INK),
  legend.title = element_text(size = 9.5, colour = INK2), plot.background = element_rect(fill = "white", colour = NA)))
nogrid <- theme(panel.grid = element_blank(), panel.grid.major = element_blank())
save <- function(p, name, w, h) ggsave(file.path(fig, paste0(name, ".png")), p, width = w, height = h, dpi = 300, bg = "white")
sf <- function(x, lab = LONG) factor(lab[as.character(x)], unname(lab[SYS]))
ink_on <- function(v, cut) ifelse(v > cut, "white", INK)
EXP <- "Exploratory. "

# ---- P01 fingerprint of the systems --------------------------------------------
s <- rd("systems.csv"); st <- rd("stations.csv"); g <- read.csv(file.path(root, "in", "gap_summary.csv"))
g2 <- g[g$unit == "days" & g$days == "all days", ]
f <- list("Stations" = s$stations, "Pairs" = s$pairs, "Median\nturbidity" = s$median, "95th\npercentile" = s$p95, "Spread\n(SD of log)" = s$sd_log,
          "Change in\n2 days*" = sapply(SYS, function(q) median(st$rms2[st$system == q])), "Model R²" = s$R2, "Typical\nerror, %" = s$typical_error_pct,
          "Error rise,\n2-day gap, %" = g2$rise[g2$k == 2][match(SYS, g2$system[g2$k == 2])], "Error rise,\n5-day gap, %" = g2$rise[g2$k == 5][match(SYS, g2$system[g2$k == 5])])
lab <- list(0, 0, 0, 0, 2, 2, 2, 0, 1, 1)
a <- do.call(rbind, Map(function(n, v, k) data.frame(sys = SYS, f = n, v = v, u = (rank(v, na.last = "keep") - 1) / (sum(!is.na(v)) - 1),
     t = ifelse(is.na(v), "no daily\ndata", formatC(v, format = "f", digits = k, big.mark = ","))), names(f), f, lab))
a$f <- factor(a$f, names(f)); a$sys <- factor(LONG[a$sys], rev(LONG))
save(ggplot(a, aes(f, sys, fill = u)) + geom_tile(colour = "white", linewidth = 1.5) + geom_text(aes(label = t, colour = ink_on(ifelse(is.na(u), 0, u), .55)), size = 3.6, lineheight = .9) +
  scale_fill_gradientn(colours = SEQ[1:7], na.value = "#f4f4f4", breaks = c(0, 1), labels = c("lowest", "highest"), name = "Rank in\nthe column") + scale_colour_identity() +
  scale_x_discrete(position = "top") + nogrid + labs(x = NULL, y = NULL, title = "Eight river systems, one table",
  subtitle = "Darker = higher rank among the systems in that column. Dark is not always good: for errors, dark is worse.",
  caption = "Model: random forest on log(turbidity), station and year both unseen. *Median over stations of the root mean square log change.\nTurbidity units differ (NTU, FNU, TE/F). Vistula: field samples up to 5 days from the image; all others: daily means of the image day.") +
  theme(axis.text.x = element_text(colour = INK), axis.text.y = element_text(colour = INK, size = 11)), "P01_fingerprint_matrix", 12, 6.4)

# ---- P02 transfer matrices -------------------------------------------------------------
t <- rd("transfer.csv"); ro <- c("All other rivers", rev(SYS)); t$tr <- factor(t$train, ro, c("All seven others", rev(LONG))); t$te <- sf(t$test, SHORT)
t$own <- t$train == t$test; e <- t[!t$own, ]
m1 <- ggplot(e, aes(te, tr, fill = pmin(error_ratio, 4))) + geom_tile(colour = "white", linewidth = 1.5) + geom_tile(data = t[t$own, ], fill = "#f4f4f4", colour = "white", linewidth = 1.5) +
  geom_text(aes(label = sprintf("%.1f", error_ratio), colour = ink_on(error_ratio, 2.6), fontface = ifelse(error_ratio <= 1.2, "bold", "plain")), size = 4) + geom_text(data = t[t$own, ], aes(label = "own\nmodel"), size = 3, colour = INK2, lineheight = .9) +
  scale_fill_gradientn(colours = SEQ, limits = c(.99, 4.5), breaks = 1:4, name = "Error / error of\nthe own model") + scale_colour_identity() + scale_x_discrete(position = "top") + nogrid +
  labs(x = "Tested on", y = "Trained on", subtitle = "A. Error compared with the river's own model (1.0 = equally good)")
m2 <- ggplot(t, aes(te, tr, fill = rho)) + geom_tile(colour = "white", linewidth = 1.5) + geom_text(aes(label = sprintf("%.2f", rho), colour = ink_on(rho, .55), fontface = ifelse(own, "bold", "plain")), size = 4) +
  scale_fill_gradientn(colours = SEQ, limits = c(0, 1), name = "Rank\ncorrelation") + scale_colour_identity() + scale_x_discrete(position = "top") + nogrid +
  labs(x = "Tested on", y = NULL, subtitle = "B. Does it put clear and muddy days in the right order? (own model on the diagonal)")
save((m1 | m2) + plot_annotation(title = "A model from one river usually fails on another river, but it often keeps the order of clear and muddy days",
  caption = "Bold in A = within the 1.2 limit. Diagonal in B: station and year both unseen. The own model of the Upper Colorado has a large error, so its column looks better than it is.\nA ratio near 1 on the Vistula and the Nakdong is a low bar, because their own models are weak (R² 0.31 and 0.44)."), "P02_transfer_matrix", 18, 7.4)

# ---- P03 what explains the transfer loss ---------------------------------------------------
d <- rd("transfer_distance.csv"); q <- rd("transfer_distance_test.csv"); q <- q[q$distance == "turbidity", ]
d$lab <- paste(LONG[d$train], "→", LONG[d$test]); d$ratio <- exp(d$log_loss); d$fold <- exp(d$d_turbidity)
k <- rank(d$ratio) <= 4 | rank(-d$ratio) <= 4; d$new <- ifelse(d$train %in% NEW | d$test %in% NEW, "with a system added on 30 Dec", "first six systems")
or <- cor(d$fold[d$new == "first six systems"], d$ratio[d$new == "first six systems"], method = "spearman"); on <- cor(d$fold[d$new != "first six systems"], d$ratio[d$new != "first six systems"], method = "spearman")
save(ggplot(d, aes(fold, ratio)) + geom_hline(yintercept = 1, colour = INK2, linewidth = .4) + geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = GREY, linewidth = 1) +
  geom_point(aes(fill = new, shape = new), size = 3, colour = "white", stroke = .6) + scale_fill_manual(values = c(BLUE, ORANGE), name = NULL) + scale_shape_manual(values = c(21, 22), name = NULL) + theme(legend.position = "top", legend.justification = "left") + geom_text_repel(data = d[k & d$ratio > 1.5, ], aes(label = lab), size = 3.3, colour = INK, seed = 4, min.segment.length = 0, segment.colour = "#aaaaaa", box.padding = .6) +
  geom_text(data = d[k & d$ratio < 1.5, ], aes(label = lab, vjust = c("Ohio basin" = -.2, "Delta" = .1, "Nakdong" = .6, "Missouri + Kansas" = 1.1)[train]), hjust = 0, nudge_x = .02, size = 3.3, colour = INK) +
  scale_x_log10(breaks = c(1, 2, 5, 10, 20), labels = c("same", "2 ×", "5 ×", "10 ×", "20 ×")) + scale_y_log10(breaks = c(1, 1.5, 2, 3, 4), limits = c(.95, 4.7)) +
  labs(x = "Difference between the median turbidity of the two rivers", y = "Error / error of the own model", title = "Different turbidity often means a worse transfer, but the link is weaker than with six systems",
       subtitle = sprintf("56 pairs of rivers: rank correlation %.2f (exact test over 40,320 orders of the rivers, p = %.3f). First six systems alone %.2f, new pairs alone %.2f", q$rho, q$p, or, on),
       caption = paste0(EXP, "Part of the link is expected: a model cannot predict turbidity levels that it has never seen.\nThe 56 pairs come from only eight systems, so the test shuffles rivers, not pairs.")), "P03_transfer_vs_difference", 10.5, 6.8)

# ---- P04 correlation matrix of the stations ---------------------------------------------------
co <- rd("station_correlations.csv")
N <- c(log_median = "Median turbidity", sd_log = "Spread of turbidity", peak = "Height of peaks", rms2 = "Change in 2 days (large changes)", med2 = "Change in 2 days (typical)", log_width = "River width", pairs = "Number of pairs",
       sun = "Low sun", zero_share = "Zero reflectance", signal = "Signal in the red band", RMSE_log = "Model error", R2 = "Model R²", rho = "Model rank correlation", rise2 = "Error rise, 2-day gap", rise5 = "Error rise, 5-day gap")
co$X <- factor(N[co$x], N); co$Y <- factor(N[co$y], rev(N)); co$solid <- sign(co$rho_min) == sign(co$rho_max) & co$q_inside < .05 & sign(co$rho_inside) == sign(co$rho)
save(ggplot(co, aes(X, Y, fill = rho)) + geom_tile(colour = "white", linewidth = 1) + geom_text(aes(label = sprintf("%.2f", rho), colour = ifelse(abs(rho) > .6, "white", INK), fontface = ifelse(solid, "bold", "plain")), size = 3.1, vjust = .2) +
  geom_point(data = co[co$solid, ], aes(colour = ifelse(abs(rho) > .6, "white", INK)), size = 1.4, position = position_nudge(y = -.27)) + scale_colour_identity() +
  scale_fill_gradientn(colours = DIV, limits = c(-1, 1), name = "Rank\ncorrelation") + scale_x_discrete(position = "top") + nogrid + theme(axis.text.x = element_text(angle = 40, hjust = 0, colour = INK), axis.text.y = element_text(colour = INK), plot.margin = margin(8, 70, 8, 8)) +
  labs(x = NULL, y = NULL, title = "Which station properties go together?", subtitle = "Dot and bold = solid pattern: same sign after leaving out any whole river, and also visible inside the rivers (corrected p < 0.05)",
       caption = paste0(EXP, "69 to 76 stations. Some links are partly built in by the formulas: spread and R²; model error and R²; model R² and error rise.")), "P04_station_correlation_matrix", 12.5, 9)

# ---- P05 / P06 key scatter plots, one river highlighted in each panel ------------------------------
hi <- function(x, y, xl, yl, ti, su, ca, yl2 = NULL, lines = FALSE) { z <- st[!is.na(st[[x]]) & !is.na(st[[y]]), ]; z$X <- z[[x]]; z$Y <- z[[y]]; u <- SYS[SYS %in% z$system]; z$p <- sf(z$system)
  bg <- do.call(rbind, lapply(u, function(v) data.frame(z[z$system != v, c("X", "Y")], p = sf(v))))
  ln <- do.call(rbind, lapply(u, function(v) { b <- unname(coef(lm(Y ~ X, z[z$system != v, ]))); r <- range(z$X); data.frame(X = r, Y = b[1] + b[2] * r, p = sf(v)) }))
  p <- ggplot(z, aes(X, Y)) + geom_point(data = bg, colour = GREY, size = 1.6)
  if (lines) p <- p + geom_line(data = ln, colour = INK2, linewidth = .5, linetype = 2)
  p + geom_point(size = 2.8, shape = 21, fill = BLUE, colour = "white", stroke = .5) + facet_wrap(~p, nrow = 2) + coord_cartesian(ylim = yl2) + labs(x = xl, y = yl, title = ti, subtitle = su, caption = ca) }
r <- function(a, b) co[(co$x == a & co$y == b) | (co$x == b & co$y == a), ]
k <- r("sd_log", "R2"); lr <- rd("leave_river_out.csv"); sk <- function(y, x) lr$skill[lr$target == y & lr$feature == x]
save(hi("sd_log", "R2", "Spread of turbidity at the station (SD of the log)", "Model R² at the station", "Stations with a wide turbidity range get a higher R²",
  sprintf("Blue = stations of the named river, grey = all other stations. Rank correlation %.2f; %.2f to %.2f when one river is left out", k$rho, k$rho_min, k$rho_max),
  paste0(EXP, "Part of this is built in: R² compares the error with the spread. Bunthaus (tidal Elbe, R² −5.4) lies outside the plot."), c(-.7, 1)), "P05_spread_vs_R2", 12, 6.6)
k <- r("rho", "rise2"); k2 <- cor(st$ratio2, st$rise2, method = "spearman", use = "complete.obs")
save(hi("ratio2", "rise2", "Change of turbidity in 2 days / model error without a gap", "Error rise at a 2-day gap, %", "A time gap costs most where turbidity changes fast and the model is precise",
  sprintf("Dashed line = fitted WITHOUT the named river. It removes %.0f %% of the squared error of a simple mean. Rank correlation %.2f", 100 * sk("rise2", "ratio2"), k2),
  paste0(EXP, "The order of the stations inside a river was not predicted: planned check A failed in all four systems where it was tested.\nThe Vistula has no daily field data. The model error is part of both axes."), lines = TRUE), "P06_change_ratio_vs_gap_cost", 12, 7)

# ---- P07 confusion matrices ---------------------------------------------------------------------------
cf <- rd("confusion.csv"); mk <- function(kind, lv, ti, cap) { z <- cf[cf$kind == kind, ]; z$sys <- sf(z$system); tot <- ave(z$n, z$system, z$observed, FUN = sum); z$share <- ifelse(tot >= 20, z$n / tot, NA)
  z$observed <- factor(z$observed, rev(lv)); z$predicted <- factor(z$predicted, lv); acc <- sapply(SYS, function(s) with(z[z$system == s, ], sum(n[as.character(observed) == as.character(predicted)]) / sum(n)))
  levels(z$sys) <- sprintf("%s: %.0f %%", LONG, 100 * acc)
  ggplot(z, aes(predicted, observed, fill = share)) + geom_tile(colour = "white", linewidth = 1.2) + geom_text(aes(label = ifelse(is.na(share), "–", sprintf("%.0f", 100 * share)), colour = ink_on(ifelse(is.na(share), 0, share), .5)), size = 3.6) +
    facet_wrap(~sys, nrow = 1) + scale_fill_gradientn(colours = SEQ, limits = c(0, 1), na.value = "#f4f4f4", labels = function(x) paste0(100 * x, " %"), name = "Share of\nthe row") + scale_colour_identity() + nogrid + coord_equal() +
    theme(axis.text.x = element_text(angle = 35, hjust = 1), strip.text = element_text(size = 9.5)) + labs(x = "Predicted class", y = "Measured class", subtitle = ti, caption = cap) }
save(mk("thirds", c("low", "middle", "high"), "A. Low, middle and high third of each river (per cent correct; chance = 33 %)", NULL) / mk("fixed", c("up to 5", "5-15", "15-50", "above 50"), "B. The same turbidity classes for all rivers",
  "Numbers are per cent of each row. – = fewer than 20 measured values. Station and year both unseen. In B a high share can come from one very common class.") +
  plot_annotation(title = "The four strong models separate the classes; the other four mix the middle class with its neighbours"), "P07_confusion_matrices", 19, 7.4)

# ---- P08 PCA map of the stations ---------------------------------------------------------------------------
V <- c(log_median = "Median turbidity", sd_log = "Spread", peak = "Peaks", sun = "Low sun", red = "Red reflectance", nir = "Near-infrared", zero_share = "Zero reflectance")
pc <- prcomp(st[, names(V)], scale. = TRUE); ve <- 100 * pc$sdev^2 / sum(pc$sdev^2); z <- data.frame(system = st$system, X = pc$x[, 1], Y = pc$x[, 2]); z$p <- sf(z$system)
bg <- do.call(rbind, lapply(SYS, function(v) data.frame(z[z$system != v, c("X", "Y")], p = sf(v)))); L <- data.frame(X = pc$rotation[, 1], Y = pc$rotation[, 2], l = V)
a1 <- ggplot(z, aes(X, Y)) + geom_point(data = bg, colour = GREY, size = 1.4) + geom_point(size = 2.6, shape = 21, fill = BLUE, colour = "white") + facet_wrap(~p, nrow = 2) +
  labs(x = sprintf("Axis 1 (%.0f %% of the variation)", ve[1]), y = sprintf("Axis 2 (%.0f %%)", ve[2]), subtitle = "A. Every point is a station; blue = the named river")
a2 <- ggplot(L) + geom_segment(aes(0, 0, xend = X, yend = Y), arrow = arrow(length = unit(2, "mm")), colour = BLUE, linewidth = .7) + geom_text_repel(aes(X, Y, label = l), size = 3.4, colour = INK, seed = 1) + coord_equal(xlim = c(-.75, .75), ylim = c(-.75, .75)) +
  labs(x = "Axis 1", y = "Axis 2", subtitle = "B. What the axes mean")
save((a1 | a2) + plot_layout(widths = c(1.9, 1)) + plot_annotation(title = "Map of similar stations", caption = "Principal component analysis of 76 station groups. Only water and light properties are used, no model results."), "P08_station_map_PCA", 15.5, 6.4)

# ---- P09 how many stations -----------------------------------------------------------------------------------
if (file.exists(file.path(root, "out", "learning.csv"))) {
l <- rd("learning.csv"); a <- do.call(rbind, lapply(split(l, list(l$system, l$m, l$way), drop = TRUE), function(z) data.frame(z[1, c("system", "m", "way")], R2 = median(z$R2), lo = min(z$R2), hi = max(z$R2))))
a$p <- sf(a$system)
q <- aggregate(RMSE_log ~ m + system, l[l$way == "60 pairs per station", ], median); need <- do.call(rbind, lapply(split(q, q$system), function(z) { z <- z[order(z$m), ]; i <- which(z$RMSE_log <= 1.05 * tail(z$RMSE_log, 1))[1]
  data.frame(system = z$system[1], enough = z$m[i], tested = max(z$m)) })); print(need, row.names = FALSE); write.csv(need, file.path(root, "out", "stations_needed.csv"), row.names = FALSE); need$p <- sf(need$system); need$hj <- ifelse(need$enough > 15, 1.08, -.08)
W <- c("60 pairs per station" = BLUE, "180 pairs in total" = ORANGE)
save(ggplot(a, aes(m, R2, colour = way, fill = way)) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) +
  geom_vline(data = need[need$system != "Elbe in Saxony", ], aes(xintercept = enough), colour = INK2, linetype = 3) + geom_text(data = need[need$system != "Elbe in Saxony", ], aes(x = enough, y = -.85, label = ifelse(enough == tested, paste(enough, "or more"), paste(enough, "stations")), hjust = hj), inherit.aes = FALSE, size = 3.2, colour = INK) + geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .13, colour = NA) + geom_line(linewidth = .9) + geom_point(aes(shape = way), size = 2.3) + facet_wrap(~p, nrow = 2) +
  scale_colour_manual(values = W, breaks = names(W), name = NULL) + scale_fill_manual(values = W, breaks = names(W), name = NULL) + scale_shape_manual(values = setNames(c(16, 15), names(W)), breaks = names(W), name = NULL) + coord_cartesian(ylim = c(-1, .9)) + scale_x_continuous(breaks = c(1, 2, 4, 6, 8, 11, 20)) + theme(legend.position = "top", legend.justification = "left") +
  labs(x = "Number of stations used for training", y = "R² at a station that was not used", title = "More stations help, even with the same number of samples",
       subtitle = "Line = median, band = lowest and highest of 20 random draws. Dotted line = error within 5 % of the largest set that was tested", caption = paste0(EXP, "Vistula: groups of stations closer than 1 km count as one. The Elbe in Saxony has only 3 stations, so its curve ends at 2. Values below −1 are cut.")), "P09_learning_curve_stations", 13.5, 6.8) }

# ---- P10 how many rivers ----------------------------------------------------------------------------------------
v <- rd("rivers_curve.csv"); own <- s$RMSE_log[match(v$test, s$system)]; v$ratio <- v$RMSE_log / own; b <- aggregate(ratio ~ test + rivers + train, v, median); m <- aggregate(ratio ~ test + rivers, b, median); m$p <- sf(m$test); b$p <- sf(b$test)
save(ggplot(b, aes(rivers, ratio)) + geom_hline(yintercept = 1, colour = INK2, linewidth = .4) + geom_point(colour = "#b9b9b9", size = 1.6, position = position_jitter(width = .08, height = 0, seed = 1)) + geom_line(data = m, colour = BLUE, linewidth = 1) + geom_point(data = m, size = 2.8, shape = 21, fill = BLUE, colour = "white") +
  facet_wrap(~p, nrow = 2) + scale_x_continuous(breaks = 1:7) + scale_y_log10(breaks = c(1, 1.5, 2, 3, 4)) + labs(x = "Number of other rivers used for training", y = "Error / error of the own model", title = "Training on more rivers makes the model safer, but does not replace local data",
  subtitle = "The named river was never used for training. Grey = one combination of rivers, blue = median of all combinations. Line at 1 = own model", caption = paste0(EXP, "500 pairs from every river, 2 random draws, all 127 combinations of the other seven systems.")), "P10_number_of_rivers", 13.5, 6.8)

# ---- P11 bands and indices ----------------------------------------------------------------------------------------
i <- rd("importance.csv"); o <- names(sort(tapply(abs(i$rho), i$predictor, mean))); i$pr <- factor(gsub("_", " / ", i$predictor), gsub("_", " / ", o)); i$sys <- sf(i$system, SHORT)
b1 <- ggplot(i, aes(sys, pr, fill = rho)) + geom_tile(colour = "white", linewidth = 1) + geom_text(aes(label = sub("-0.00", "0.00", sprintf("%.2f", rho)), colour = ifelse(abs(rho) > .6, "white", INK)), size = 3.2) + scale_colour_identity() + scale_fill_gradientn(colours = DIV, limits = c(-1, 1), name = "Rank\ncorrelation") + scale_x_discrete(position = "top") + nogrid + labs(x = NULL, y = NULL, subtitle = "A. Link between each band or index and turbidity")
b2 <- ggplot(i, aes(sys, pr, fill = importance)) + geom_tile(colour = "white", linewidth = 1) + geom_text(aes(label = sprintf("%.0f", 100 * importance), colour = ink_on(importance, .5)), size = 3.2) + scale_colour_identity() + scale_fill_gradientn(colours = SEQ, limits = c(0, 1), labels = function(x) 100 * x, name = "Best = 100") + scale_x_discrete(position = "top") + nogrid + labs(x = NULL, y = NULL, subtitle = "B. Importance in the river's random forest")
save((b1 | b2) + plot_annotation(title = "Red-edge and red light (B5, B4) have the strongest link with turbidity on average", caption = "The link is weak in the Vistula and the Nakdong. Bands are ordered by their mean link in panel A. Importance is shared between similar bands, so do not read small differences in B."), "P11_bands_and_indices", 16.5, 8)

# ---- P12 gap matrix --------------------------------------------------------------------------------------------------
gm <- function(z, x, ti) { z$sys <- factor(LONG[z$system], rev(LONG)); ggplot(z, aes(factor(k), sys, fill = pmax(pmin(rise, 40), 0))) + geom_tile(colour = "white", linewidth = 1.4) + geom_text(aes(label = sub("-", "\u2212", sprintf("%.1f", rise)), colour = ink_on(rise, 21), fontface = ifelse(rise > 10, "bold", "plain")), size = 3.7) +
  scale_fill_gradientn(colours = SEQ, limits = c(0, 40), breaks = c(0, 10, 20, 30, 40), labels = c("0", "10", "20", "30", "40+"), name = "Error\nrise, %") + scale_colour_identity() + nogrid + labs(x = x, y = NULL, subtitle = ti) }
D <- g[g$unit == "days", ]; p <- (gm(D[D$days == "all days", ], "Gap in days", "A. All days") | gm(g[g$unit == "hours", ], "Gap in hours", "B. Gap in hours (tidal waters)")) / (gm(D[D$days == "normal days", ], "Gap in days", "C. Normal days") | gm(D[D$days == "high days", ], "Gap in days", "D. High-turbidity days"))
save(p + plot_layout(guides = "collect") + plot_annotation(title = "The cost of a time gap is not the same everywhere", caption = "Bold = above the 10 % limit of the study plans. High days were chosen by the value of the image day, so a part of their rise is expected.\nThe Elbe in Saxony was not tested by day type on the log scale; the Vistula has no daily data."), "P12_time_gap_matrix", 12.5, 8.6)

# ---- P13 what can be predicted for a new river? --------------------------------------------------------------------------
F2 <- c(N, ratio2 = "Change / model error, 2 days", ratio5 = "Change / model error, 5 days"); lr$f <- F2[lr$feature]; lr$t <- factor(c(RMSE_log = "Model error", R2 = "Model R²", rise2 = "Error rise,\n2-day gap", rise5 = "Error rise,\n5-day gap")[lr$target], c("Model error", "Model R²", "Error rise,\n2-day gap", "Error rise,\n5-day gap"))
lr$f <- factor(lr$f, names(sort(tapply(lr$skill, lr$f, mean))))
save(ggplot(lr, aes(t, f, fill = pmax(skill, -1) * 100)) + geom_tile(colour = "white", linewidth = 1.3) + geom_text(aes(label = sub("-", "\u2212", sprintf("%.0f", 100 * skill)), colour = ifelse(abs(skill) > .6, "white", INK)), size = 3.7) + scale_colour_identity() +
  scale_fill_gradientn(colours = DIV, limits = c(-100, 100), name = "Squared error\nremoved, %") + scale_x_discrete(position = "top") + nogrid + theme(axis.text = element_text(colour = INK)) + labs(x = NULL, y = NULL, title = "What can we predict for a river we have not seen?",
  subtitle = "Straight line from one property, fitted without the tested river. 0 = no better than the mean of the other rivers", caption = paste0(EXP, "Gap cost can be estimated from the speed of change and the model error. Accuracy itself cannot be predicted yet.\n48 combinations were tried, so the best one is partly luck; seven or eight systems are few.")), "P13_leave_one_river_out", 10, 7.2)

# ---- P14 spectra and seasons ------------------------------------------------------------------------------------------------
sp <- rd("spectra.csv"); WL <- c(B2 = 492, B3 = 560, B4 = 665, B5 = 704, B6 = 740, B7 = 783, B8 = 833, B8A = 865, B11 = 1614, B12 = 2202); sp <- sp[sp$band %in% names(WL)[1:8], ]; sp$wl <- WL[sp$band]; sp$p <- sf(sp$system)
cl <- c("up to 5", "5-15", "15-50", "above 50"); sp$class <- factor(sp$class, cl); CC <- c("#84b9f3", "#338ced", "#1b64be", "#0b2c5c")
c1 <- ggplot(sp, aes(wl, reflectance, colour = class)) + geom_line(linewidth = .9) + geom_point(size = 1.6) + facet_wrap(~p, nrow = 2) + scale_colour_manual(values = CC, name = "Turbidity", drop = FALSE) + labs(x = "Wavelength, nm (bands B2 to B8A)", y = "Median reflectance", subtitle = "A. Colour of the water in four turbidity classes")
se <- rd("season.csv"); se$sys <- factor(LONG[se$system], rev(LONG)); se$season <- factor(se$season, c("Winter", "Spring", "Summer", "Autumn"))
c2 <- ggplot(se, aes(season, sys, fill = RMSE_log)) + geom_tile(colour = "white", linewidth = 1.3) + geom_text(aes(label = sprintf("%.2f", RMSE_log), colour = ink_on(RMSE_log, .54)), size = 3.7) + scale_fill_gradientn(colours = SEQ, name = "Model error\n(log scale)") + scale_colour_identity() + scale_x_discrete(position = "top") + nogrid + labs(x = NULL, y = NULL, subtitle = "B. Model error by season")
save((c1 | c2) + plot_layout(widths = c(1.7, 1)) + plot_annotation(title = "Muddier water is usually brighter, but the same turbidity does not look the same in every river", caption = "Medians of at least 20 pairs. Turbidity in NTU, FNU or TE/F, depending on the river."), "P14_spectra_and_seasons", 17, 6.6)
# ---- P15 how many local pairs? (results of the single studies) --------------------------------------------------------------------
Q <- c(mk = "Missouri + Kansas", dl = "Delta", te = "Tidal Elbe", nk = "Nakdong", uc = "Upper Colorado", oh = "Ohio basin")
u <- do.call(rbind, lapply(names(Q), function(k) { z <- read.csv(file.path(root, "in", paste0(k, "_q2_repair.csv"))); z <- z[z$pairs == "all" & (z$way == "local" | (z$way == "mix" & z$start == "joint")), ]
  data.frame(system = Q[[k]], n = z$n, way = ifelse(z$way == "local", "A. Local pairs alone", "B. Vistula + Elbe data plus local pairs"), ratio = z$median_ratio) })); u$sys <- factor(LONG[u$system], rev(LONG))
save(ggplot(u, aes(factor(n), sys, fill = pmin(ratio, 2.6))) + geom_tile(colour = "white", linewidth = 1.4) + geom_text(aes(label = sprintf("%.2f", ratio), colour = ink_on(ratio, 1.75), fontface = ifelse(ratio <= 1.2, "bold", "plain")), size = 4) + facet_wrap(~way) +
  scale_fill_gradientn(colours = SEQ, limits = c(.8, 2.6), name = "Error / error of\nthe regional\nmodel") + scale_colour_identity() + nogrid + theme(axis.text.y = element_text(colour = INK)) + labs(x = "Number of local pairs at the station", y = NULL, title = "From 20 local pairs on, adding old data from other rivers makes the model worse",
  subtitle = "Bold = passes the limit of the study plans (1.2)", caption = "Results of the single studies, median of 100 random draws. The tidal Elbe passes early because its regional model is weak (a low bar).\nThe Vistula and the Elbe in Saxony supplied the old data, so they were not tested here."), "P15_local_pairs_matrix", 12, 5.6)
# ---- P16 did the old gap rule work on the two new systems? --------------------------------------------------------------------------
nd <- st[st$system %in% NEW, ]; od <- st[!is.na(st$rise2) & !st$system %in% NEW, ]; fr <- lm(rise2 ~ ratio2, od); nd$pr <- predict(fr, nd); nd$p <- sf(nd$system); nd$station <- gsub("([a-z])([A-Z])", "\\1 \\2", nd$station)
mm <- aggregate(cbind(pr, rise2) ~ p, nd, mean)
save(ggplot(nd, aes(pr, rise2)) + geom_abline(colour = INK2, linewidth = .5) + geom_point(size = 3, shape = 21, fill = BLUE, colour = "white") + geom_text_repel(aes(label = station), size = 3.4, colour = INK, seed = 2) +
  geom_point(data = mm, shape = 18, size = 5.5, colour = ORANGE) + geom_text(data = mm, aes(label = sprintf("mean: %.0f %% predicted,\n%.0f %% observed", pr, rise2)), x = 24.5, y = 3, hjust = 1, size = 3.5, colour = INK, lineheight = .95) + facet_wrap(~p) + coord_cartesian(xlim = c(0, 24), ylim = c(0, 45)) +
  labs(x = "Error rise at a 2-day gap predicted from the first systems, %", y = "Observed error rise, %", title = "The old rule was right for the Ohio basin and too optimistic for the Upper Colorado", subtitle = "Rule fitted on 57 stations of the first five systems only. Line = perfect prediction, orange diamond = mean of the stations",
  caption = "The rule was refitted here for this figure; the official prediction was written before the gap models and is in the study protocol.\nIts verdict was mixed in both systems: the order of the stations was not predicted."), "P16_rule_on_new_systems", 11, 5.8)
cat("Figures saved in", fig, "\n")
