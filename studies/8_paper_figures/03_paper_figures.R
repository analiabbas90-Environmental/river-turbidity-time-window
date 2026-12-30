# =============================================================================
# 03_paper_figures.R
#
# Purpose : all figures of paper 2: Figures 1-7 (main text) and S1-S5 (supplement). No model is trained here.
# Size    : 190 mm wide (two-column width of Elsevier), text of about 7 pt or larger, PNG 600 dpi and vector PDF
# Input   : tables\*.csv and tables_private\*.csv from 02_collect_tables.py, tables\check_*.csv from
#           05_post_hoc_checks.R, tables\ex_*.csv (copied from exchange_rate\tables), data\*.geojson
# Output  : figures\Figure_1_... to Figure_7_..., Figure_S1_... to Figure_S5_...
# Packages: ggplot2, patchwork, ggrepel, ragg, sf
# Usage   : Rscript 03_paper_figures.R        all figures
#           Rscript 03_paper_figures.R 1 4    only Figures 1 and 4 (S1 = 11, S2 = 12 ... S5 = 15)
# =============================================================================
suppressPackageStartupMessages({library(ggplot2); library(patchwork); library(ggrepel); library(sf)}); sf_use_s2(FALSE)
root <- Sys.getenv("P2_ROOT", "E:/More River Researchs/paper2"); out <- file.path(root, "figures"); dir.create(out, FALSE, TRUE)
rd <- function(f) read.csv(file.path(root, f)); WANT <- as.integer(commandArgs(TRUE)); want <- function(i) !length(WANT) || i %in% WANT
SYS <- c(te = "Tidal Elbe", nk = "Nakdong", dl = "California Delta", oh = "Ohio basin", mk = "Missouri + Kansas", uc = "Upper Colorado")
FONT <- Sys.getenv("P2_FONT", "Arial")                       # Arial on Windows; Liberation Sans has the same letter widths
ALL <- c(SYS, sx = "Elbe in Saxony")
INK <- "#191919"; INK2 <- "#5f5f5f"; BAND <- "#efefef"; WATER <- "#a9cff8"
GAP <- c("#0e3d7e", "#2370cd", "#6aabf1", "#a9cff8"); PLAN <- c("#5f5f5f", "#d9540f", "#12805c")          # as in the main figure
SEQ <- c("#f3f8fe", "#cce3fd", "#9dc8f7", "#6aabf1", "#338ced", "#2370cd", "#1757ac", "#0e3d7e")
update_geom_defaults("text", list(family = FONT)); update_geom_defaults("text_repel", list(family = FONT))
theme_set(theme_minimal(base_size = 8.5, base_family = FONT) + theme(text = element_text(colour = INK), axis.text = element_text(colour = INK2, size = 8), axis.ticks = element_line(colour = "#9a9a9a", linewidth = .25), axis.ticks.length = unit(.8, "mm"),
  axis.title = element_text(size = 8), panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#ececec", linewidth = .25),
  strip.text = element_text(face = "bold", size = 8.5, hjust = 0), plot.title = element_text(face = "bold", size = 9.5), plot.title.position = "plot",
  legend.position = "top", legend.justification = "left", legend.title = element_text(size = 8), legend.text = element_text(size = 8),
  legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(1, "mm"), legend.key.width = unit(6, "mm"), panel.spacing.x = unit(2.5, "mm")))
f <- function(s) factor(SYS[s], SYS); TX <- 2.75                                                          # TX = text size inside the panels
minus <- function(x) sub("-", "\u2212", x)
save <- function(p, name, h) { ggsave(file.path(out, paste0(name, ".png")), p, width = 190, height = h, units = "mm", dpi = 600, device = ragg::agg_png, bg = "white")
  ggsave(file.path(out, paste0(name, ".pdf")), p, width = 190, height = h, units = "mm", device = cairo_pdf); cat("saved", name, "\n") }

