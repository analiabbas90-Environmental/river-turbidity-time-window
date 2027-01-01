# =============================================================================
# 03_paper_figures.R
#
# Purpose : all figures of paper 2: Figures 1-7 (main text) and S1-S5 (supplement). No model is trained here.
# Size    : 190 mm wide (two-column width of Elsevier), text of about 7 pt or larger, PNG 600 dpi and vector PDF
# Input   : tables\*.csv and tables_private\*.csv from 02_collect_tables.py, tables\check_*.csv from
#           05_post_hoc_checks.R, tables\ex_*.csv (copied from exchange_rate\tables), data\*.geojson,
#           data\img\*.png, data\map_frames.csv, data\chips.csv and data\film.csv from 06_map_images.py
# Output  : figures\Figure_1_... to Figure_7_..., Figure_S1_... to Figure_S5_...
# Packages: ggplot2, patchwork, ggrepel, ragg, sf, png
# Colours : one fixed colour per river system in all figures, from cool (turbidity changes slowly) to warm (fast);
#           darkness = time gap (dark = same day); violet = visits planned on overpass days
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
GAP <- c("#1d3557", "#3f6f9f", "#7fb0d3", "#b9d7ea"); PLAN <- c("#6f6f6f", "#a06be0", "#4a1d96")
RIV <- c(te = "#2b4c9b", nk = "#2fa3d6", dl = "#12876a", oh = "#e3ad12", mk = "#d9481c", uc = "#8f1d4f", sx = "#8c8c8c")      # checked for colour-blind readers
SEQ <- c("#fdf6e3", "#fbe3b0", "#f8c471", "#ee9a4d", "#d96a3a", "#b0402f", "#7f2230")                                          # cost of a gap
mixc <- function(a, b, w) { m <- col2rgb(a) * (1 - w) + col2rgb(b) * w; rgb(t(m), maxColorValue = 255) }                       # mix two colours
ramp4 <- function(col) { h <- convertColor(t(col2rgb(col)) / 255, "sRGB", "Luv"); H <- atan2(h[3], h[2]) * 180 / pi; C <- sqrt(h[2]^2 + h[3]^2); hcl(H, pmin(C, c(70, 90, 75, 45)), c(28, 48, 67, 82), fixup = TRUE) }
update_geom_defaults("text", list(family = FONT)); update_geom_defaults("text_repel", list(family = FONT))
theme_set(theme_minimal(base_size = 8.5, base_family = FONT) + theme(text = element_text(colour = INK), axis.text = element_text(colour = INK2, size = 8), axis.ticks = element_line(colour = "#9a9a9a", linewidth = .25), axis.ticks.length = unit(.8, "mm"),
  axis.title = element_text(size = 8), panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = "#ececec", linewidth = .25),
  strip.text = element_text(face = "bold", size = 8.5, hjust = 0), plot.title = element_text(face = "bold", size = 9.5), plot.title.position = "plot",
  legend.position = "top", legend.justification = "left", legend.title = element_text(size = 8), legend.text = element_text(size = 8),
  legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(1, "mm"), legend.key.width = unit(6, "mm"), panel.spacing.x = unit(2.5, "mm")))
# colour of a facet: coloured bar on top and a very light tint behind the data
paint <- function(x0 = -Inf, y0 = -Inf, tint = .93, keep = names(SYS)) unlist(lapply(keep, function(k) { d <- data.frame(s = factor(SYS[[k]], SYS), x0 = x0, y0 = y0, y1 = Inf)
  list(geom_rect(data = d, aes(xmin = x0, xmax = Inf, ymin = y0, ymax = Inf), inherit.aes = FALSE, fill = RIV[[k]], alpha = 1 - tint, colour = NA), geom_hline(data = d, aes(yintercept = y1), colour = RIV[[k]], linewidth = 1.9)) }), recursive = FALSE)
WG <- theme(panel.grid.major = element_line(colour = "#dadada", linewidth = .25))
f <- function(s) factor(SYS[s], SYS); TX <- 2.75                                                          # TX = text size inside the panels
minus <- function(x) sub("-", "\u2212", x)
save <- function(p, name, h) { ggsave(file.path(out, paste0(name, ".png")), p, width = 190, height = h, units = "mm", dpi = 600, device = ragg::agg_png, bg = "white")
  ggsave(file.path(out, paste0(name, ".pdf")), p, width = 190, height = h, units = "mm", device = cairo_pdf); cat("saved", name, "\n") }

pic <- function(name, x0, x1, y0, y1, pale = 0, cut = 0) { a <- png::readPNG(file.path(root, "data", "img", paste0(name, ".png")))[, , 1:3]; if (cut) { k <- round(nrow(a) * cut / 2); a <- a[(k + 1):(nrow(a) - k), , ] }; annotation_raster(a + (1 - a) * pale, x0, x1, y0, y1, interpolate = TRUE) }   # pale: 0 = as it is, 1 = white; cut = share of rows left out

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
LAB <- rbind(data.frame(s = "te", x = 9.80, y = 53.645, l = "Elbe"), data.frame(s = "nk", x = 129.02, y = 35.62, l = "Nakdong"), data.frame(s = "dl", x = c(-121.42, -121.245), y = c(38.36, 38.06), l = c("Sacramento", "San Joaquin")),
  data.frame(s = "oh", x = c(-86.2, -88.25, -86.1, -83.9, -86.35), y = c(38.4, 39.4, 39.1, 38.15, 36.95), l = c("Ohio", "Wabash", "White", "Kentucky", "Green")),
  data.frame(s = "mk", x = c(-92.9, -96.3), y = c(39.75, 38.6), l = c("Missouri", "Kansas")), data.frame(s = "uc", x = c(-108.15, -107.755, -109.45), y = c(39.6, 39.0, 39.55), l = c("Colorado", "Gunnison", "Green")), data.frame(s = "sx", x = 13.55, y = 51.42, l = "Elbe"))
BAR <- c(te = 10, nk = 25, dl = 10, oh = 100, mk = 100, uc = 50, sx = 25); FR <- rd("data/map_frames.csv"); rownames(FR) <- FR$system

MT <- theme(plot.title = element_text(size = 8.5, margin = margin(b = 1)), plot.subtitle = element_text(size = 8, colour = INK2, margin = margin(b = 1.2)), plot.margin = margin(1, 2, 3, 2))
one <- function(s, tag) { F <- FR[s, ]; crs <- F$crs; xl <- c(F$x0, F$x1); yl <- c(F$y0, F$y1); w <- diff(xl); h <- diff(yl); col <- RIV[[s]]; dk <- mixc(col, "black", .35)
  P <- st_transform(st_as_sf(xy[xy$system == s, ], coords = c("lon", "lat"), crs = 4326), crs)
  g <- st_transform(st_read(file.path(root, "data", paste0("water_", s, ".geojson")), quiet = TRUE), crs); g$name[is.na(g$name)] <- ""
  po <- g[g$t == "poly", ]; li <- g[g$t == "line", ]; big <- s %in% c("oh", "mk", "uc", "nk", "sx"); wa <- "#9cc3d9"
  L <- st_transform(st_as_sf(LAB[LAB$s == s, ], coords = c("x", "y"), crs = 4326), crs); lq <- data.frame(st_coordinates(L), l = L$l); pq <- data.frame(st_coordinates(P), lab = P$lab)
  x0 <- xl[1] + (if (s == "mk") .5 else .04) * w; y0 <- yl[1] + .05 * h
  ggplot() + pic(paste0("relief_", s), xl[1], xl[2], yl[1], yl[2], .5) + geom_sf(data = po, fill = if (big) wa else mixc(col, "white", .45), colour = if (big) wa else NA, linewidth = .15) + geom_sf(data = li[li$name %in% SIDE[[s]], ], colour = wa, linewidth = .3) +
    geom_sf(data = li[li$name %in% MAIN[[s]], ], colour = if (big) col else mixc(col, "white", .45), linewidth = if (big) 1.05 else .3) +
    annotate("rect", xmin = x0 - .015 * w, xmax = x0 + BAR[[s]] + .02 * w, ymin = yl[1], ymax = y0 + .1 * h, fill = "white", alpha = .75) +
    annotate("segment", x = x0, xend = x0 + BAR[[s]], y = y0, yend = y0, linewidth = .6, colour = INK) + annotate("text", x = x0, y = y0 + .015 * h, label = paste(BAR[[s]], "km"), size = 2.5, hjust = 0, vjust = 0, colour = INK) +
    geom_point(data = pq, aes(X, Y), shape = 21, size = 2.1, fill = if (s == "sx") "white" else dk, colour = if (s == "sx") INK else "white", stroke = if (s == "sx") .7 else .5) +
    geom_text_repel(data = lq, aes(X, Y, label = l), size = 2.7, fontface = "bold.italic", colour = dk, seed = 1, force = 0, segment.colour = NA, bg.color = "white", bg.r = .15) +
    geom_text_repel(data = pq, aes(X, Y, label = lab), size = 2.5, colour = INK, seed = 3, box.padding = .18, point.padding = .1, min.segment.length = .25, segment.size = .2, segment.colour = INK2, max.overlaps = Inf, bg.color = "white", bg.r = .15) +
    coord_sf(crs = crs, xlim = xl, ylim = yl, expand = FALSE, datum = NA) + labs(x = NULL, y = NULL, title = paste0(tag, "  ", ALL[[s]]), subtitle = paste0(n[[s]], " stations", if (s == "sx") ", comparison" else "")) +
    MT + theme(panel.border = element_rect(fill = NA, colour = col, linewidth = 1.1, linetype = if (s == "sx") 2 else 1)) }
