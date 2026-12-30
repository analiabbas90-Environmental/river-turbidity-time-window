# =============================================================================
# 01_exchange_rate_tests.R
#
# Purpose : tests 1-3 of plan, for one system and one model type.
#           Test 1: error for n = 25-800 training pairs with a gap of 0-3 days.
#           Test 2: field visits every 14 days, windows of 0, 1, 2, 3 days.
# Input   : the *_pairs_all_dt.csv files of the six systems (folder EX_DATA)
# Output  : tables\<system>_<model>_<first draw>.rds
# Usage   : Rscript 01_exchange_rate_tests.R uc rf 1 25
#           systems: uc oh nk te mk dl | models: rf rfbig lm | first and last draw
#           The study uses draws 1-200, in parts of 25 that can run side by side.
# =============================================================================
library(ranger)
arg <- commandArgs(TRUE); S <- arg[1]; MODEL <- arg[2]; R <- as.integer(arg[3]):as.integer(arg[4])
root <- Sys.getenv("EX_ROOT", "E:/More River Researchs/exchange_rate"); data <- Sys.getenv("EX_DATA", "E:/More River Researchs/exchange_rate/data")
FILES <- c(uc = "uc_pairs_all_dt.csv", oh = "oh_pairs_all_dt.csv", nk = "nk_pairs_all_dt.csv",
           te = "te_pairs_all_dt.csv", mk = "mk_pairs_all_dt.csv", dl = "dl_pairs_all_dt.csv")
PRED <- c("B2","B3","B4","B5","B6","B7","B8","B8A","B11","B12","NDWI","MNDWI","NDVI","NDCI","NDTI",
          "Blue_Green","Green_Red","Red_Green","RedEdge_Red","NIR_Red")
SEED <- 42; NS <- c(25, 50, 100, 200, 400, 800); KS <- 0:3; YEARS <- c(1, 2, 4); W <- 0:3; NST <- 5
a <- read.csv(file.path(data, FILES[[S]]))
a <- a[a$matched == "True", ]; if ("flag_main" %in% names(a)) a <- a[a$flag_main == "True", ]
if ("year_group" %in% names(a)) a$year <- a$year_group
a$key <- paste(a$station, a$image_date); img <- a[a$dt == 0, ]
L <- sapply(-5:5, function(k) { b <- a[a$dt == k, ]; b$log_turbidity[match(img$key, b$key)] }); colnames(L) <- -5:5
stopifnot(!anyNA(L)); o <- L[, "0"]; X <- as.matrix(img[, PRED]); day <- as.integer(as.Date(img$image_date))
Z <- cbind(1, log(pmax(img$B4, .001)), log(pmax(img$B8A, .001)), pmin(pmax(img$NDTI, -1), 1))
yrs <- sort(unique(img$year)); block <- match(img$block14, unique(img$block14)); NB <- max(block)
fit <- function(i, y, te, seed, wt = NULL) {
  if (length(i) == 0) return(rep(NA_real_, length(te)))
  if (length(i) < 5) return(rep(mean(y), length(te)))
  if (MODEL == "lm") { b <- qr.coef(qr(Z[i, ]), y); b[is.na(b)] <- 0
    return(pmin(pmax(drop(Z[te, ] %*% b), min(y)), max(y))) }
  node <- if (MODEL == "rf") 5 else max(5, round(length(i) / 10))
  m <- ranger(x = X[i, , drop = FALSE], y = y, num.trees = 200, mtry = 3, min.node.size = node,
              seed = seed, num.threads = 1, case.weights = wt)
  predict(m, X[te, , drop = FALSE], num.threads = 1)$predictions
}
lab <- function(i, g) L[cbind(i, g + 6L)]                       # value on day g from the image
bsum <- function(e2) { z <- numeric(NB); t <- tapply(e2, block, sum); z[as.integer(names(t))] <- t; z }

# ---- test 1 ----------------------------------------------------------------------
cs <- expand.grid(k = KS, n = NS)
one1 <- function(r) {
  E <- matrix(NA_real_, length(o), nrow(cs))
  for (v in yrs) { te <- which(img$year == v); tr <- which(img$year != v)
    set.seed(SEED + 1000 * r + v); p <- tr[sample.int(length(tr))]; sgn <- ifelse(runif(length(p)) < .5, 1L, -1L)
    for (j in seq_len(nrow(cs))) { h <- seq_len(min(cs$n[j], length(p)))
      E[te, j] <- (fit(p[h], lab(p[h], sgn[h] * cs$k[j]), te, SEED + r) - o[te])^2 } }
  list(rmse = sqrt(colMeans(E)), bl = apply(E, 2, bsum))
}
# ---- test 2 ----------------------------------------------------------------------
full <- yrs[tabulate(match(img$year, yrs)) >= 100]              # a field programme needs years with enough images
cp <- expand.grid(w = W, T = YEARS)
one2 <- function(r) {
  E <- matrix(NA_real_, length(o), nrow(cp)); N <- matrix(0, length(yrs), nrow(cp))
  for (v in yrs) { te <- which(img$year == v); set.seed(SEED + 5000 * r + v)
    st <- sample(unique(img$station), NST); ty <- setdiff(full, v); start <- sample.int(14, 1)
    tie <- if (runif(1) < .5) 1L else -1L
    u <- which(img$station %in% st & img$year != v)
    g <- ((start - day[u]) %% 14L); g <- ifelse(g > 7L, g - 14L, g)          # visit day minus image day
    g[g == 7L] <- 99L
    s0 <- runif(1)
    for (j in seq_len(nrow(cp))) { T <- cp$T[j]; first <- 1 + floor(s0 * (length(ty) - T + 1)); ys <- ty[first:(first + T - 1)]
      q <- which(abs(g) <= cp$w[j] & img$year[u] %in% ys)
      if (length(q)) { visit <- paste(img$station[u[q]], day[u[q]] + g[q])    # one image per visit: the nearest
        q <- q[order(visit, abs(g[q]), -tie * g[q])]; q <- q[!duplicated(sort(visit))] }
      N[match(v, yrs), j] <- length(q)
      E[te, j] <- (fit(u[q], lab(u[q], g[q]), te, SEED + r) - o[te])^2 } }
  list(rmse = sqrt(colMeans(E)), N = colMeans(N))
}
f <- file.path(root, "tables", sprintf("%s_%s_%03d.rds", S, MODEL, R[1]))
if (file.exists(f)) quit("no")                                   # finished parts are kept
t0 <- Sys.time(); R1 <- lapply(R, one1); R2 <- lapply(R, one2)
saveRDS(list(cs = cs, cp = cp, nb = tabulate(block, NB), draws = R,
             t1 = t(sapply(R1, `[[`, "rmse")), bl = Reduce(`+`, lapply(R1, `[[`, "bl")),
             t2 = t(sapply(R2, `[[`, "rmse")), N = t(sapply(R2, `[[`, "N"))), f)
cat(S, MODEL, range(R), format(Sys.time() - t0), "\n")