# ---- Fig. 1 maps --------------------------------------------------------------------------------
if (want(1)) {
xy <- rd("tables/stations_xy.csv"); n <- table(xy$system)
NICE <- c(GreenRiverUT = "Green River", GunnisonGJ = "Gunnison", StateLine = "State Line", NewHarmony = "New Harmony", CouncilBluffs = "Council Bluffs", LakeQuivira = "Lake Quivira", StJoseph = "St. Joseph", DeSoto = "De Soto", LaPlatte = "La Platte",
  Bunthaus_WGMN = "Bunthaus", Seemannshoeft_WGMN = "Seemannsh\u00f6ft", Blankenese_WGMN = "Blankenese", LZ_hanskalbsand_oberflaeche = "Hanskalbsand", LZ_juelsand_oberflaeche = "Juelsand", FGG_Elbe_012 = "Grauerort",
  LZ_pagensand_nord_oberflaeche = "Pagensand", LZ_rhinplate_nord_oberflaeche = "Rhinplate", Sac_Toland = "Toland", Sac_Decker = "Decker", Mallard = "Mallard", Sac_Freeport = "Freeport", OldRiver = "Old River")
xy$lab <- ifelse(xy$station %in% names(NICE), NICE[xy$station], xy$station)
xy$lab[xy$system == "dl" & !xy$station %in% c("Sac_Toland", "Sac_Decker", "Mallard", "Sac_Freeport")] <- ""      # 21 stations: only those named in the text
MAIN <- list(te = "Elbe", nk = "\ub099\ub3d9\uac15", dl = c("Sacramento River", "San Joaquin River"), oh = c("Ohio River", "Wabash River", "White River", "Kentucky River", "Green River"),
             mk = c("Missouri River", "Kansas River"), uc = c("Colorado River", "Gunnison River", "Green River"), sx = "Elbe")
SIDE <- list(oh = c("Mississippi River", "Cumberland River", "Tennessee River"), mk = c("Mississippi River", "Platte River", "Osage River", "Grand River", "Big Blue River", "Des Moines River"),
             uc = c("White River", "Yampa River", "Dolores River", "Duchesne River"), nk = c("\ub0a8\uac15", "\ud669\uac15", "\uae08\ud638\uac15"), dl = c("Mokelumne River", "Old River", "Middle River"), te = character(), sx = c("Mulde", "Schwarze Elster"))
LAB <- rbind(data.frame(s = "te", x = 9.80, y = 53.645, l = "Elbe"), data.frame(s = "nk", x = 128.62, y = 35.52, l = "Nakdong"), data.frame(s = "dl", x = c(-121.42, -121.40), y = c(38.36, 38.06), l = c("Sacramento", "San Joaquin")),
  data.frame(s = "oh", x = c(-86.2, -88.25, -86.1, -83.9, -86.35), y = c(38.4, 39.4, 39.1, 38.15, 36.95), l = c("Ohio", "Wabash", "White", "Kentucky", "Green")),
  data.frame(s = "mk", x = c(-92.9, -96.3), y = c(39.75, 38.6), l = c("Missouri", "Kansas")), data.frame(s = "uc", x = c(-108.15, -108.05, -109.45), y = c(39.6, 38.97, 39.55), l = c("Colorado", "Gunnison", "Green")), data.frame(s = "sx", x = 13.55, y = 51.42, l = "Elbe"))
BAR <- c(te = 10, nk = 25, dl = 10, oh = 100, mk = 100, uc = 50, sx = 25); PAD <- c(te = 1.3, nk = 1.2, dl = 1.25, oh = 1.22, mk = 1.22, uc = 1.3, sx = 1.35)
one <- function(s, tag, asp) { z <- st_as_sf(xy[xy$system == s, ], coords = c("lon", "lat"), crs = 4326); q <- st_coordinates(z)
  crs <- sprintf("+proj=laea +lat_0=%f +lon_0=%f +units=km", mean(range(q[, 2])), mean(range(q[, 1]))); P <- st_transform(z, crs); b <- st_bbox(P)
  w <- max(b[3] - b[1], (b[4] - b[2]) * asp) * PAD[[s]]; h <- w / asp; cx <- (b[1] + b[3]) / 2; cy <- (b[2] + b[4]) / 2; xl <- cx + c(-.5, .5) * w; yl <- cy + c(-.5, .5) * h
  g <- st_transform(st_read(file.path(root, "data", paste0("water_", s, ".geojson")), quiet = TRUE), crs); g$name[is.na(g$name)] <- ""
  po <- g[g$t == "poly", ]; li <- g[g$t == "line", ]; big <- s %in% c("oh", "mk", "uc", "nk", "sx")
  L <- st_transform(st_as_sf(LAB[LAB$s == s, ], coords = c("x", "y"), crs = 4326), crs); lq <- data.frame(st_coordinates(L), l = L$l); pq <- data.frame(st_coordinates(P), lab = P$lab)
  x0 <- xl[1] + .04 * w; y0 <- yl[1] + .05 * h
  ggplot() + geom_sf(data = po, fill = WATER, colour = if (big) WATER else NA, linewidth = .15) + geom_sf(data = li[li$name %in% SIDE[[s]], ], colour = WATER, linewidth = .25) +
    geom_sf(data = li[li$name %in% MAIN[[s]], ], colour = if (big) GAP[3] else WATER, linewidth = if (big) .7 else .3) +
    annotate("rect", xmin = x0 - .015 * w, xmax = x0 + BAR[[s]] + .02 * w, ymin = yl[1], ymax = y0 + .09 * h, fill = "white", alpha = .8) +
    annotate("segment", x = x0, xend = x0 + BAR[[s]], y = y0, yend = y0, linewidth = .6, colour = INK) + annotate("text", x = x0, y = y0 + .015 * h, label = paste(BAR[[s]], "km"), size = 2.5, hjust = 0, vjust = 0, colour = INK) +
    geom_text(data = lq, aes(X, Y, label = l), size = 2.5, fontface = "italic", colour = GAP[2]) + geom_point(data = pq, aes(X, Y), shape = 21, size = 1.8, fill = if (s == "sx") "white" else INK, colour = if (s == "sx") INK else "white", stroke = if (s == "sx") .6 else .35) +
    geom_text_repel(data = pq, aes(X, Y, label = lab), size = 2.5, colour = INK, seed = 3, box.padding = .18, point.padding = .1, min.segment.length = .25, segment.size = .2, segment.colour = INK2, max.overlaps = Inf, bg.color = "white", bg.r = .12) +
    coord_sf(crs = crs, xlim = xl, ylim = yl, expand = FALSE, datum = NA) + labs(x = NULL, y = NULL, title = paste0(tag, "  ", ALL[[s]]), subtitle = paste0(n[[s]], " stations", if (s == "sx") ", comparison only" else "")) +
    theme(plot.title = element_text(size = 8.5, margin = margin(b = 1)), plot.subtitle = element_text(size = 8, colour = INK2, margin = margin(b = 1)), panel.border = element_rect(fill = NA, colour = if (s == "sx") INK else "#cfcfcf", linewidth = if (s == "sx") .5 else .3, linetype = if (s == "sx") 2 else 1), plot.margin = margin(1, 2, 3, 2)) }
land <- st_read(file.path(root, "data", "world_land.geojson"), quiet = TRUE); land <- suppressWarnings(st_crop(land, c(xmin = -170, xmax = 180, ymin = 5, ymax = 75)))
cen <- aggregate(cbind(lon, lat) ~ system, xy, mean); cen$l <- c(sx = "b", te = "c", nk = "d", dl = "e", oh = "f", mk = "g", uc = "h")[cen$system]; cen$comp <- cen$system == "sx"
cen$x <- cen$lon + c(sx = 7, te = -7, oh = 4, mk = 0, uc = -2, dl = -5, nk = 5)[cen$system]; cen$y <- cen$lat + c(sx = -5, te = 5, oh = 5, mk = -7, uc = 7, dl = -5, nk = -5)[cen$system]   # letters beside the points
world <- ggplot() + geom_sf(data = land, fill = "#e4e4e4", colour = NA) + geom_segment(data = cen, aes(lon, lat, xend = x, yend = y), colour = INK2, linewidth = .3) + geom_point(data = cen, aes(lon, lat, fill = comp), shape = 21, size = 1.8, colour = INK, stroke = .5) +
  geom_point(data = cen, aes(x, y), shape = 21, size = 4.4, fill = "white", colour = INK2, stroke = .3) + geom_text(data = cen, aes(x, y, label = l), size = 2.9, fontface = "bold") + scale_fill_manual(values = c(INK, "white"), guide = "none") +
  coord_sf(xlim = c(-131, 138), ylim = c(17, 67), expand = FALSE, datum = NA) + labs(x = NULL, y = NULL, title = "a  Six systems on three continents", subtitle = "Letters: maps b to h. Open circle: Elbe in Saxony, for comparison only") +
  theme(plot.title = element_text(size = 8.5, margin = margin(b = 1)), plot.subtitle = element_text(size = 8, colour = INK2, margin = margin(b = 1)), plot.margin = margin(1, 2, 3, 2))
r1 <- world + one("sx", "b", 1.02) + plot_layout(widths = c(3.2, 1.05)); r2 <- one("te", "c", .86) + one("nk", "d", .86) + one("dl", "e", 1.42) + plot_layout(widths = c(.86, .86, 1.42)); r3 <- one("oh", "f", 1.07) + one("mk", "g", 1.07) + one("uc", "h", 1.07)
save(wrap_plots(wrap_elements(full = r1), wrap_elements(full = r2), wrap_elements(full = r3), ncol = 1, heights = c(50, 68, 68)), "Figure_1_study_areas", 186) }