cen <- aggregate(cbind(lon, lat) ~ system, xy, mean); cen$l <- c(sx = "b", te = "c", nk = "d", dl = "e", oh = "f", mk = "g", uc = "h")[cen$system]; cen$comp <- cen$system == "sx"
cen$x <- cen$lon + c(sx = 8, te = -8, oh = 5, mk = 0, uc = -2, dl = -5.5, nk = 6)[cen$system]; cen$y <- cen$lat + c(sx = -6, te = 6, oh = 6, mk = -8, uc = 8, dl = -6, nk = -6)[cen$system]   # letters beside the points
world <- ggplot() + pic("relief_world", -131, 138, 3, 73) + geom_segment(data = cen, aes(lon, lat, xend = x, yend = y), colour = INK, linewidth = .35) + geom_point(data = cen, aes(lon, lat), shape = 21, size = 2, fill = ifelse(cen$comp, "white", RIV[cen$system]), colour = ifelse(cen$comp, INK, "white"), stroke = .5) +
  geom_point(data = cen, aes(x, y), shape = 21, size = 5.2, fill = ifelse(cen$comp, "white", RIV[cen$system]), colour = ifelse(cen$comp, INK, "white"), stroke = .5) + geom_text(data = cen, aes(x, y, label = l), size = 2.9, fontface = "bold", colour = ifelse(cen$system %in% c("sx", "oh", "nk"), INK, "white")) +
  coord_sf(xlim = c(-131, 138), ylim = c(3, 73), expand = FALSE, datum = NA) + labs(x = NULL, y = NULL, title = "a  Six systems on three continents", subtitle = "Letters: maps b to h. White circle: Elbe in Saxony, not one of the six") + MT
CP <- rd("data/chips.csv"); mon <- function(d) { d <- as.Date(d); paste(as.integer(format(d, "%d")), month.abb[as.integer(format(d, "%m"))], format(d, "%Y")) }
CN <- c(te = "Pagensand", nk = "Changam", dl = "Decker", oh = "Hazleton", mk = "Randolph", uc = "State Line")
SW <- 29.4; SH <- 24.2; ST <- 30.5; LM <- 0                                                              # picture size and step, mm
p <- ggplot() + coord_fixed(xlim = c(0, 182), ylim = c(0, 70.5), expand = FALSE, clip = "off") + theme_void(base_family = FONT) + theme(plot.margin = margin(0, 2, 0, 2)) +
  annotate("text", x = 0, y = 68.6, label = "i  The same place, a few days later", size = 3, fontface = "bold", hjust = 0, colour = INK)
for (i in 1:6) { k <- CP$system[i]; x <- LM + (i - 1) * ST; m <- x + SW / 2; col <- RIV[[k]]; dk <- mixc(col, "black", .35); dd <- as.integer(as.Date(CP$date2[i]) - as.Date(CP$date1[i])); fr <- function(y) annotate("rect", xmin = x, xmax = x + SW, ymin = y, ymax = y + SH, fill = NA, colour = col, linewidth = 1.1)
  tag <- function(y, l) annotate("label", x = x + .9, y = y + SH - .9, label = l, size = 2.5, hjust = 0, vjust = 1, family = FONT, colour = "white", fill = "#1c1c1ccc", label.size = 0, label.padding = unit(.7, "mm"), label.r = unit(.6, "mm"))
  p <- p + annotate("text", x = x, y = 64.4, label = SYS[[k]], size = 2.7, hjust = 0, fontface = "bold", colour = dk) + annotate("text", x = x, y = 61.2, label = CN[[k]], size = 2.6, hjust = 0, colour = INK2) + pic(paste0("chip_", k, "_1"), x, x + SW, 35, 35 + SH, cut = 1 - SH / SW) + fr(35) + tag(35, mon(CP$date1[i])) + pic(paste0("chip_", k, "_2"), x, x + SW, 5.2, 5.2 + SH, cut = 1 - SH / SW) + fr(5.2) + tag(5.2, mon(CP$date2[i])) +
    annotate("point", x = m, y = c(35, 5.2) + SH / 2, shape = 21, size = 3, fill = NA, colour = "white", stroke = .8) +
    annotate("segment", x = x + 4, xend = x + 4, y = 34.3, yend = 30.1, colour = dk, linewidth = 1, arrow = grid::arrow(length = unit(1.8, "mm"), type = "closed")) + annotate("text", x = x + 6.6, y = 32.2, label = paste(dd, "days later"), size = 2.7, hjust = 0, colour = INK) +
    annotate("text", x = m, y = 2, label = sprintf("turbidity \u00d7 %.1f", CP$ratio[i]), size = 3.1, fontface = "bold", colour = dk) }
p <- p + annotate("segment", x = LM + 2, xend = LM + 2 + 2 / 5.6 * SW, y = 37, yend = 37, colour = "white", linewidth = .9) + annotate("text", x = LM + 2, y = 37.8, label = "2 km", colour = "white", size = 2.5, hjust = 0, vjust = 0, fontface = "bold")
r1 <- world + one("sx", "b") + plot_layout(widths = c(3.84, 1.02)); r2 <- one("te", "c") + one("nk", "d") + one("dl", "e") + plot_layout(widths = c(1.3, 1.2, 1.5)); r3 <- one("oh", "f") + one("mk", "g") + one("uc", "h")
save(wrap_plots(wrap_elements(full = r1), wrap_elements(full = r2), wrap_elements(full = r3), wrap_elements(full = p), ncol = 1, heights = c(47, 57, 53.5, 73.5)), "Figure_1_study_areas", 231) }

# ---- drawing tools for the two diagrams (units = mm) -----------------------------------------------
canvas <- function(h) ggplot() + coord_cartesian(xlim = c(-1.5, 181.5), ylim = c(-1, h), expand = FALSE) + theme_void(base_family = FONT) + theme(plot.margin = margin(0, 0, 0, 0))
tx <- function(x, y, l, size = TX, col = INK, face = "plain", h = 0, v = .5, ...) annotate("text", x = x, y = y, label = l, size = size, colour = col, fontface = face, hjust = h, vjust = v, lineheight = .95, family = FONT, ...)
sg <- function(x, y, x2, y2, col = INK2, lw = .4, arrow = FALSE) if (arrow) annotate("segment", x = x, y = y, xend = x2, yend = y2, colour = col, linewidth = lw, arrow = grid::arrow(length = unit(1.6, "mm"), type = "closed")) else
  annotate("segment", x = x, y = y, xend = x2, yend = y2, colour = col, linewidth = lw)
bx <- function(x, y, x2, y2, fill = "white", col = "#bdbdbd", lw = .35) annotate("rect", xmin = x, ymin = y, xmax = x2, ymax = y2, fill = fill, colour = col, linewidth = lw)
pt <- function(x, y, fill = INK, size = 2, shape = 21, col = "white", stroke = .35) annotate("point", x = x, y = y, fill = fill, colour = col, size = size, shape = shape, stroke = stroke)
head2 <- function(x, y, tag, l) tx(x, y, paste0(tag, "  ", l), size = 3.15, face = "bold")
po <- function(x, y, fill, col = NA, lw = .3) annotate("polygon", x = x, y = y, fill = fill, colour = col, linewidth = lw)
rr <- function(x, y, x2, y2, fill = "white", col = NA, lw = .35, r = 1.6) { a <- seq(0, pi / 2, length.out = 9); po(c(x2 - r + r * cos(a), x + r + r * cos(a + pi / 2), x + r + r * cos(a + pi), x2 - r + r * cos(a + 3 * pi / 2)), c(y2 - r + r * sin(a), y2 - r + r * sin(a + pi / 2), y + r + r * sin(a + pi), y + r + r * sin(a + 3 * pi / 2)), fill, col, lw) }   # box with round corners
disc <- function(x, y, r, fill, col = NA, lw = .3) { a <- seq(0, 2 * pi, length.out = 49); po(x + r * cos(a), y + r * sin(a), fill, col, lw) }
# small icons; x, y = centre, s = scale (1 = about 8 mm wide)
rot <- function(px, py, x, y, s, a) list(x + s * (px * cos(a) - py * sin(a)), y + s * (px * sin(a) + py * cos(a)))
i_sat <- function(x, y, s = 1, a = -.45, beam = TRUE) { P <- function(px, py, fill, col = NA) { q <- rot(px, py, x, y, s, a); po(q[[1]], q[[2]], fill, col, .25) }; R <- function(a1, b1, a2, b2, ...) P(c(a1, a2, a2, a1), c(b1, b1, b2, b2), ...)
  c(if (beam) list(po(x + s * c(-.5, .5, 3.1, -3.1), y + s * c(-1.6, -1.6, -5.2, -5.2), "#fbe3b0")), list(R(-4.2, -.15, 4.2, .15, INK2)), lapply(c(-4.2, -2.9, 1.7, 3), function(u) R(u, -1, u + 1.2, 1, "#3f6f9f", "white")), list(R(-1.1, -1.25, 1.1, 1.25, "#d9a441", "#7a5a12"), P(c(-.6, .6, .3, -.3), c(-1.25, -1.25, -1.8, -1.8), INK))) }
