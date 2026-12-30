# =============================================================================
# 04_overpass_visits.R
#
# Purpose : test 4 of plan: field visits planned on overpass days
# Method  : same data, models, seeds, stations, years and start days as test 2 in 01_exchange_rate_tests.R
# Plans   : fixed = unplanned (repeats test 2, only as a check with the linear model),
#           pass = nearest overpass day, clear = nearest day with a clear image in the period
# Usage   : Rscript 04_overpass_visits.R uc rf 1 25   (system, model, first and last draw)
# Output  : tables\<system>_<model>_<first draw>_t4.rds
# =============================================================================
library(ranger)
arg <- commandArgs(TRUE); S <- arg[1]; MODEL <- arg[2]; R <- as.integer(arg[3]):as.integer(arg[4])
src <- readLines(file.path(Sys.getenv("EX_CODE", "E:/More River Researchs/exchange_rate/R"), "01_exchange_rate_tests.R"))
from <- grep("^root <- ", src); to <- grep("^# ---- test 1", src) - 1; eval(parse(text = src[from:to]))
f <- file.path(root, "tables", sprintf("%s_%s_%03d_t4.rds", S, MODEL, R[1])); if (file.exists(f)) quit("no")
full <- yrs[tabulate(match(img$year, yrs)) >= 100]
cyc <- lapply(split(day %% 5, img$station), function(z) { p <- table(z) / length(z); as.integer(names(p)[p >= .05]) })
PLANS <- if (MODEL == "lm") c("fixed", "pass", "clear") else c("pass", "clear")
cp <- expand.grid(w = W, T = YEARS, plan = PLANS, stringsAsFactors = FALSE)
cp <- cp[!(cp$plan == "clear" & cp$w > 0), ]                    # with a clear image on the visit day, a wider window adds nothing
one4 <- function(r) {
  E <- matrix(NA_real_, length(o), nrow(cp)); N <- matrix(0, length(yrs), nrow(cp))
  for (v in yrs) { te <- which(img$year == v); set.seed(SEED + 5000 * r + v)
    st <- sample(unique(img$station), NST); ty <- setdiff(full, v); start <- sample.int(14, 1)      # same random numbers as test 2
    tie <- if (runif(1) < .5) 1L else -1L; u <- which(img$station %in% st & img$year != v); s0 <- runif(1)
    slot <- seq(min(day) - 28L, max(day) + 28L, 1L); slot <- slot[(slot - start) %% 14L == 0]        # the fixed visit days
    pairs <- lapply(setNames(PLANS, PLANS), function(plan) do.call(rbind, lapply(st, function(s) {
      i <- u[img$station[u] == s]; di <- day[i]
      vd <- if (plan == "fixed") slot else { off <- c(0L, tie, -tie, 2L * tie, -2L * tie)             # nearest overpass day
        sapply(slot, function(d) (d + off)[match(TRUE, (d + off) %% 5L %in% cyc[[s]])]) }
      if (plan == "clear") { per <- lapply(slot, function(d) di[di >= d - 7L & di <= d + 6L])          # clear image in the period
        vd <- mapply(function(d, p, z) if (length(p)) p[order(abs(p - d), -tie * (p - d))][1] else z, slot, per, vd) }
      g <- outer(vd, di, `-`); q <- which(abs(g) <= 3, arr.ind = TRUE); if (!nrow(q)) return(NULL)
      z <- data.frame(i = i[q[, 2]], visit = paste(s, q[, 1]), g = g[q])
      z[order(abs(z$g), -tie * z$g), ] })))
    for (j in seq_len(nrow(cp))) { T <- cp$T[j]; first <- 1 + floor(s0 * (length(ty) - T + 1)); ys <- ty[first:(first + T - 1)]
      z <- pairs[[cp$plan[j]]]; z <- z[abs(z$g) <= cp$w[j] & img$year[z$i] %in% ys, ]
      z <- z[!duplicated(z$visit), ]; z <- z[!duplicated(z$i), ]                                       # one image per visit, each image once
      if (cp$plan[j] == "fixed") z <- z[order(z$visit), ]
      N[match(v, yrs), j] <- nrow(z); E[te, j] <- (fit(z$i, lab(z$i, z$g), te, SEED + r) - o[te])^2 } }
  list(rmse = sqrt(colMeans(E)), N = colMeans(N))
}
t0 <- Sys.time(); Q <- lapply(R, one4)
saveRDS(list(cp = cp, t4 = t(sapply(Q, `[[`, "rmse")), N = t(sapply(Q, `[[`, "N"))), f)
cat(S, MODEL, range(R), format(Sys.time() - t0), "\n")