# ---- drawing tools for the two diagrams (units = mm) -----------------------------------------------
canvas <- function(h) ggplot() + coord_cartesian(xlim = c(-1.5, 181.5), ylim = c(-1, h), expand = FALSE) + theme_void(base_family = FONT) + theme(plot.margin = margin(0, 0, 0, 0))
tx <- function(x, y, l, size = TX, col = INK, face = "plain", h = 0, v = .5, ...) annotate("text", x = x, y = y, label = l, size = size, colour = col, fontface = face, hjust = h, vjust = v, lineheight = .95, family = FONT, ...)
sg <- function(x, y, x2, y2, col = INK2, lw = .4, arrow = FALSE) if (arrow) annotate("segment", x = x, y = y, xend = x2, yend = y2, colour = col, linewidth = lw, arrow = grid::arrow(length = unit(1.6, "mm"), type = "closed")) else
  annotate("segment", x = x, y = y, xend = x2, yend = y2, colour = col, linewidth = lw)
bx <- function(x, y, x2, y2, fill = "white", col = "#bdbdbd", lw = .35) annotate("rect", xmin = x, ymin = y, xmax = x2, ymax = y2, fill = fill, colour = col, linewidth = lw)
pt <- function(x, y, fill = INK, size = 2, shape = 21, col = "white", stroke = .35) annotate("point", x = x, y = y, fill = fill, colour = col, size = size, shape = shape, stroke = stroke)
head2 <- function(x, y, tag, l) tx(x, y, paste0(tag, "  ", l), size = 3.15, face = "bold")

# ---- Fig. 2 design of the tests ----------------------------------------------------------------------
if (want(2)) {
d0 <- function(x0, k) x0 + 6.2 * k                                                          # day k on a time line
p <- canvas(158) +
  # a gap test
  head2(1, 155, "a", "Gap test: only the training value moves in time") + tx(1, 148, "Training pairs, all years but one", col = INK2) + sg(8, 136, 82, 136) + tx(1, 122, "Test pairs, the year left out", col = INK2) + sg(8, 110, 82, 110)
for (k in -5:5) p <- p + sg(d0(45, k), 135.2, d0(45, k), 136.8) + sg(d0(45, k), 109.2, d0(45, k), 110.8) + tx(d0(45, k), 132, minus(sprintf("%d", k)), size = 2.5, col = INK2, h = .5) + tx(d0(45, k), 106, minus(sprintf("%d", k)), size = 2.5, col = INK2, h = .5)
p <- p + sg(45, 136, 45, 142.5, INK2) + pt(45, 143.2, "white", 2.8, 22, INK, .6) + tx(47.5, 143.4, "image") + sg(45, 110, 45, 116.5, INK2) + pt(45, 117.2, "white", 2.8, 22, INK, .6) + tx(47.5, 117.4, "image") +
  pt(d0(45, c(-5, -4, 4, 5)), 136, "#dcebfc", 2.6, col = GAP[4]) + pt(d0(45, c(-3, 3)), 136, GAP[4], 2.6) + pt(d0(45, c(-2, 2)), 136, GAP[3], 2.6) + pt(d0(45, c(-1, 1)), 136, GAP[2], 2.6) + pt(45, 136, GAP[1], 2.6) + pt(45, 110, GAP[1], 2.6) +
  tx(47.5, 139.4, "field value 0 to 5 days before or after", size = 2.5) + tx(47.5, 113.2, "field value of the image day, always", size = 2.5) + tx(45, 101.5, "Days from the image", size = 2.5, col = INK2, h = .5) +
  # b number of samples against gap
  head2(94, 155, "b", "Trade-off test: how many gapped samples") + tx(98.2, 150.8, "replace one same-day sample?", size = 3.15, face = "bold")
yy <- c(142, 133, 119, 110); nn <- c(25, 50, 100, 200, 400, 800); xx <- 117 + (0:5) * 11
for (j in 1:4) p <- p + tx(94, yy[j], c("same day", "1 day", "2 days", "3 days")[j]) + pt(xx, yy[j], GAP[j], 2.8)
p <- p + annotate("point", x = xx[2], y = yy[1], shape = 1, size = 5, colour = INK, stroke = .7) + annotate("point", x = xx[3], y = yy[3], shape = 1, size = 5, colour = INK, stroke = .7) +
  annotate("curve", x = xx[2] + 1.2, y = yy[1] - 2.4, xend = xx[3] - 1, yend = yy[3] + 2.9, curvature = -.25, colour = INK, linewidth = .7, arrow = grid::arrow(length = unit(1.6, "mm"), type = "closed")) +
  tx(xx, 105.5, nn, size = 2.5, col = INK2, h = .5) + tx(mean(xx), 101.5, "Number of training samples", size = 2.5, col = INK2, h = .5) + annotate("label", x = 159, y = 126, label = "arrow: illustrative example,\nnot an observed result", size = 2.5, hjust = 0.5, family = FONT, colour = INK, fill = "white", label.size = 0, lineheight = .95, label.padding = unit(.6, "mm")) +
  # c field plans
  head2(1, 94, "c", "Field plans with the same effort: one visit every 14 days at 5 stations")
X <- function(d) 50 + d * 2.75; vis <- c(2, 16, 30, 44); op <- seq(0, 45, 5); clr <- c(5, 15, 25, 40); YP <- c(73, 63, 53)
for (o in op) p <- p + sg(X(o), 49.5, X(o), 81.5, "#d9d9d9", .3)
p <- p + pt(X(op), 84, ifelse(op %in% clr, "white", "#c4c4c4"), 2.6, 22, ifelse(op %in% clr, INK, "#c4c4c4"), .5) + tx(1, 84, "Satellite overpass, every 5 days", size = 2.5, col = INK2) +
  tx(1, YP, c("Unplanned visits", "Visits on overpass days", "Visits on clear overpass days"))
near <- function(v, s) s[which.min(abs(s - v))]
for (v in vis) p <- p + annotate("rect", xmin = X(v - 2), xmax = X(v + 2), ymin = YP[1] - 2.2, ymax = YP[1] + 2.2, fill = "#d9d9d9", alpha = .75)
for (i in 1:3) p <- p + sg(X(-1), YP[i], X(47), YP[i], "#cfcfcf", .3)
p <- p + pt(X(vis), YP[1], PLAN[1], 2.6) + pt(X(sapply(vis, near, op)), YP[2], PLAN[2], 2.6, 24) + pt(X(sapply(vis, near, clr)), YP[3], PLAN[3], 2.6, 22) +
  pt(50, 45, "white", 2.6, 22, INK, .5) + tx(52.5, 45, "clear image", size = 2.5) + pt(76, 45, "#c4c4c4", 2.6, 22, "#c4c4c4", .5) + tx(78.5, 45, "cloudy", size = 2.5) + bx(97, 43.4, 103, 46.6, "#d9d9d9", NA) + tx(104.5, 45, "time window, here \u00b12 days", size = 2.5) +
  # d local pairs
  head2(1, 37, "d", "Local samples test") + bx(1, 22, 33, 32) + tx(17, 27, "5, 10, 20, 50 or 100\nsamples of one station", size = 2.5, h = .5) + bx(1, 6, 33, 16) + tx(17, 11, "all samples of the\nother stations", size = 2.5, h = .5) +
  sg(33, 27, 39, 27, arrow = TRUE) + sg(33, 11, 39, 11, arrow = TRUE) + bx(39.5, 22, 57, 32, BAND) + tx(48.2, 27, "local\nmodel", size = 2.5, h = .5) + bx(39.5, 6, 57, 16, BAND) + tx(48.2, 11, "regional\nmodel", size = 2.5, h = .5) +
  sg(57, 27, 62.5, 22, arrow = TRUE) + sg(57, 11, 62.5, 16, arrow = TRUE) + bx(63, 12.5, 88, 25.5) + tx(75.5, 19, "same test: the station\nin a year that the local\nmodel did not see", size = 2.5, h = .5) + tx(1, 1.6, "Passes if the local error is at most 1.2 times the regional error", size = 2.5, col = INK2) +
  # e stations
  head2(94, 37, "e", "Stations test: 200 samples in total")
ye <- c(29, 22, 15, 8); m <- c(1, 2, 4, 8)
for (j in 1:4) p <- p + pt(97 + (seq_len(m[j]) - 1) * 5.4, ye[j], INK, c(5, 3.8, 2.8, 2)[j]) + tx(141, ye[j], c("1 station with 200 samples", "2 stations with 100 each", "4 stations with 50 each", "8 stations with 25 each")[j], size = 2.5)
p <- p + tx(94, 1.6, "Tested on a station that was never used. Largest number tested: 5 to 20", size = 2.5, col = INK2) + sg(1, 98, 179, 98, "#e3e3e3", .3) + sg(1, 41, 179, 41, "#e3e3e3", .3) + sg(91, 102, 91, 157, "#e3e3e3", .3) + sg(91, 1, 91, 38, "#e3e3e3", .3)
save(p, "Figure_2_test_design", 158) }