i_bottle <- function(x, y, s = 1, water = "#8a6d4b") list(po(x + s * c(-1.3, 1.3, 1.3, .55, .55, -.55, -.55, -1.3), y + s * c(-2.4, -2.4, 1, 1.7, 2.4, 2.4, 1.7, 1), "white", INK, .45), po(x + s * c(-1.02, 1.02, 1.02, -1.02), y + s * c(-2.1, -2.1, .2, .2), water), po(x + s * c(-.8, .8, .8, -.8), y + s * c(2.4, 2.4, 3.1, 3.1), "#2b4c9b"))
i_boat <- function(x, y, s = 1) { u <- seq(-4, 4, .2); list(po(x + s * c(-2, .9, .9, -2), y + s * c(.4, .4, 1.9, 1.9), "white", INK, .4), po(x + s * c(-1.5, -.3, -.3, -1.5), y + s * c(.9, .9, 1.5, 1.5), "#7fb0d3"), po(x + s * c(-3.4, 3.8, 2.6, -2.8), y + s * c(.4, .4, -1.2, -1.2), "#d9481c", INK, .4), annotate("segment", x = x + s * 1.9, xend = x + s * 1.9, y = y + s * .4, yend = y + s * 2.8, linewidth = .4, colour = INK),
  annotate("path", x = x + s * u, y = y + s * (-1.5 + .22 * sin(u * 3)), colour = "#3f6f9f", linewidth = .7)) }
i_cloud <- function(x, y, s = 1, col = "#a9b2ba") list(disc(x - 1.2 * s, y - .2 * s, .85 * s, col), disc(x, y + .35 * s, 1.15 * s, col), disc(x + 1.25 * s, y - .1 * s, .9 * s, col), po(x + s * c(-1.2, 1.25, 1.25, -1.2), y + s * c(-1.05, -1.05, 0, 0), col))
i_sun <- function(x, y, s = 1) { a <- (0:7) * pi / 4; list(annotate("segment", x = x + 1.25 * s * cos(a), y = y + 1.25 * s * sin(a), xend = x + 1.8 * s * cos(a), yend = y + 1.8 * s * sin(a), colour = "#e3a008", linewidth = .5), disc(x, y, .95 * s, "#f6c445", "#c98a00")) }
i_gauge <- function(x, y, s = 1, col = "#12876a") { u <- seq(-2.6, 2.6, .2); list(po(x + s * c(-.45, .45, .45, -.45), y + s * c(-2.2, -2.2, 1.2, 1.2), "white", INK, .4), disc(x, y + 1.9 * s, .95 * s, col, INK, .4), annotate("path", x = x + s * u, y = y + s * (-1.4 + .2 * sin(u * 3)), colour = "#3f6f9f", linewidth = .7)) }

