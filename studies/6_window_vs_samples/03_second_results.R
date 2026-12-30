# =============================================================================
# 03_second_results.R
#
# Purpose : second results of plan, descriptive only, Random Forest, 60 draws
#   a. weights: field programme with a 3-day window; a pair with a gap of k days gets
#      the weight 1 / predicted exchange rate; compared with equal weights and same-day
#   b. side: 50 pairs with a 2-day gap, only before or only after the image
#   c. unseen stations: exchange test at 50 pairs, test stations left out of training
# Usage   : Rscript 03_second_results.R uc 1 60
# Output  : tables\<system>_second.rds
# =============================================================================
library(ranger)
arg <- commandArgs(TRUE); S <- arg[1]; R <- as.integer(arg[2]):as.integer(arg[3]); MODEL <- "rf"
src <- readLines(file.path(Sys.getenv("EX_CODE", "E:/More River Researchs/exchange_rate/R"), "01_exchange_rate_tests.R"))
from <- grep("^root <- ", src); to <- grep("^# ---- test 1", src) - 1; eval(parse(text = src[from:to]))   # same data and model as 01_exchange_rate_tests.R
RATIO <- list(te = c(.2238, .3243, .3948), nk = c(.3896, .6041, .7257), dl = c(.5398, .7502, .8682),
              oh = c(.6072, 1.0419, 1.3658), uc = c(.8197, 1.1919, 1.4056), mk = c(.7619, 1.2508, 1.5382))[[S]]
wk <- c(1, 1 / (1 + RATIO^2)); full <- yrs[tabulate(match(img$year, yrs)) >= 100]; err <- function(E) sqrt(colMeans(E))
fa <- function(r) { E <- matrix(NA_real_, length(o), 6, dimnames = list(NULL, c("same1", "equal1", "weight1", "same4", "equal4", "weight4")))
  for (v in yrs) { te <- which(img$year == v); set.seed(SEED + 5000 * r + v)
    st <- sample(unique(img$station), NST); ty <- setdiff(full, v); start <- sample.int(14, 1); tie <- if (runif(1) < .5) 1L else -1L
    u <- which(img$station %in% st & img$year != v); g <- ((start - day[u]) %% 14L); g <- ifelse(g > 7L, g - 14L, g); s0 <- runif(1)
    for (T in c(1, 4)) { first <- 1 + floor(s0 * (length(ty) - T + 1)); q <- which(abs(g) <= 3 & img$year[u] %in% ty[first:(first + T - 1)])
      visit <- paste(img$station[u[q]], day[u[q]] + g[q]); q <- q[order(visit, abs(g[q]), -tie * g[q])]; q <- q[!duplicated(sort(visit))]
      q0 <- q[g[q] == 0]; f <- function(q, w = NULL) (fit(u[q], lab(u[q], g[q]), te, SEED + r, w) - o[te])^2
      E[te, paste0(c("same", "equal", "weight"), T)] <- cbind(f(q0), f(q), f(q, wk[abs(g[q]) + 1])) } }
  err(E) }
fb <- function(r) { E <- matrix(NA_real_, length(o), 3, dimnames = list(NULL, c("same_day", "before2", "after2")))
  for (v in yrs) { te <- which(img$year == v); tr <- which(img$year != v); set.seed(SEED + 1000 * r + v); p <- tr[sample.int(length(tr))][1:50]
    for (j in 1:3) E[te, j] <- (fit(p, lab(p, c(0L, -2L, 2L)[j]), te, SEED + r) - o[te])^2 }
  err(E) }
cn <- expand.grid(k = c(0, 2), n = c(50, 100, 200, 400))
fc <- function(r) { E <- matrix(NA_real_, length(o), nrow(cn)); G <- img$station
  set.seed(SEED + 9000 * r); grp <- setNames(sample(rep(1:3, length.out = length(unique(G)))), unique(G))[G]   # a third of the stations is left out
  for (v in 1:3) { te <- which(grp == v); tr <- which(grp != v); p <- tr[sample.int(length(tr))]; sgn <- ifelse(runif(length(p)) < .5, 1L, -1L)
    for (j in seq_len(nrow(cn))) { h <- seq_len(min(cn$n[j], length(p))); E[te, j] <- (fit(p[h], lab(p[h], sgn[h] * cn$k[j]), te, SEED + r) - o[te])^2 } }
  err(E) }
z <- list(a = t(sapply(R, fa)), b = t(sapply(R, fb)), c = t(sapply(R, fc)), cn = cn)
saveRDS(z, file.path(root, "tables", paste0(S, "_second.rds")))
cat(S, "a:", round(apply(replace(z$a, is.na(z$a), Inf), 2, median), 3), "| b:", round(apply(z$b, 2, median), 3), "| c:", round(apply(z$c, 2, median), 3), "\n")