# ---- Fig. 3 cost of a gap in days -------------------------------------------------------------------------
if (want(3)) {
g <- rd("tables/gap_cost.csv"); g <- g[g$unit == "days", ]; ROW <- c("Tidal Elbe", "Nakdong", "California Delta", "Ohio basin", "Missouri + Kansas", "Upper Colorado", "Elbe in Saxony\n(comparison)")
g$row <- ROW[match(g$system, names(ALL))]; g$ok <- g$rise <= 10 & g$hi < 20; g$info <- !(g$days == "high days" & !g$system %in% c("mk", "dl"))
hm <- function(d, ti, y = TRUE) { z <- g[g$days == d, ]; lev <- rev(ROW[ROW %in% z$row]); z$y <- match(z$row, lev); if (length(lev) == 7) z$y[z$y > 1] <- z$y[z$y > 1] + .18      # a small step above the Elbe in Saxony
  na <- z[!z$info, ]; H <- if (nrow(na)) do.call(rbind, lapply(seq_len(nrow(na)), function(i) { u <- seq(-.8, .8, .2); data.frame(x = na$k[i] + pmax(-.48, u - .48), xe = na$k[i] + pmin(.48, u + .48), y = na$y[i] + pmax(-.47, -u - .47), ye = na$y[i] + pmin(.47, -u + .47)) }))
  p <- ggplot(z, aes(k, y)) + geom_tile(aes(fill = ifelse(info, pmax(pmin(rise, 40), 0), NA)), colour = "white", linewidth = .9)
  if (nrow(na)) p <- p + geom_segment(data = H, aes(x = x, xend = xe, y = y, yend = ye), colour = "#cfcfcf", linewidth = .25) + geom_label(data = na, aes(label = minus(sprintf(ifelse(rise > 99.5, "%.0f", "%.1f"), rise))), size = TX, colour = INK2, fill = "#f4f4f4", label.size = 0, label.padding = unit(.5, "mm"), family = FONT)
  if (length(lev) == 7) p <- p + geom_hline(yintercept = 1.59, colour = INK, linewidth = .4)
  p + geom_text(data = z[z$info, ], aes(label = minus(sprintf(ifelse(rise > 99.5, "%.0f", "%.1f"), rise)), colour = ifelse(rise > 21, "white", INK)), size = TX + .1) +
    geom_text(data = z[z$info & !z$ok, ], aes(x = k + .38, y = y + .26, label = "\u00d7", colour = ifelse(rise > 21, "white", INK)), size = 3.4, fontface = "bold") + scale_colour_identity() +
    scale_fill_gradientn(colours = SEQ, limits = c(0, 40), na.value = "#f4f4f4", breaks = c(0, 10, 20, 30, 40), labels = c("0", "10", "20", "30", "40 or more"), name = "Error rise, %  ") + scale_x_continuous(breaks = 1:5, expand = c(0, 0)) + scale_y_continuous(breaks = sort(unique(z$y)), labels = lev, expand = c(0, 0)) +
    labs(x = "Gap, days", y = NULL, title = ti) + theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.ticks = element_blank(), axis.text.y = if (y) element_text(colour = INK, size = 8.5) else element_blank(), legend.key.height = unit(2.4, "mm"), legend.key.width = unit(16, "mm")) }
key <- canvas(9) + bx(1, 1, 7, 7, "#6aabf1", NA) + tx(5.7, 5.2, "\u00d7", size = 3.4, face = "bold", h = .5) + tx(9, 4, "fails the rule: the rise must be at most 10 %, and the\nupper 95 % limit below 20 %", size = 2.75) + bx(100, 1, 106, 7, "#f4f4f4", NA)
for (u in seq(-6, 6, 1.5)) key <- key + sg(100 + max(0, u), 1 + max(0, -u), 100 + min(6, 6 + u), 1 + min(6, 6 - u), "#c4c4c4", .25)
key <- key + tx(108, 4, "not informative: the model is poor on these days\neven without a gap", size = 2.75)
p <- hm("all days", "a  All days") + (hm("normal days", "b  Normal days") + hm("high days", "c  High-turbidity days", FALSE)) + key + plot_layout(ncol = 1, heights = c(7.2, 6, 1.1), guides = "collect") & theme(legend.position = "top", legend.justification = "left")
save(p, "Figure_3_cost_of_gap", 140) }