# ---- Fig. 2 design of the tests, as a storyboard ----------------------------------------------------------------------
if (want(2)) {
FM <- rd("data/film.csv"); pic2 <- function(name, x, y, w, col = "white", lw = .8) list(pic(name, x, x + w, y, y + w), bx(x, y, x + w, y + w, NA, col, lw))
brace <- function(x, x2, y, l, size = 2.6) list(sg(x, y, x2, y, INK, .45), sg(x, y, x, y - 1.6, INK, .45), sg(x2, y, x2, y - 1.6, INK, .45), sg((x + x2) / 2, y, (x + x2) / 2, y + 1.3, INK, .45), tx((x + x2) / 2, y + 3, l, size = size, h = .5))
flow <- function(x, x2, y) annotate("segment", x = x, xend = x2, y = y, yend = y, colour = "#44546a", linewidth = .8, arrow = grid::arrow(length = unit(2, "mm"), type = "closed"))
# river shapes from the maps, fitted into a box
shape <- function(s, nm, x, y, w, h, tol) { g <- st_read(file.path(root, "data", paste0("water_", s, ".geojson")), quiet = TRUE); F <- rd("data/map_frames.csv"); crs <- F$crs[F$system == s]; g <- st_transform(g[g$t == "line" & g$name %in% nm, ], crs)
  S <- st_coordinates(st_transform(st_as_sf(rd("tables/stations_xy.csv")[rd("tables/stations_xy.csv")$system == s, ], coords = c("lon", "lat"), crs = 4326), crs)); st <- rd("tables/stations_xy.csv"); st <- st$station[st$system == s]
  b <- c(range(S[, 1]), range(S[, 2])); m <- .06 * max(b[2] - b[1], b[4] - b[3]); g <- suppressWarnings(st_crop(g, c(xmin = b[1] - m, xmax = b[2] + m, ymin = b[3] - m, ymax = b[4] + .02 * m))); g <- st_cast(st_cast(st_simplify(st_geometry(g), dTolerance = tol), "MULTILINESTRING"), "LINESTRING")
  L <- as.data.frame(st_coordinates(g)); k <- min(w / (b[2] - b[1]), h / (b[4] - b[3])); fx <- function(u) x + (w - k * (b[2] - b[1])) / 2 + k * (u - b[1]); fy <- function(u) y + (h - k * (b[4] - b[3])) / 2 + k * (u - b[3])
  list(line = function(col, lw) geom_path(data = data.frame(X = fx(L$X), Y = fy(L$Y), g = L$L1), aes(X, Y, group = g), colour = col, linewidth = lw, lineend = "round", linejoin = "round", inherit.aes = FALSE), st = data.frame(n = st, x = fx(S[, 1]), y = fy(S[, 2]))) }
BR <- "#8a6d4b"
p <- canvas(205) + rr(-1, 158, 181, 204.8, "#edf4f9") + rr(-1, 110.5, 181, 156, "#edf4f9") + rr(-1, 53, 181, 108.5, "#f4effb") + rr(-1, -.8, 90, 51, "#f6f0e4") + rr(92, -.8, 181, 51, "#f6f0e4")
# a gap test
D <- function(k) 62 + 9.2 * k; GC <- c(GAP, "#dfe9f0", "#dfe9f0")
p <- p + head2(1, 201.6, "a", "Gap test: only the training value moves in time") + tx(1, 191, "Training\nall years\nbut one", size = 2.7, face = "bold", v = 1) + pic2("film_4", 54.5, 180, 15, INK, .5) + i_sat(77, 195.4, .8, beam = FALSE) + tx(72.6, 189, "satellite image\non day 0", size = 2.6) +
  brace(D(-5) - 3, 50, 180, "field value 1 to 5 days before") + brace(D(1) - .4, D(5) + 3, 180, "or after") + flow(D(-5) - 5, D(5) + 6, 169)
for (k in -5:5) p <- p + i_bottle(D(k), 173, if (k == 0) 1.05 else .9, GC[abs(k) + 1]) + tx(D(k), 165.2, if (k == 0) "same day" else minus(sprintf("%+d", k)), size = 2.5, h = .5, face = if (k == 0) "bold" else "plain")
p <- p + tx(D(0), 161.2, "Days from the image to the field value", size = 2.5, col = INK2, h = .5) + sg(122, 161, 122, 197, "#b9cbd8", .5) + tx(125, 191, "Test\nthe year\nleft out", size = 2.7, face = "bold", v = 1) + pic2("film_8", 145.5, 180, 15, INK, .5) + tx(162.5, 187.5, "always the\nsame day", size = 2.6) +
  flow(127, 178, 169) + i_bottle(153, 173, 1.05, GAP[1]) + tx(153, 165.2, "same day", size = 2.5, h = .5, face = "bold") + tx(153, 161.2, "Every year is the test year once", size = 2.5, col = INK2, h = .5)
# b trade-off
p <- p + head2(1, 152.6, "b", "Trade-off test: how many gapped samples replace one same-day sample?") + rr(1, 118, 50, 147, "white", "#c3d5e2") + rr(62, 118, 128, 147, "white", "#c3d5e2") + rr(140, 118, 179, 147, "white", "#c3d5e2") +
  tx(3.5, 143.6, "Few samples, same day", size = 2.7, face = "bold") + pic2("film_4", 4, 121.5, 17, GAP[1], .9) + tx(56, 132.5, "or", size = 3.3, face = "bold", h = .5) + tx(64.5, 143.6, "More samples, taken 1 to 3 days off", size = 2.7, face = "bold") + pic2("film_4", 65, 121.5, 17, GAP[3], .9)
for (i in 0:2) p <- p + i_bottle(27.5 + i * 7, 130, 1.25, GAP[1])
for (i in 0:11) p <- p + i_bottle(88.5 + (i %% 6) * 6.8, if (i < 6) 135 else 125.2, 1, GAP[c(2, 3, 4)[i %/% 2 %% 3 + 1]])
u <- seq(0, 1, .05); cv <- function(a, b) a + b * exp(-3 * u)
p <- p + flow(129.5, 138.5, 132.5) + tx(142.5, 143.6, "Same error?", size = 2.7, face = "bold") + annotate("path", x = 147 + 28 * u, y = cv(124.5, 13), colour = GAP[1], linewidth = .9) + annotate("path", x = 147 + 28 * u, y = cv(127.5, 13), colour = GAP[3], linewidth = .9) + sg(147, 122.6, 147, 140.5, INK2, .4) + sg(147, 122.6, 176, 122.6, INK2, .4) +
  tx(144.8, 131.5, "error", size = 2.5, h = .5, col = INK2, angle = 90) + tx(161.5, 120.6, "samples (sketch, not a result)", size = 2.5, h = .5, col = INK2) + tx(90, 114, "25, 50, 100, 200, 400 or 800 samples   \u00d7   gap of 0, 1, 2 or 3 days   \u00d7   200 random draws", size = 2.7, h = .5)
# c field plans on real overpasses
X <- function(d) 47 + d * 2.77; vis <- c(2, 16, 30, 44); op <- FM$day; clr <- op[FM$clear == 1]; YP <- c(77.5, 69.5, 61.5); near <- function(v, s) s[which.min(abs(s - v))]
p <- p + head2(1, 105, "c", "Field plans with the same effort: one visit every 14 days at 5 stations") + tx(1, 93, "Ten overpasses in a row\nat Hermann, Missouri,\n17 July to 31 August 2020", size = 2.6, col = INK2)
for (i in seq_along(op)) { ok <- FM$clear[i] == 1; p <- p + sg(X(op[i]), 58.5, X(op[i]), 85, if (ok) "#a893cf" else "#d5cbe6", if (ok) .5 else .3) + pic2(paste0("film_", i - 1), X(op[i]) - 6.1, 86.8, 12.2, if (ok) PLAN[3] else "#b5b5b5", if (ok) 1 else .5) + (if (ok) i_sun(X(op[i]) + 4.4, 97.3, .85) else i_cloud(X(op[i]) + 4.2, 97.6, .8)) }
for (v in vis) p <- p + annotate("rect", xmin = X(v - 2), xmax = X(v + 2), ymin = YP[1] - 2.3, ymax = YP[1] + 2.3, fill = "#c9c4d3", alpha = .85)
for (i in 1:3) p <- p + sg(X(-1), YP[i], X(47), YP[i], "#bdb3cf", .3)
p <- p + tx(1, YP, c("Unplanned visits", "Visits on overpass days", "Visits on clear overpass days"), size = 2.7) + pt(X(vis), YP[1], PLAN[1], 3) + pt(X(sapply(vis, near, op)), YP[2], PLAN[2], 3, 24) + pt(X(sapply(vis, near, clr)), YP[3], PLAN[3], 3, 22) +
  i_sun(48, 55.8, .8) + tx(50.5, 55.8, "clear image", size = 2.5) + i_cloud(72, 55.8, .75) + tx(75, 55.8, "too cloudy", size = 2.5) + bx(97, 54.4, 103, 57.2, "#c9c4d3", NA) + tx(104.5, 55.8, "time window, here \u00b12 days", size = 2.5)
# d local samples
A <- shape("mk", c("Missouri River", "Kansas River"), 3, 17, 34, 24, 2); h <- A$st$n == "Hermann"
p <- p + head2(1, 47.4, "d", "Local samples test") + A$line("#9cc3d9", 1.1) + pt(A$st$x[!h], A$st$y[!h], "white", 2, 21, BR, .7) + pt(A$st$x[h], A$st$y[h], BR, 3.4) +
  rr(47, 28, 69, 41.5, "white", BR) + i_bottle(50.6, 34.2, .95) + tx(54, 34.8, "5 to 100\nsamples of\none station", size = 2.5) + rr(47, 9, 69, 22.5, "white", BR) + tx(58, 15.8, "all samples\nof the other\nstations", size = 2.5, h = .5) + sg(A$st$x[h] + 1.6, A$st$y[h] + 2, 46, 33, BR, .5, TRUE) + sg(2, 15, 24, 15, BR, .4) + sg(2, 15, 2, 16.6, BR, .4) + sg(24, 15, 24, 16.6, BR, .4) + sg(13, 15, 13, 12, BR, .4) + sg(13, 12, 46, 12, BR, .4, TRUE) +
  tx(77.8, 37.5, "local\nmodel", size = 2.5, h = .5, face = "bold") + tx(77.8, 13, "regional\nmodel", size = 2.5, h = .5, face = "bold") + sg(69.6, 34.8, 74, 30, INK2, .4, TRUE) + sg(69.6, 15.8, 74, 21, INK2, .4, TRUE) + rr(70.8, 21.7, 88.8, 29.3, "#e2d3b8") + tx(79.8, 25.5, "same test,\nyear unseen", size = 2.5, h = .5) +
  tx(1, 2.4, "Passes if the local error is at most 1.2 times the regional error", size = 2.5, col = INK2)
# e stations
p <- p + head2(94, 47.4, "e", "Stations test: 200 samples in total"); ord <- list(7, c(3, 10), c(2, 5, 8, 12), c(1, 3, 5, 7, 8, 10, 12, 13)); m <- c(1, 2, 4, 8)
for (j in 1:4) { x <- 95 + (j - 1) * 21.4; Z <- shape("nk", "\ub099\ub3d9\uac15", x + 1, 15.5, 16, 26, 1); o <- order(-Z$st$y); u <- o[ord[[j]]]
  p <- p + Z$line("#9cc3d9", 1.1) + pt(Z$st$x[-u], Z$st$y[-u], "white", 1.3, 21, "#b9aa94", .5) + pt(Z$st$x[u], Z$st$y[u], BR, c(5.4, 4.2, 3.2, 2.5)[j]) + tx(x + 9, 9.6, c("1 station\n200 samples", "2 stations\n100 each", "4 stations\n50 each", "8 stations\n25 each")[j], size = 2.5, h = .5) }
p <- p + tx(94, 2.4, "Tested on a station that was never used. Largest number tested: 5 to 20", size = 2.5, col = INK2)
save(p, "Figure_2_test_design", 215) }