# ---- Fig. 4 trade-off between gap and number of samples ----------------------------------------------------------------
if (want(4)) {
a <- subset(rd("tables/ex_curves.csv"), model == "rf"); b0 <- subset(a, n == 50 & k == 0); a$rel <- a$rmse / b0$rmse[match(a$system, b0$system)]; a$s <- f(a$system); a$gap <- factor(a$k, 0:3, c("same day", "1 day", "2 days", "3 days"))
pa <- ggplot(a, aes(n, rel, colour = gap, shape = gap)) + geom_hline(yintercept = 1, colour = INK2, linewidth = .35, linetype = 2) + geom_line(linewidth = .6) + geom_point(size = 1.5) + facet_wrap(~s, nrow = 2) + scale_x_log10(breaks = c(25, 50, 100, 200, 400, 800)) +
  scale_colour_manual(values = GAP, name = "Gap between sample and image") + scale_shape_manual(values = c(16, 17, 15, 18), name = "Gap between sample and image") + theme(panel.spacing = unit(3, "mm")) + labs(x = "Number of training samples (log scale)", y = "Error, relative to 50 same-day samples", title = "a  Error falls with more samples and rises with the gap")
r <- subset(rd("tables/ex_rates.csv"), model == "rf" & k == 2); TOP <- 16; r$side <- c(te = "below", nk = "below", dl = "right", oh = "right", mk = "right", uc = "left")[r$system]                                        # place of the label
r$panel <- factor(r$n0, c(50, 200), c("50 same-day samples", "200 same-day samples")); r$reached <- is.finite(r$observed); r$y <- ifelse(r$reached, r$observed, r$max_tested); r$hi2 <- pmin(r$hi, TOP); r$lab <- ifelse(r$reached, SYS[r$system], paste0(SYS[r$system], ":\nmore than 4"))
band <- data.frame(x = c(.9, 4.2)); band$lo <- band$x / 1.5; band$hi <- band$x * 1.5
pb <- ggplot(r, aes(predicted, y)) + geom_ribbon(data = band, aes(x = x, ymin = lo, ymax = hi), inherit.aes = FALSE, fill = "#ebebeb") + geom_line(data = data.frame(x = c(.9, 4.2)), aes(x, x), inherit.aes = FALSE, colour = INK2, linewidth = .35, linetype = 2) + geom_linerange(data = r[r$reached, ], aes(ymin = lo, ymax = hi2), colour = INK2, linewidth = .4) +
  geom_segment(data = r[!r$reached, ], aes(xend = predicted, yend = y * 1.7), colour = INK2, linewidth = .4, arrow = arrow(length = unit(1.4, "mm"))) + geom_segment(data = r[r$reached & r$hi > TOP, ], aes(xend = predicted, y = 12, yend = 16), colour = INK2, linewidth = .4, arrow = arrow(length = unit(1.4, "mm"))) + geom_point(size = 1.9, colour = INK) +
  geom_text(data = r[r$side == "below", ], aes(y = lo * .86, label = lab), size = TX, vjust = 1) + geom_text(data = r[r$side == "right", ], aes(x = predicted * 1.035, y = y * ifelse(system %in% c("oh", "mk") & n0 == 200, .85, 1), label = lab), size = TX, hjust = 0) + geom_text(data = r[r$side == "left", ], aes(x = predicted * .965, label = lab), size = TX, hjust = 1, lineheight = .9) +
  facet_wrap(~panel, nrow = 1) + scale_x_log10(breaks = c(1, 1.5, 2, 3)) + scale_y_log10(breaks = c(1, 2, 4, 8, 16)) + coord_cartesian(xlim = c(1, 4), ylim = c(.68, 17)) + labs(x = "Predicted from the change of the river and the model error (log scale)", y = "Found (log scale)", title = "b  Samples with a 2-day gap that replace one same-day sample")
save(pa / pb + plot_layout(heights = c(1.55, 1)), "Figure_4_samples_vs_gap", 200) }

# ---- Fig. 5 field plans ---------------------------------------------------------------------------------------------------
if (want(5)) {
z <- subset(rd("tables/ex_overpass.csv"), model == "rf" & T == 1); u <- subset(z, plan == "unplanned" & w == 0); z$rel <- z$rmse / u$rmse[match(z$system, u$system)]; z$s <- f(z$system)
PL <- c("unplanned visits", "visits on overpass days", "visits on clear overpass days (best case: perfect forecast)"); z$p <- factor(z$plan, c("unplanned", "pass", "clear"), PL)
p <- ggplot(z, aes(w, rel, colour = p, shape = p)) + geom_hline(yintercept = 1, colour = INK, linewidth = .4, linetype = 2) + geom_line(data = subset(z, plan != "clear"), linewidth = .65) + geom_point(size = 2.3) + geom_text(data = data.frame(s = f("te")), aes(x = 3.25, y = 1.012, label = "baseline: unplanned, same day"), inherit.aes = FALSE, hjust = 1, vjust = 0, size = 2.6, colour = INK2) + facet_wrap(~s, nrow = 2) +
  scale_colour_manual(values = PLAN, name = NULL) + scale_shape_manual(values = c(16, 17, 15), name = NULL) + scale_x_continuous(breaks = 0:3, labels = c("same day", "\u00b11", "\u00b12", "\u00b13"), expand = expansion(add = .35)) + scale_y_continuous(breaks = seq(.6, 1, .1), limits = c(.64, 1.05)) + theme(panel.spacing = unit(3, "mm")) +
  labs(x = "Time window between field sample and image, days", y = "Error, relative to the baseline")
save(p, "Figure_5_field_plans", 114) }

# ---- Fig. 6 how many samples, how many stations -------------------------------------------------------------------
if (want(6)) {
l <- rd("tables/local_pairs.csv"); l$s <- f(l$system); l$ok <- l$ratio <= 1.2; m <- rd("tables/number_of_stations.csv"); m$s <- f(m$system); RN <- "5\u201395 % of the random draws"
base <- function(d, x) ggplot(d, aes(.data[[x]], ratio)) + geom_ribbon(aes(ymin = q05, ymax = q95, alpha = RN), fill = "#8f8f8f") + scale_alpha_manual(values = .28, name = NULL) + geom_hline(yintercept = 1, colour = INK2, linewidth = .3) + geom_line(colour = INK, linewidth = .6) + facet_wrap(~s, nrow = 2) + theme(panel.spacing = unit(3, "mm"), legend.key.height = unit(3.2, "mm"), legend.key.width = unit(8, "mm"))
pa <- base(l, "n") + geom_hline(yintercept = 1.2, colour = INK, linewidth = .4, linetype = 2) + geom_point(aes(fill = ok), shape = 21, size = 2.1, colour = INK, stroke = .5) + scale_fill_manual(values = c("FALSE" = "white", "TRUE" = INK), breaks = c("TRUE", "FALSE"), labels = c("median passes the limit of 1.2 (dashed line)", "median does not pass"), name = NULL) +
  guides(fill = guide_legend(order = 1, keywidth = unit(4, "mm")), alpha = guide_legend(order = 2)) + geom_text(data = data.frame(s = f(c("te", "nk"))), aes(x = 5, y = 3.2, label = c("easy limit: the regional\nmodel is weak (R\u00b2 0.36)", "regional model of moderate\nquality (R\u00b2 0.44)")), hjust = 0, vjust = 1, size = 2.6, colour = INK2, lineheight = .95) +
  scale_x_log10(breaks = c(5, 10, 20, 50, 100)) + scale_y_log10(breaks = c(.8, 1, 1.5, 2, 3)) + labs(x = "Number of local samples (log scale)", y = "Local error / regional error (log scale)", title = "a  About 50 local samples come close to the regional model in five systems, up to 100 on the Nakdong")
pb <- base(m, "m") + geom_point(size = 1.8, colour = INK) + scale_x_log10(breaks = c(1, 2, 5, 10, 20)) + scale_y_log10(breaks = c(1, 1.5, 2, 2.5)) + labs(x = "Number of stations that share 200 samples (log scale)", y = "Error / regional error (log scale)", title = "b  The same 200 samples are worth more when they come from more stations")
save(pa / pb, "Figure_6_samples_and_stations", 200) }