# ---- Fig. 3 cost of a gap in days -------------------------------------------------------------------------
if (want(3)) {
g <- rd("tables/gap_cost.csv"); g <- g[g$unit == "days", ]; ROW <- c("Tidal Elbe", "Nakdong", "California Delta", "Ohio basin", "Missouri + Kansas", "Upper Colorado", "Elbe in Saxony\n(comparison)")
g$row <- ROW[match(g$system, names(ALL))]; g$ok <- g$rise <= 10 & g$hi < 20; g$info <- !(g$days == "high days" & !g$system %in% c("mk", "dl"))
hm <- function(d, ti, y = TRUE) { z <- g[g$days == d, ]; lev <- rev(ROW[ROW %in% z$row]); z$y <- match(z$row, lev); if (length(lev) == 7) z$y[z$y > 1] <- z$y[z$y > 1] + .18      # a small step above the Elbe in Saxony
  na <- z[!z$info, ]; H <- if (nrow(na)) do.call(rbind, lapply(seq_len(nrow(na)), function(i) { u <- seq(-.8, .8, .2); data.frame(x = na$k[i] + pmax(-.48, u - .48), xe = na$k[i] + pmin(.48, u + .48), y = na$y[i] + pmax(-.47, -u - .47), ye = na$y[i] + pmin(.47, -u + .47)) }))
  p <- ggplot(z, aes(k, y)) + geom_tile(aes(fill = ifelse(info, pmax(pmin(rise, 40), 0), NA)), colour = "white", linewidth = .9)
  if (nrow(na)) p <- p + geom_segment(data = H, aes(x = x, xend = xe, y = y, yend = ye), colour = "#cfcfcf", linewidth = .25) + geom_label(data = na, aes(label = minus(sprintf(ifelse(rise > 99.5, "%.0f", "%.1f"), rise))), size = TX, colour = INK2, fill = "#f4f4f4", label.size = 0, label.padding = unit(.5, "mm"), family = FONT)
  if (length(lev) == 7) p <- p + geom_hline(yintercept = 1.59, colour = INK, linewidth = .4)
  p + geom_text(data = z[z$info, ], aes(label = minus(sprintf(ifelse(rise > 99.5, "%.0f", "%.1f"), rise)), colour = ifelse(rise > 27, "white", INK)), size = TX + .1) +
    geom_text(data = z[z$info & !z$ok, ], aes(x = k + .38, y = y + .26, label = "\u00d7", colour = ifelse(rise > 27, "white", INK)), size = 3.4, fontface = "bold") + scale_colour_identity() +
    scale_fill_gradientn(colours = SEQ, limits = c(0, 40), na.value = "#f4f4f4", breaks = c(0, 10, 20, 30, 40), labels = c("0", "10", "20", "30", "40 or more"), name = "Error rise, %  ") + geom_tile(data = data.frame(y = unique(z$y), c = RIV[z$system[match(unique(z$y), z$y)]]), aes(x = .44, y = y), width = .055, height = .92, fill = RIV[z$system[match(unique(z$y), z$y)]], inherit.aes = FALSE) + scale_x_continuous(breaks = 1:5, expand = c(0, 0)) + scale_y_continuous(breaks = sort(unique(z$y)), labels = lev, expand = c(0, 0)) +
    labs(x = "Gap, days", y = NULL, title = ti) + theme(panel.grid = element_blank(), panel.grid.major = element_blank(), axis.ticks = element_blank(), axis.text.y = if (y) element_text(colour = INK, size = 8.5) else element_blank(), legend.key.height = unit(2.4, "mm"), legend.key.width = unit(16, "mm")) }
key <- canvas(9) + bx(1, 1, 7, 7, "#f8c471", NA) + tx(5.7, 5.2, "\u00d7", size = 3.4, face = "bold", h = .5) + tx(9, 4, "fails the rule: the rise must be at most 10 %, and the\nupper 95 % limit below 20 %", size = 2.75) + bx(100, 1, 106, 7, "#f4f4f4", NA)
for (u in seq(-6, 6, 1.5)) key <- key + sg(100 + max(0, u), 1 + max(0, -u), 100 + min(6, 6 + u), 1 + min(6, 6 - u), "#c4c4c4", .25)
key <- key + tx(108, 4, "not informative: the model is poor on these days\neven without a gap", size = 2.75)
p <- hm("all days", "a  All days") + (hm("normal days", "b  Normal days") + hm("high days", "c  High-turbidity days", FALSE)) + key + plot_layout(ncol = 1, heights = c(7.2, 6, 1.1), guides = "collect") & theme(legend.position = "top", legend.justification = "left")
save(p, "Figure_3_cost_of_gap", 140) }

# ---- Fig. 4 trade-off between gap and number of samples ----------------------------------------------------------------
if (want(4)) {
a <- subset(rd("tables/ex_curves.csv"), model == "rf"); b0 <- subset(a, n == 50 & k == 0); a$rel <- a$rmse / b0$rmse[match(a$system, b0$system)]; a$s <- f(a$system); a$gap <- factor(a$k, 0:3, c("same day", "1 day", "2 days", "3 days"))
a$col <- mapply(function(k, i) ramp4(RIV[[k]])[i + 1], a$system, a$k); GR <- c("#222222", "#6b6b6b", "#9b9b9b", "#c6c6c6")
pa <- ggplot(a, aes(n, rel, colour = col, shape = gap, group = gap)) + paint(0) + WG + geom_hline(yintercept = 1, colour = INK2, linewidth = .35, linetype = 2) + geom_line(linewidth = .75) + geom_point(size = 1.8) + facet_wrap(~s, nrow = 2) + scale_x_log10(breaks = c(25, 50, 100, 200, 400, 800)) +
  scale_colour_identity() + scale_shape_manual(values = c(16, 17, 15, 18), name = "Gap between sample and image (dark = short gap)") + guides(shape = guide_legend(override.aes = list(colour = GR, size = 2))) + theme(panel.spacing = unit(3, "mm")) + labs(x = "Number of training samples (log scale)", y = "Error, relative to 50 same-day samples", title = "a  Error falls with more samples and rises with the gap")
r <- subset(rd("tables/ex_rates.csv"), model == "rf" & k == 2); TOP <- 16; r$side <- c(te = "below", nk = "below", dl = "right", oh = "right", mk = "right", uc = "left")[r$system]                                        # place of the label
r$panel <- factor(r$n0, c(50, 200), c("50 same-day samples", "200 same-day samples")); r$reached <- is.finite(r$observed); r$y <- ifelse(r$reached, r$observed, r$max_tested); r$hi2 <- pmin(r$hi, TOP); r$lab <- ifelse(r$reached, SYS[r$system], paste0(SYS[r$system], ":\nmore than 4"))
band <- data.frame(x = c(.9, 4.2)); band$lo <- band$x / 1.5; band$hi <- band$x * 1.5
pb <- ggplot(r, aes(predicted, y)) + geom_ribbon(data = band, aes(x = x, ymin = lo, ymax = hi), inherit.aes = FALSE, fill = "#ebebeb") + geom_line(data = data.frame(x = c(.9, 4.2)), aes(x, x), inherit.aes = FALSE, colour = INK2, linewidth = .35, linetype = 2) + geom_linerange(data = r[r$reached, ], aes(ymin = lo, ymax = hi2, colour = system), linewidth = .7) +
  geom_segment(data = r[!r$reached, ], aes(xend = predicted, yend = y * 1.7, colour = system), linewidth = .7, arrow = arrow(length = unit(1.4, "mm"))) + geom_segment(data = r[r$reached & r$hi > TOP, ], aes(xend = predicted, y = 12, yend = 16, colour = system), linewidth = .7, arrow = arrow(length = unit(1.4, "mm"))) + geom_point(aes(fill = system), shape = 21, size = 3, colour = "white", stroke = .5) + scale_fill_manual(values = RIV, guide = "none") + scale_colour_manual(values = RIV, guide = "none") +
  geom_text(data = r[r$side == "below", ], aes(y = lo * .86, label = lab), size = TX, vjust = 1) + geom_text(data = r[r$side == "right", ], aes(x = predicted * 1.045, y = y * ifelse(system %in% c("oh", "mk") & n0 == 200, .85, 1), label = lab), size = TX, hjust = 0) + geom_text(data = r[r$side == "left", ], aes(x = predicted * .955, label = lab), size = TX, hjust = 1, lineheight = .9) +
  facet_wrap(~panel, nrow = 1) + scale_x_log10(breaks = c(1, 1.5, 2, 3)) + scale_y_log10(breaks = c(1, 2, 4, 8, 16)) + coord_cartesian(xlim = c(1, 4), ylim = c(.68, 17)) + labs(x = "Predicted sample ratio (log scale)", y = "Observed sample ratio (log scale)", title = "b  Samples with a 2-day gap that replace one same-day sample")
save(pa / pb + plot_layout(heights = c(1.55, 1)), "Figure_4_samples_vs_gap", 200) }

# ---- Fig. 5 field plans ---------------------------------------------------------------------------------------------------
if (want(5)) {
z <- subset(rd("tables/ex_overpass.csv"), model == "rf" & T == 1); u <- subset(z, plan == "unplanned" & w == 0); z$rel <- z$rmse / u$rmse[match(z$system, u$system)]; z$s <- f(z$system)
PL <- c("unplanned visits", "visits on overpass days", "visits on clear overpass days (best case: perfect forecast)"); z$p <- factor(z$plan, c("unplanned", "pass", "clear"), PL)
p <- ggplot(z, aes(w, rel, colour = p, shape = p)) + paint() + WG + geom_hline(yintercept = 1, colour = INK, linewidth = .4, linetype = 2) + geom_line(data = subset(z, plan != "clear"), linewidth = .85) + geom_point(size = 2.9) + geom_text(data = data.frame(s = f("te")), aes(x = 3.25, y = 1.012, label = "baseline: unplanned, same day"), inherit.aes = FALSE, hjust = 1, vjust = 0, size = 2.6, colour = INK2) + facet_wrap(~s, nrow = 2) +
  scale_colour_manual(values = PLAN, name = NULL) + scale_shape_manual(values = c(16, 17, 15), name = NULL) + scale_x_continuous(breaks = 0:3, labels = c("same day", "\u00b11", "\u00b12", "\u00b13"), expand = expansion(add = .35)) + scale_y_continuous(breaks = seq(.6, 1, .1), limits = c(.64, 1.05)) + theme(panel.spacing = unit(3, "mm")) +
  labs(x = "Time window between field sample and image, days", y = "Error, relative to the baseline")
save(p, "Figure_5_field_plans", 114) }

# ---- Fig. 6 how many samples, how many stations -------------------------------------------------------------------
if (want(6)) {
l <- rd("tables/local_pairs.csv"); l$s <- f(l$system); l$ok <- l$ratio <= 1.2; m <- rd("tables/number_of_stations.csv"); m$s <- f(m$system); RN <- "5\u201395 % of the random draws"
RD <- scale_colour_manual(values = RIV, guide = "none")
base <- function(d, x) ggplot(d, aes(.data[[x]], ratio)) + paint(0, 0) + WG + lapply(names(SYS), function(k) geom_ribbon(data = d[d$system == k, ], aes(ymin = q05, ymax = q95, alpha = RN), fill = RIV[[k]])) + scale_alpha_manual(values = .32, name = NULL) + guides(alpha = guide_legend(override.aes = list(fill = "#6f6f6f"))) + geom_hline(yintercept = 1, colour = INK2, linewidth = .3) + geom_line(aes(colour = system), linewidth = .9) + RD + facet_wrap(~s, nrow = 2) + theme(panel.spacing = unit(3, "mm"), legend.key.height = unit(3.2, "mm"), legend.key.width = unit(8, "mm"))
pa <- base(l, "n") + geom_hline(yintercept = 1.2, colour = INK, linewidth = .4, linetype = 2) + geom_point(aes(fill = ok), shape = 21, size = 2.4, colour = INK, stroke = .6) + scale_fill_manual(values = c("FALSE" = "white", "TRUE" = INK), breaks = c("TRUE", "FALSE"), labels = c("median passes the limit of 1.2 (dashed line)", "median does not pass"), name = NULL) +
  guides(fill = guide_legend(order = 1, keywidth = unit(4, "mm")), alpha = guide_legend(order = 2, override.aes = list(fill = "#6f6f6f"))) + geom_text(data = data.frame(s = f(c("te", "nk"))), aes(x = 5, y = 3.2, label = c("easy limit: the regional\nmodel is weak (R\u00b2 0.36)", "regional model of moderate\nquality (R\u00b2 0.44)")), hjust = 0, vjust = 1, size = 2.6, colour = INK2, lineheight = .95) +
  scale_x_log10(breaks = c(5, 10, 20, 50, 100)) + scale_y_log10(breaks = c(.8, 1, 1.5, 2, 3)) + labs(x = "Number of local samples (log scale)", y = "Local error / regional error (log scale)", title = "a  About 50 local samples come close to the regional model in five systems, up to 100 on the Nakdong")
pb <- base(m, "m") + geom_point(aes(colour = system), size = 2.3) + scale_x_log10(breaks = c(1, 2, 5, 10, 20)) + scale_y_log10(breaks = c(1, 1.5, 2, 2.5)) + labs(x = "Number of stations that share 200 samples (log scale)", y = "Error / regional error (log scale)", title = "b  The same 200 samples are worth more when they come from more stations")
save(pa / pb, "Figure_6_samples_and_stations", 200) }

# ---- Fig. 7 the sampling guide ---------------------------------------------------------------------------------------
if (want(7)) {
card <- function(x, y, w, h, ti, l, ev, fill = "white", col = "#d8c9a8", bar = NULL) list(rr(x, y, x + w, y + h, fill, col, .45), if (!is.null(bar)) rr(x + 1.5, y + 2, x + 2.7, y + h - 2.2, bar, NA, r = .6), tx(x + 4.8, y + h - 2.6, ti, size = 3, face = "bold", v = 1), tx(x + 4.8, y + h - 7.6, l, size = 2.7, v = 1), tx(x + 4.8, y + 2, ev, size = 2.55, v = 0, col = INK2, face = "italic"))
ask <- function(y, l) list(rr(1, y, 54, y + 22, "#1d3557"), tx(16, y + 11, l, size = 2.95, face = "bold", col = "white"))
p <- canvas(196) + head2(1, 192, "a", "Which time window between field sample and image should the field programme accept?") +
  ask(164, "Can you visit on overpass\ndays with a clear sky?") + sg(54, 175, 72, 175, arrow = TRUE) + tx(62, 177.6, "yes", h = .5, size = 2.9) + card(73, 164, 106, 22, "Use same-day samples (best choice)", "Follow the weather forecast. If the image is cloudy after all,\nkeep the sample and use the windows below.", "Lowest error in 6 of 6 systems, but tested with a perfect forecast", "#f0e9fb", PLAN[3], PLAN[3]) +
  sg(27.5, 164, 27.5, 156.6, arrow = TRUE) + tx(29.5, 160.5, "no", size = 2.9) + ask(134, "Does turbidity change very\nfast, as on the Upper\nColorado?") + sg(54, 145, 72, 145, arrow = TRUE) + tx(62, 147.6, "yes", h = .5, size = 2.9) + card(73, 134, 106, 22, "Accept \u00b11 day from the start", "Prefer the same day where you can: two stations there\nfailed even at 1 day.", "Rests on 1 system (Upper Colorado)", "white", GAP[2], GAP[2]) +
  sg(27.5, 134, 27.5, 126.6, arrow = TRUE) + tx(29.5, 130.5, "no", size = 2.9) + ask(104, "How much data\ndo you have?") + sg(54, 115, 64, 115) + sg(64, 118.5, 64, 91, INK2) + sg(64, 118.5, 72, 118.5, arrow = TRUE) + sg(64, 91, 72, 91, arrow = TRUE) +
  rr(73, 111, 97, 126, "#dbe9f3") + tx(85, 118.5, "first year of\nmonitoring", h = .5, size = 2.8, face = "bold") + sg(97, 118.5, 101, 118.5, arrow = TRUE) + card(102, 107, 77, 21, "Accept \u00b12 days", "More samples outweigh the added error.", "Smallest window within 3 % of the best:\n5 of 6 systems", "white", GAP[3], GAP[3]) +
  rr(73, 84, 97, 99, "#dbe9f3") + tx(85, 91.5, "larger data set\n(about 4 years)", h = .5, size = 2.8, face = "bold") + sg(97, 91.5, 101, 91.5, arrow = TRUE) + card(102, 81, 77, 21, "Accept \u00b11 day", "A wider window brings no clear gain.", "Smallest window within 3 % of the best:\n5 of 6 systems (Delta: \u00b12)", "white", GAP[2], GAP[2]) +
  sg(1, 76, 179, 76, "#e3e3e3", .3) + head2(1, 71, "b", "Rules for every programme") +
  tx(1, 65, "Number of samples", size = 2.9, face = "bold", col = GAP[1]) + card(1, 39, 57.5, 23, "50 local samples", "Tested with samples of one station.\nUp to 100 if the satellite signal\nis weak.", "50: 5 of 6 systems; 100: 6 of 6", "#fdf3e4", NA, "#b9770e") +
  tx(61.7, 65, "Spatial coverage", size = 2.9, face = "bold", col = GAP[1]) + card(61.7, 39, 57.5, 23, "3 to 8 stations", "Tested separately, with 60 samples\nper station. More in a branching\nsystem.", "4 of 6 systems; Delta 15; Ohio open", "#e9f4f0", NA, "#12876a") +
  tx(122.4, 65, "Model transferability", size = 2.9, face = "bold", col = GAP[1]) + card(122.4, 39, 56.6, 23, "No model of another river", "Do not use it without local\nsamples to check it.", "Failed in 19 of 20 transfers\n(FNU systems); 27 of 30 in all", "#fcece6", NA, "#a3341a") +
  tx(1, 34.5, "Special conditions", size = 2.9, face = "bold", col = GAP[1]) + card(1, 8.5, 88, 23, "Tidal water: aim for the hour of the image", "A gap of 2 hours failed in the tidal Elbe, but not in the\nCalifornia Delta.", "Tested in 2 systems, needed in 1", "#edf4f9", NA, "#3f6f9f") +
  card(91, 8.5, 88, 23, "High-turbidity days: same-day samples only", "A gap of 1 day already failed where the model works on\nthese days.", "2 of 2 informative systems", "#edf4f9", NA, "#3f6f9f") +
  tx(1, 3.6, "In raw units (peaks count more), after about 4 years: prefer same-day samples from visits planned on overpass days in the gap-sensitive rivers (Fig. S5).\nLimits: six systems, daily mean turbidity, one visit every 14 days at 5 stations, random forest, errors on the log scale.", size = 2.6, col = INK2)
p <- p + i_sat(9, 178.2, .72) + i_sun(5.6, 169.2, .9) + i_cloud(11.4, 168.8, .75, "#dfe6ec") +
  annotate("path", x = 4 + (0:60) / 6, y = 145 + 2.6 * sin((0:60) / 60 * 8 * pi) * seq(.35, 1, length.out = 61), colour = "#f8c471", linewidth = 1) +
  lapply(0:2, function(i) i_bottle(5 + i * 3.9, 114.4, .8, "#c79a63")) + i_bottle(52, 46.5, .95) + i_gauge(110, 47.5, .85) + i_gauge(115, 45.6, .85) + i_boat(82.5, 13.6, .95) + i_bottle(173.5, 14.5, .95, "#7a4b22") +
  annotate("path", x = 168 + (0:30) / 5, y = 47 + .7 * sin((0:30) / 30 * 4 * pi), colour = "#3f6f9f", linewidth = .9) + disc(171, 47, 4, NA, "#a3341a", .9) + sg(168.2, 44.2, 173.8, 49.8, "#a3341a", .9)
save(p, "Figure_7_sampling_guide", 203) }