# ---- Fig. 7 the sampling guide ---------------------------------------------------------------------------------------
if (want(7)) {
card <- function(x, y, w, h, ti, l, ev, fill = "white", col = "#bdbdbd") list(bx(x, y, x + w, y + h, fill, col), tx(x + 2.5, y + h - 2.6, ti, size = 3, face = "bold", v = 1), tx(x + 2.5, y + h - 7.6, l, size = 2.7, v = 1), tx(x + 2.5, y + 2, ev, size = 2.55, v = 0, col = INK2, face = "italic"))
ask <- function(y, l) list(bx(1, y, 54, y + 22, BAND, NA), tx(27.5, y + 11, l, size = 3, face = "bold", h = .5))
p <- canvas(196) + head2(1, 192, "a", "Which time window between field sample and image should the field programme accept?") +
  ask(164, "Can you visit on overpass\ndays with a clear sky?") + sg(54, 175, 72, 175, arrow = TRUE) + tx(62, 177.6, "yes", h = .5, size = 2.9) + card(73, 164, 106, 22, "Use same-day samples (best choice)", "Follow the weather forecast. If the image is cloudy after all,\nkeep the sample and use the windows below.", "Lowest error in 6 of 6 systems, but tested with a perfect forecast", "#e6f3ee", PLAN[3]) +
  sg(27.5, 164, 27.5, 156.6, arrow = TRUE) + tx(29.5, 160.5, "no", size = 2.9) + ask(134, "Does turbidity change very\nfast, as on the Upper\nColorado?") + sg(54, 145, 72, 145, arrow = TRUE) + tx(62, 147.6, "yes", h = .5, size = 2.9) + card(73, 134, 106, 22, "Accept \u00b11 day from the start", "Prefer the same day where you can: two fast stations\nfailed even at 1 day.", "Rests on 1 system (Upper Colorado)", "white", GAP[2]) +
  sg(27.5, 134, 27.5, 126.6, arrow = TRUE) + tx(29.5, 130.5, "no", size = 2.9) + ask(104, "How much data\ndo you have?") + sg(54, 115, 64, 115) + sg(64, 118.5, 64, 91, INK2) + sg(64, 118.5, 72, 118.5, arrow = TRUE) + sg(64, 91, 72, 91, arrow = TRUE) +
  bx(73, 111, 97, 126, "#dcebfc", NA) + tx(85, 118.5, "first year of\nmonitoring", h = .5, size = 2.8, face = "bold") + sg(97, 118.5, 101, 118.5, arrow = TRUE) + card(102, 107, 77, 21, "Accept \u00b12 days", "More samples outweigh the added error.", "Smallest window within 3 % of the best:\n5 of 6 systems", "white", GAP[3]) +
  bx(73, 84, 97, 99, "#dcebfc", NA) + tx(85, 91.5, "larger data set\n(about 4 years)", h = .5, size = 2.8, face = "bold") + sg(97, 91.5, 101, 91.5, arrow = TRUE) + card(102, 81, 77, 21, "Accept \u00b11 day", "A wider window brings no clear gain.", "Smallest window within 3 % of the best:\n5 of 6 systems (Delta: \u00b12)", "white", GAP[2]) +
  sg(1, 76, 179, 76, "#e3e3e3", .3) + head2(1, 71, "b", "Rules for every programme") +
  tx(1, 65, "Number of samples", size = 2.9, face = "bold", col = GAP[1]) + card(1, 39, 57.5, 23, "50 local samples", "Up to 100 if the satellite signal\nis weak.", "50: 5 of 6 systems; 100: 6 of 6") +
  tx(61.7, 65, "Spatial coverage", size = 2.9, face = "bold", col = GAP[1]) + card(61.7, 39, 57.5, 23, "4 to 8 stations", "More in a branching system.", "4 of 6 systems; Delta 15; Ohio open") +
  tx(122.4, 65, "Model transferability", size = 2.9, face = "bold", col = GAP[1]) + card(122.4, 39, 56.6, 23, "No model of another river", "Do not use it without local\nsamples to check it.", "Failed in 27 of 30 transfers") +
  tx(1, 34.5, "Special conditions", size = 2.9, face = "bold", col = GAP[1]) + card(1, 8.5, 88, 23, "Tidal water: aim for the hour of the image", "A gap of 2 hours failed in the tidal Elbe, but not in the\nCalifornia Delta.", "Tested in 2 systems, needed in 1") +
  card(91, 8.5, 88, 23, "High-turbidity days: same-day samples only", "A gap of 1 day already failed where the model works on\nthese days.", "2 of 2 informative systems") +
  tx(1, 3.6, "In raw units (peaks count more), after about 4 years: prefer same-day samples from visits planned on overpass days in fast muddy rivers (Fig. S5).\nLimits: six systems, daily mean turbidity, one visit every 14 days at 5 stations, random forest, errors on the log scale.", size = 2.6, col = INK2)
save(p, "Figure_7_sampling_guide", 203) }