# ---- Fig. S1 accuracy without a gap ---------------------------------------------------------------------
if (want(11)) {
a <- rd("tables_private/accuracy_pairs_PRIVATE.csv"); a$s <- f(a$system); r2 <- function(o, p) 1 - sum((o - p)^2) / sum((o - mean(o))^2)
h <- do.call(rbind, lapply(split(a, a$s), function(z) data.frame(s = z$s[1], n = nrow(z), R2 = r2(z$log_obs, z$log_pred)))); h$lab <- sprintf("R\u00b2 = %.2f\nn = %s", h$R2, formatC(h$n, big.mark = ",", format = "d")); print(h, row.names = FALSE)
br <- log(c(1, 10, 100, 1000)); lim <- log(c(.7, 5000))
pa <- ggplot(a, aes(log_obs, log_pred)) + paint(tint = .95) + geom_hex(aes(fill = system, alpha = after_stat(count)), bins = 38) + geom_abline(colour = INK, linewidth = .55, linetype = 2) + geom_text(data = h, aes(x = log(.95), y = log(3300), label = lab), hjust = 0, vjust = 1, size = TX, lineheight = .95, colour = INK) + facet_wrap(~s, nrow = 2) +
  scale_fill_manual(values = sapply(RIV, mixc, b = "black", w = .3), guide = "none") + scale_alpha_continuous(trans = "log10", range = c(.22, 1), breaks = c(1, 3, 10, 30), name = "Pairs per cell") + guides(alpha = guide_legend(override.aes = list(fill = "#333333"))) + scale_x_continuous(breaks = br, labels = c("1", "10", "100", "1000")) + scale_y_continuous(breaks = br, labels = c("1", "10", "100", "1000")) + coord_equal(xlim = lim, ylim = lim, expand = FALSE) +
  theme(legend.key.height = unit(2, "mm"), legend.key.width = unit(5, "mm")) + labs(x = "Observed turbidity (unit of each station, FNU or NTU, log scale)", y = "Predicted turbidity (log scale)", title = "a  Predicted and observed turbidity, station and year both unseen")
b <- do.call(rbind, lapply(split(a, list(a$station, a$system), drop = TRUE), function(z) data.frame(system = z$system[1], station = z$station[1], R2 = r2(z$log_obs, z$log_pred)))); b$s <- factor(SYS[b$system], rev(SYS)); print(b[b$R2 < 0, ], digits = 2, row.names = FALSE)
LOW <- -1.25; b$out <- b$R2 < LOW; b$x <- pmax(b$R2, LOW)
pb <- ggplot(b, aes(x, s)) + geom_vline(xintercept = 0, colour = INK2, linewidth = .3) + geom_point(data = b[!b$out, ], aes(fill = system), size = 2.1, shape = 21, colour = "white", stroke = .3, alpha = .9, position = position_jitter(height = .16, width = 0, seed = 2)) +
  geom_point(data = data.frame(x = h$R2, s = factor(h$s, rev(SYS))), shape = 23, size = 3.1, fill = "white", colour = INK, stroke = .9) + scale_fill_manual(values = RIV, guide = "none") + geom_segment(data = b[b$out, ], aes(x = LOW + .09, xend = LOW, yend = s), arrow = arrow(length = unit(1.3, "mm")), linewidth = .4, colour = INK) +
  geom_text(data = b[b$out, ], aes(x = LOW + .12, label = sprintf("%s: %s", station, minus(sprintf("%.1f", R2)))), hjust = 0, size = TX) + scale_x_continuous(breaks = seq(-.8, .8, .4), labels = minus(sprintf("%.1f", round(seq(-.8, .8, .4), 1))), limits = c(LOW, 1)) +
  labs(x = "R\u00b2 inside one station (dots) and in the whole system (open diamonds)", y = NULL, title = "b  Inside a single station, R\u00b2 is often lower than in the whole system") + theme(axis.text.y = element_text(colour = INK, size = 8))
save(pa / pb + plot_layout(heights = c(2.55, 1)), "Figure_S1_model_accuracy", 190) }

# ---- Fig. S2 can the cost be predicted? --------------------------------------------------------------------------
if (want(12)) {
g <- rd("tables/gap_cost.csv"); r <- rd("tables/ratio_2days.csv"); z <- merge(r, g[g$unit == "days" & g$days == "all days" & g$k == 2, ]); z$lab <- ALL[z$system]; z$comp <- z$system == "sx"
pa <- ggplot(z, aes(ratio, rise)) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + annotate("text", x = .24, y = 11, label = "limit of 10 %", size = 2.5, hjust = 0, colour = INK2, family = FONT) + geom_linerange(aes(ymin = lo, ymax = hi, colour = system), linewidth = .7) + geom_point(aes(fill = ifelse(comp, "none", system), colour = ifelse(comp, "sx", "w")), shape = 21, size = 3, stroke = .6) +
  geom_text(data = z[z$system %in% c("dl", "mk", "te"), ], aes(x = ratio + .02, y = rise - ifelse(system == "te", 1.2, 0), label = lab), hjust = 0, size = TX) + geom_text(data = z[z$system %in% c("uc", "oh", "sx"), ], aes(x = ratio - .02, y = rise + ifelse(system == "oh", -1.4, ifelse(system == "sx", 1.2, 0)), label = lab), hjust = 1, size = TX) + geom_text(data = z[z$system == "nk", ], aes(x = ratio + .02, y = 1.6, label = lab), hjust = 0, size = TX) +
  scale_fill_manual(values = c(RIV, none = "white"), guide = "none") + scale_colour_manual(values = c(RIV, w = "white"), guide = "none") + scale_x_continuous(limits = c(.22, 1.5), breaks = seq(.4, 1.4, .2)) + scale_y_continuous(breaks = seq(0, 20, 5), limits = c(-2.5, 23)) + labs(x = "Change of turbidity in 2 days / model error without a gap", y = "Error rise at a 2-day gap, %", title = "a  Whole systems, exploratory: the cost grows when the river changes more than the model error")
t <- rd("tables/four_tests.csv"); t$s <- f(t$system); w <- t[t$station == "ALL", ]; key <- c("predicted before the test (band: \u00b15 points)", "found")
FOUR <- unique(t$system); RC <- scale_colour_manual(values = RIV, guide = "none")
pb <- ggplot(w, aes(k)) + paint(keep = FOUR) + WG + geom_ribbon(aes(ymin = predicted - 5, ymax = predicted + 5, fill = system), alpha = .25) + scale_fill_manual(values = RIV, guide = "none") + RC + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_line(aes(y = predicted, linetype = key[1]), colour = INK2, linewidth = .55) + geom_line(aes(y = observed, linetype = key[2], colour = system), linewidth = .8) +
  geom_linerange(aes(ymin = lo, ymax = hi, colour = system), linewidth = .6) + geom_point(aes(y = observed, colour = system), size = 2) + facet_wrap(~s, nrow = 2) + scale_linetype_manual(values = c(2, 1), breaks = key, name = NULL) + labs(x = "Gap, days", y = "Error rise, %", title = "b  Whole systems, four tests: about right at\n    2 days, but too low on the Upper Colorado")
q <- t[t$station != "ALL" & t$k == 2, ]; rh <- do.call(rbind, lapply(split(q, q$system), function(v) data.frame(system = v$system[1], rho = cor(v$ratio, v$observed, method = "spearman")))); rh$s <- f(rh$system); print(rh)
rng <- c(-6, 46); lb <- q[q$station %in% c("GreenRiverUT", "StateLine"), ]; lb$l <- c(GreenRiverUT = "Green River", StateLine = "State Line")[lb$station]; print(lb[c("station", "predicted", "observed")])
lb$x <- c(GreenRiverUT = 20, StateLine = -5)[lb$station]; lb$y <- lb$observed + c(GreenRiverUT = 0, StateLine = -7)[lb$station]
pc <- ggplot(q, aes(predicted, observed)) + paint(keep = FOUR) + WG + geom_abline(colour = INK2, linewidth = .35, linetype = 2) + geom_segment(data = lb, aes(x = ifelse(station == "StateLine", 12, x - .5), y = y, xend = predicted + ifelse(station == "StateLine", -1, 1), yend = observed), colour = INK2, linewidth = .3) + geom_point(aes(fill = system), size = 2.6, shape = 21, colour = "white", stroke = .4) + scale_fill_manual(values = RIV, guide = "none") + geom_text(data = lb, aes(x = x, y = y, label = l), size = 2.5, hjust = 0) +
  geom_text(data = rh, aes(x = 45, y = -5, label = paste("rank correlation", minus(sprintf("%.2f", rho)))), hjust = 1, vjust = 0, size = 2.6) + facet_wrap(~s, nrow = 2) + coord_equal(xlim = rng, ylim = rng, expand = FALSE) + labs(x = "Predicted error rise at a 2-day gap, %", y = "Found, %", title = "c  Single stations, four tests:\n    their order was not predicted")
save(pa / (pb + pc + plot_layout(widths = c(1.12, 1))) + plot_layout(heights = c(1, 1.75)), "Figure_S2_prediction_of_cost", 190) }