# ---- Fig. S1 accuracy without a gap ---------------------------------------------------------------------
if (want(11)) {
a <- rd("tables_private/accuracy_pairs_PRIVATE.csv"); a$s <- f(a$system); r2 <- function(o, p) 1 - sum((o - p)^2) / sum((o - mean(o))^2)
h <- do.call(rbind, lapply(split(a, a$s), function(z) data.frame(s = z$s[1], n = nrow(z), R2 = r2(z$log_obs, z$log_pred)))); h$lab <- sprintf("R\u00b2 = %.2f\nn = %s", h$R2, formatC(h$n, big.mark = ",", format = "d")); print(h, row.names = FALSE)
br <- log(c(1, 10, 100, 1000)); lim <- log(c(.7, 5000))
pa <- ggplot(a, aes(log_obs, log_pred)) + geom_hex(bins = 38) + geom_abline(colour = INK, linewidth = .55, linetype = 2) + geom_text(data = h, aes(x = log(.95), y = log(4200), label = lab), hjust = 0, vjust = 1, size = TX, lineheight = .95, colour = INK) + facet_wrap(~s, nrow = 2) +
  scale_fill_gradientn(colours = c("#dcdcdc", "#9a9a9a", "#4a4a4a", "#101010"), trans = "log10", name = "Pairs per cell") + scale_x_continuous(breaks = br, labels = c("1", "10", "100", "1000")) + scale_y_continuous(breaks = br, labels = c("1", "10", "100", "1000")) + coord_equal(xlim = lim, ylim = lim, expand = FALSE) +
  theme(legend.key.height = unit(2, "mm"), legend.key.width = unit(9, "mm")) + labs(x = "Observed turbidity (unit of each station, FNU or NTU, log scale)", y = "Predicted turbidity (log scale)", title = "a  Predicted and observed turbidity, station and year both unseen")
b <- do.call(rbind, lapply(split(a, list(a$station, a$system), drop = TRUE), function(z) data.frame(system = z$system[1], station = z$station[1], R2 = r2(z$log_obs, z$log_pred)))); b$s <- factor(SYS[b$system], rev(SYS)); print(b[b$R2 < 0, ], digits = 2, row.names = FALSE)
LOW <- -1.25; b$out <- b$R2 < LOW; b$x <- pmax(b$R2, LOW)
pb <- ggplot(b, aes(x, s)) + geom_vline(xintercept = 0, colour = INK2, linewidth = .3) + geom_point(data = b[!b$out, ], size = 1.5, shape = 21, fill = "#8a8a8a", colour = "white", stroke = .25, alpha = .9, position = position_jitter(height = .16, width = 0, seed = 2)) +
  geom_point(data = data.frame(x = h$R2, s = factor(h$s, rev(SYS))), shape = 23, size = 2.9, fill = "white", colour = INK, stroke = .8) + geom_segment(data = b[b$out, ], aes(x = LOW + .09, xend = LOW, yend = s), arrow = arrow(length = unit(1.3, "mm")), linewidth = .4, colour = INK) +
  geom_text(data = b[b$out, ], aes(x = LOW + .12, label = sprintf("%s: %s", station, minus(sprintf("%.1f", R2)))), hjust = 0, size = TX) + scale_x_continuous(breaks = seq(-.8, .8, .4), labels = minus(sprintf("%.1f", round(seq(-.8, .8, .4), 1))), limits = c(LOW, 1)) +
  labs(x = "R\u00b2 inside one station (dots) and in the whole system (open diamonds)", y = NULL, title = "b  Inside a single station, R\u00b2 is often lower than in the whole system") + theme(axis.text.y = element_text(colour = INK, size = 8))
save(pa / pb + plot_layout(heights = c(2.55, 1)), "Figure_S1_model_accuracy", 190) }

# ---- Fig. S2 can the cost be predicted? --------------------------------------------------------------------------
if (want(12)) {
g <- rd("tables/gap_cost.csv"); r <- rd("tables/ratio_2days.csv"); z <- merge(r, g[g$unit == "days" & g$days == "all days" & g$k == 2, ]); z$lab <- ALL[z$system]; z$comp <- z$system == "sx"
pa <- ggplot(z, aes(ratio, rise)) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + annotate("text", x = .24, y = 11, label = "limit of 10 %", size = 2.5, hjust = 0, colour = INK2, family = FONT) + geom_linerange(aes(ymin = lo, ymax = hi), colour = INK2, linewidth = .4) + geom_point(aes(fill = comp), shape = 21, size = 2.2, colour = INK, stroke = .5) +
  geom_text(data = z[z$system %in% c("dl", "mk", "te"), ], aes(x = ratio + .02, y = rise - ifelse(system == "te", 1.2, 0), label = lab), hjust = 0, size = TX) + geom_text(data = z[z$system %in% c("uc", "oh", "sx"), ], aes(x = ratio - .02, y = rise + ifelse(system == "oh", -1.4, ifelse(system == "sx", 1.2, 0)), label = lab), hjust = 1, size = TX) + geom_text(data = z[z$system == "nk", ], aes(x = ratio + .02, y = 1.6, label = lab), hjust = 0, size = TX) +
  scale_fill_manual(values = c(INK, "white"), guide = "none") + scale_x_continuous(limits = c(.22, 1.5), breaks = seq(.4, 1.4, .2)) + scale_y_continuous(breaks = seq(0, 20, 5), limits = c(-2.5, 23)) + labs(x = "Change of turbidity in 2 days / model error without a gap", y = "Error rise at a 2-day gap, %", title = "a  Whole systems, exploratory: the cost grows when the river changes more than the model error")
t <- rd("tables/four_tests.csv"); t$s <- f(t$system); w <- t[t$station == "ALL", ]; key <- c("predicted before the test (band: \u00b15 points)", "found")
pb <- ggplot(w, aes(k)) + geom_ribbon(aes(ymin = predicted - 5, ymax = predicted + 5), fill = "#e6e6e6") + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_line(aes(y = predicted, linetype = key[1]), colour = INK2, linewidth = .55) + geom_line(aes(y = observed, linetype = key[2]), colour = INK, linewidth = .6) +
  geom_linerange(aes(ymin = lo, ymax = hi), colour = INK, linewidth = .4) + geom_point(aes(y = observed), size = 1.6, colour = INK) + facet_wrap(~s, nrow = 2) + scale_linetype_manual(values = c(2, 1), breaks = key, name = NULL) + labs(x = "Gap, days", y = "Error rise, %", title = "b  Whole systems, four tests: about right at\n    2 days, but too low on the Upper Colorado")
q <- t[t$station != "ALL" & t$k == 2, ]; rh <- do.call(rbind, lapply(split(q, q$system), function(v) data.frame(system = v$system[1], rho = cor(v$ratio, v$observed, method = "spearman")))); rh$s <- f(rh$system); print(rh)
rng <- c(-6, 46); lb <- q[q$station %in% c("GreenRiverUT", "StateLine"), ]; lb$l <- c(GreenRiverUT = "Green River", StateLine = "State Line")[lb$station]; print(lb[c("station", "predicted", "observed")])
lb$x <- c(GreenRiverUT = 20, StateLine = -5)[lb$station]; lb$y <- lb$observed + c(GreenRiverUT = 0, StateLine = -7)[lb$station]
pc <- ggplot(q, aes(predicted, observed)) + geom_abline(colour = INK2, linewidth = .35, linetype = 2) + geom_segment(data = lb, aes(x = ifelse(station == "StateLine", 12, x - .5), y = y, xend = predicted + ifelse(station == "StateLine", -1, 1), yend = observed), colour = INK2, linewidth = .3) + geom_point(size = 2, shape = 21, fill = INK, colour = "white", stroke = .3) + geom_text(data = lb, aes(x = x, y = y, label = l), size = 2.5, hjust = 0) +
  geom_text(data = rh, aes(x = 45, y = -5, label = paste("rank correlation", minus(sprintf("%.2f", rho)))), hjust = 1, vjust = 0, size = 2.6) + facet_wrap(~s, nrow = 2) + coord_equal(xlim = rng, ylim = rng, expand = FALSE) + labs(x = "Predicted error rise at a 2-day gap, %", y = "Found, %", title = "c  Single stations, four tests:\n    their order was not predicted")
save(pa / (pb + pc + plot_layout(widths = c(1.12, 1))) + plot_layout(heights = c(1, 1.75)), "Figure_S2_prediction_of_cost", 190) }