# ---- Fig. S3 gap in hours ----------------------------------------------------------------------------------------------
if (want(13)) {
h <- rd("tables/gap_cost.csv"); h <- h[h$unit == "hours", ]; h$x <- factor(h$k)
dr <- function(z, ti, cl) ggplot(z, aes(x, rise, shape = lab, linetype = lab, group = lab, colour = lab)) + scale_colour_manual(values = cl, name = NULL) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + geom_linerange(aes(ymin = lo, ymax = hi), linewidth = .6, linetype = 1, position = position_dodge(.25), show.legend = FALSE) +
  geom_line(linewidth = .8, position = position_dodge(.25)) + geom_point(fill = "white", size = 2.4, stroke = .7, position = position_dodge(.25)) + scale_shape_manual(values = c(19, 21), name = NULL) + scale_linetype_manual(values = c(1, 3), name = NULL) + coord_cartesian(ylim = c(0, 24)) + labs(x = "Gap, hours", y = "Error rise, %", title = ti)
u <- h[h$days == "all days", ]; u$lab <- factor(ALL[u$system], c("Tidal Elbe", "California Delta")); v <- h[h$system == "dl" & h$days != "all days", ]; v$lab <- factor(v$days, c("high days", "normal days"), c("high-turbidity days", "normal days"))
save(dr(u, "a  All days", unname(RIV[c("te", "dl")])) + dr(v, "b  California Delta by type of day", c(mixc(RIV[["dl"]], "black", .45), "#4db392")), "Figure_S3_gap_in_hours", 78) }

# ---- Fig. S4 the prediction without the shared model error (post hoc) ------------------------------------------------------
if (want(14)) {
d <- rd("tables/check_coupling_data.csv"); d$lab <- ALL[d$system]; d$comp <- d$system == "sx"; L <- rd("tables/check_coupling_loso.csv"); L$lab <- ALL[L$system]
rk <- function(x, y) paste("rank correlation", sprintf("%.2f", cor(x, y, method = "spearman")))
sc <- function(x, y, xl, yl, ti, ax) ggplot(d, aes(.data[[x]], .data[[y]])) + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_point(aes(fill = ifelse(comp, "none", system), colour = ifelse(comp, "sx", "w")), shape = 21, size = 3, stroke = .6) + geom_text_repel(aes(label = lab), size = 2.5, seed = 11, bg.color = "white", bg.r = .15, ylim = c(NA, NA), force = 3, box.padding = .5, min.segment.length = .3, segment.size = .25, segment.colour = INK2) +
  scale_fill_manual(values = c(RIV, none = "white"), guide = "none") + scale_colour_manual(values = c(RIV, w = "white"), guide = "none") + scale_x_continuous(expand = expansion(mult = c(.12, .12))) + scale_y_continuous(expand = expansion(mult = c(.18, .1))) + labs(x = xl, y = yl, title = ti, subtitle = rk(d[[x]], d[[y]])) + theme(plot.subtitle = element_text(size = 8, colour = INK2))
q <- rbind(data.frame(L[c("system", "lab", "found")], pred = L$ratio_rule, r = "change / model error"), data.frame(L[c("system", "lab", "found")], pred = L$change_alone, r = "change alone")); e <- tapply(abs(q$pred - q$found), q$r, mean); q$r <- sprintf("%s (mean miss %.1f)", q$r, e[q$r])
pc <- ggplot(q, aes(pred, found)) + geom_abline(colour = INK2, linewidth = .3, linetype = 2) + geom_line(aes(group = system), colour = "#cfcfcf", linewidth = .3) + geom_point(aes(shape = r, colour = system), size = 2.4, fill = "white", stroke = .7) + scale_colour_manual(values = RIV, guide = "none") + scale_shape_manual(values = c(24, 19), name = NULL) + coord_cartesian(xlim = c(-1, 36), ylim = c(-1, 36)) +
  annotate("text", x = 22, y = 18, label = "Upper Colorado", size = 2.5, family = FONT) + labs(x = "Predicted for the system left out, %", y = "Found, %", title = "c  Each system left out once") + guides(shape = guide_legend(ncol = 1, keywidth = unit(3, "mm"))) + theme(legend.key.height = unit(3.5, "mm"))
save(sc("change", "rise", "Change of turbidity in 2 days (log units)", "Error rise at a 2-day gap, %", "a  Change alone, no model error") + sc("change", "added", "Change of turbidity in 2 days (log units)", "Added squared error (log units)", "b  Added error, not divided") + pc, "Figure_S4_prediction_without_model_error", 78) }

# ---- Fig. S5 main results in raw turbidity units (post hoc) ------------------------------------------------------------------
if (want(15)) {
SC <- c(log = "log scale (main text)", mae = "raw units, mean absolute error", rmse = "raw units, root mean squared error"); COLS <- scale_linetype_manual(values = c(1, 2, 3), name = NULL)
g <- rd("tables/check_raw_gap.csv"); g$s <- f(g$system); g$m <- factor(SC[g$scale], SC)
st <- list(scale_shape_manual(values = c(19, 22, 24), name = NULL), scale_linetype_manual(values = c("solid", "22", "12"), name = NULL), theme(panel.spacing = unit(3, "mm"), legend.key.width = unit(9, "mm")))
pa <- ggplot(g, aes(k, rise, shape = m, linetype = m, group = m)) + paint() + WG + scale_colour_manual(values = sapply(RIV, mixc, b = "black", w = .12), guide = "none") + geom_hline(yintercept = 0, colour = INK2, linewidth = .3) + geom_hline(yintercept = 10, colour = INK2, linewidth = .3, linetype = 2) + geom_linerange(aes(ymin = lo, ymax = hi), colour = "#8a8a8a", linewidth = .4, linetype = 1, position = position_dodge(.3)) + geom_line(aes(colour = system), linewidth = .65, position = position_dodge(.3)) +
  geom_point(aes(colour = system), size = 1.9, fill = "white", stroke = .6, position = position_dodge(.3)) + facet_wrap(~s, nrow = 2) + st + labs(x = "Gap, days", y = "Error rise, %", title = "a  Cost of a gap")
z <- rd("tables/check_raw_plans.csv"); z <- z[z$T %in% c(1, 4) & z$plan == "unplanned", ]; z$s <- f(z$system); z$m <- factor(SC[z$scale], SC); z$y <- factor(z$T, c(1, 4), c("after 1 year", "after 4 years"))
pb <- ggplot(z, aes(w, rel, shape = m, linetype = m, group = m)) + paint() + WG + scale_colour_manual(values = sapply(RIV, mixc, b = "black", w = .12), guide = "none") + geom_hline(yintercept = 1, colour = INK2, linewidth = .3) + geom_line(aes(colour = system), linewidth = .65) + geom_point(aes(colour = system), size = 1.9, fill = "white", stroke = .6) + facet_grid(y ~ s) + st + scale_x_continuous(breaks = 0:3, labels = c("0", "\u00b11", "\u00b12", "\u00b13"), expand = expansion(add = .3)) +
  theme(strip.text.x = element_text(size = 8), strip.text.y = element_text(size = 8), panel.spacing = unit(2.5, "mm")) + labs(x = "Accepted time window, days (unplanned visits every 14 days at 5 stations)", y = "Error, relative to same day only", title = "b  Gain of a wider time window")
save(pa / pb + plot_layout(heights = c(1.15, 1), guides = "collect") & theme(legend.position = "top", legend.justification = "left"), "Figure_S5_raw_units", 205) }