# ---- Fig. S3 gap in hours ----------------------------------------------------------------------------------------------
if (want(13)) {
h <- rd("tables/gap_cost.csv"); h <- h[h$unit == "hours", ]; h$x <- factor(h$k)
dr <- function(z, ti, leg) ggplot(z, aes(x, rise, shape = lab, linetype = lab, group = lab)) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + geom_linerange(aes(ymin = lo, ymax = hi), colour = INK2, linewidth = .4, linetype = 1, position = position_dodge(.25)) +
  geom_line(colour = INK, linewidth = .5, position = position_dodge(.25)) + geom_point(fill = "white", colour = INK, size = 1.8, stroke = .5, position = position_dodge(.25)) + scale_shape_manual(values = c(19, 21), name = NULL) + scale_linetype_manual(values = c(1, 3), name = NULL) + coord_cartesian(ylim = c(0, 24)) + labs(x = "Gap, hours", y = "Error rise, %", title = ti)
u <- h[h$days == "all days", ]; u$lab <- factor(ALL[u$system], c("Tidal Elbe", "California Delta")); v <- h[h$system == "dl" & h$days != "all days", ]; v$lab <- factor(v$days, c("high days", "normal days"), c("high-turbidity days", "normal days"))
save(dr(u, "a  All days") + dr(v, "b  California Delta by type of day"), "Figure_S3_gap_in_hours", 78) }

# ---- Fig. S4 the prediction without the shared model error (post hoc) ------------------------------------------------------
if (want(14)) {
d <- rd("tables/check_coupling_data.csv"); d$lab <- ALL[d$system]; d$comp <- d$system == "sx"; L <- rd("tables/check_coupling_loso.csv"); L$lab <- ALL[L$system]
rk <- function(x, y) paste("rank correlation", sprintf("%.2f", cor(x, y, method = "spearman")))
sc <- function(x, y, xl, yl, ti, ax) ggplot(d, aes(.data[[x]], .data[[y]])) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_point(aes(fill = comp), shape = 21, size = 2, colour = INK, stroke = .5) + geom_text_repel(aes(label = lab), size = 2.5, seed = 11, bg.color = "white", bg.r = .15, ylim = c(NA, NA), force = 3, box.padding = .5, min.segment.length = .3, segment.size = .25, segment.colour = INK2) +
  scale_fill_manual(values = c(INK, "white"), guide = "none") + scale_x_continuous(expand = expansion(mult = c(.12, .12))) + scale_y_continuous(expand = expansion(mult = c(.18, .1))) + labs(x = xl, y = yl, title = ti, subtitle = rk(d[[x]], d[[y]])) + theme(plot.subtitle = element_text(size = 8, colour = INK2))
q <- rbind(data.frame(L[c("system", "lab", "found")], pred = L$ratio_rule, r = "change / model error"), data.frame(L[c("system", "lab", "found")], pred = L$change_alone, r = "change alone")); e <- tapply(abs(q$pred - q$found), q$r, mean); q$r <- sprintf("%s (mean miss %.1f)", q$r, e[q$r])
pc <- ggplot(q, aes(pred, found)) + geom_abline(colour = INK2, linewidth = .3, linetype = 2) + geom_line(aes(group = system), colour = "#cfcfcf", linewidth = .3) + geom_point(aes(shape = r), size = 2, colour = INK, fill = "white", stroke = .5) + scale_shape_manual(values = c(24, 19), name = NULL) + coord_cartesian(xlim = c(-1, 36), ylim = c(-1, 36)) +
  annotate("text", x = 22, y = 18, label = "Upper Colorado", size = 2.5, family = FONT) + labs(x = "Predicted for the system left out, %", y = "Found, %", title = "c  Each system left out once") + guides(shape = guide_legend(ncol = 1, keywidth = unit(3, "mm"))) + theme(legend.key.height = unit(3.5, "mm"))
save(sc("change", "rise", "Change of turbidity in 2 days (log units)", "Error rise at a 2-day gap, %", "a  Change alone, no model error") + sc("change", "added", "Change of turbidity in 2 days (log units)", "Added squared error (log units)", "b  Added error, not divided") + pc, "Figure_S4_prediction_without_model_error", 78) }

# ---- Fig. S5 main results in raw turbidity units (post hoc) ------------------------------------------------------------------
if (want(15)) {
SC <- c(log = "log scale (main text)", mae = "raw units, mean absolute error", rmse = "raw units, root mean squared error"); COLS <- scale_linetype_manual(values = c(1, 2, 3), name = NULL)
g <- rd("tables/check_raw_gap.csv"); g$s <- f(g$system); g$m <- factor(SC[g$scale], SC)
st <- list(scale_shape_manual(values = c(19, 22, 24), name = NULL), scale_linetype_manual(values = c("solid", "22", "12"), name = NULL), theme(panel.spacing = unit(3, "mm"), legend.key.width = unit(9, "mm")))
pa <- ggplot(g, aes(k, rise, shape = m, linetype = m, group = m)) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + geom_linerange(aes(ymin = lo, ymax = hi), colour = "#9a9a9a", linewidth = .35, linetype = 1, position = position_dodge(.3)) + geom_line(colour = INK, linewidth = .45, position = position_dodge(.3)) +
  geom_point(size = 1.7, fill = "white", colour = INK, stroke = .45, position = position_dodge(.3)) + facet_wrap(~s, nrow = 2) + st + labs(x = "Gap, days", y = "Error rise, %", title = "a  Cost of a gap")
z <- rd("tables/check_raw_plans.csv"); z <- z[z$T %in% c(1, 4) & z$plan == "unplanned", ]; z$s <- f(z$system); z$m <- factor(SC[z$scale], SC); z$y <- factor(z$T, c(1, 4), c("after 1 year", "after 4 years"))
pb <- ggplot(z, aes(w, rel, shape = m, linetype = m, group = m)) + geom_hline(yintercept = 1, colour = INK2, linewidth = .3) + geom_line(colour = INK, linewidth = .45) + geom_point(size = 1.7, fill = "white", colour = INK, stroke = .45) + facet_grid(y ~ s) + st + scale_x_continuous(breaks = 0:3, labels = c("0", "\u00b11", "\u00b12", "\u00b13"), expand = expansion(add = .3)) +
  theme(strip.text.x = element_text(size = 8), strip.text.y = element_text(size = 8), panel.spacing = unit(2.5, "mm")) + labs(x = "Accepted time window, days (unplanned visits every 14 days at 5 stations)", y = "Error, relative to same day only", title = "b  Gain of a wider time window")
save(pa / pb + plot_layout(heights = c(1.15, 1), guides = "collect") & theme(legend.position = "top", legend.justification = "left"), "Figure_S5_raw_units", 205) }
