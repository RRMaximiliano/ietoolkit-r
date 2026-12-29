# Linear regression engine that reproduces Stata's -regress-.
#
# The functions here are internal. They implement the point estimates,
# variance estimators and Wald tests of Stata's -regress- and -test- with
# the same small-sample corrections, so that every command in the package
# reports the same numbers as its Stata counterpart.

#' Expand a variable into indicator columns (Stata's `i.` operator)
#'
#' The lowest level is the omitted base category, as in Stata.
#' @noRd
ie_dummies <- function(x, name) {
  lev <- sort(unique(x[!is.na(x)]))
  if (length(lev) < 2L) {
    return(matrix(numeric(0), nrow = length(x), ncol = 0L))
  }
  lev <- lev[-1L]
  out <- vapply(lev, function(l) as.numeric(x == l), numeric(length(x)))
  out <- matrix(out, nrow = length(x))
  colnames(out) <- paste0(lev, ".", name)
  out
}

#' Build a design matrix from data columns
#'
#' Numeric columns enter linearly. Factor, character and logical columns
#' and any column named in `factors` enter as indicator sets with the
#' lowest level as base, mirroring Stata's `i.var`.
#' @noRd
ie_design <- function(data, vars, factors = character(0)) {
  if (length(vars) == 0L) {
    return(matrix(numeric(0), nrow = nrow(data), ncol = 0L))
  }
  cols <- lapply(vars, function(v) {
    x <- data[[v]]
    if (v %in% factors || is.factor(x) || is.character(x) || is.logical(x)) {
      if (is.factor(x)) x <- as.integer(x)
      ie_dummies(x, v)
    } else {
      m <- matrix(as.numeric(x), ncol = 1L)
      colnames(m) <- v
      m
    }
  })
  do.call(cbind, cols)
}

#' Normalise a weight type to one of "aweight", "fweight", "pweight", "iweight"
#' @noRd
ie_weight_type <- function(type) {
  if (is.null(type)) return(NULL)
  type <- tolower(type)
  map <- c(
    aweight = "aweight", aweights = "aweight", aw = "aweight",
    fweight = "fweight", fweights = "fweight", fw = "fweight",
    freq = "fweight", weight = "fweight",
    pweight = "pweight", pweights = "pweight", pw = "pweight",
    iweight = "iweight", iweights = "iweight", iw = "iweight"
  )
  if (!type %in% names(map)) {
    stop("Invalid weight type '", type, "'. Use one of: ",
         paste(names(map), collapse = ", "), ".", call. = FALSE)
  }
  unname(map[type])
}

#' Ordinary or weighted least squares with Stata's variance estimators
#'
#' @param y Numeric outcome.
#' @param X Numeric regressor matrix without the constant.
#' @param w Optional weights.
#' @param wtype Weight type, see `ie_weight_type()`.
#' @param vce One of "ols", "robust", "cluster" or "bootstrap".
#' @param cluster Cluster identifiers (required when `vce = "cluster"`).
#' @param constant Include a constant (always `TRUE` in this package).
#' @param reps,seed Bootstrap replications and seed.
#' @return A list with `b`, `V`, `N`, `N_clust`, `df_r`, `rss`, `r2`,
#'   `omitted` (names of regressors dropped for collinearity) and `k`.
#' @noRd
ie_reg <- function(y, X = NULL, w = NULL, wtype = NULL, vce = "ols",
                   cluster = NULL, constant = TRUE, reps = 50L, seed = NULL) {
  n0 <- length(y)
  if (is.null(X)) X <- matrix(numeric(0), nrow = n0, ncol = 0L)
  X <- as.matrix(X)
  if (constant) {
    X <- cbind(X, `_cons` = 1)
  }
  wtype <- ie_weight_type(wtype)

  # Sample: complete cases in all variables used, as -regress- does.
  ok <- !is.na(y) & stats::complete.cases(X)
  if (!is.null(w)) ok <- ok & !is.na(w) & w != 0
  if (vce == "cluster") ok <- ok & !is.na(cluster)
  y <- y[ok]
  X <- X[ok, , drop = FALSE]
  if (!is.null(w)) w <- w[ok]
  if (!is.null(cluster)) cluster <- cluster[ok]
  if (!is.null(w) && any(w < 0) && wtype != "iweight") {
    stop("Negative weights are not allowed.", call. = FALSE)
  }

  nobs <- length(y)
  if (nobs == 0L) {
    return(list(b = numeric(0), V = matrix(numeric(0), 0, 0), N = 0,
                N_clust = NA_real_, df_r = NA_real_, rss = NA_real_,
                r2 = NA_real_, omitted = colnames(X), k = 0L))
  }

  # Weight scaling as in Stata: aweights are normalised to sum to N,
  # fweights and iweights are used as is, pweights are normalised for the
  # point estimates and the robust variance does not depend on scale.
  if (is.null(w)) {
    wt <- rep(1, nobs)
    N <- nobs
  } else if (wtype == "aweight" || wtype == "pweight") {
    wt <- w * nobs / sum(w)
    N <- nobs
  } else if (wtype == "fweight") {
    if (any(w != round(w))) stop("Frequency weights must be integers.", call. = FALSE)
    wt <- w
    N <- sum(w)
  } else {
    # iweights: Stata reports the integer part of the sum of weights as N
    wt <- w
    N <- floor(sum(w))
  }
  if (!is.null(wtype) && wtype == "pweight" && vce == "ols") vce <- "robust"

  # Collinearity: drop later columns that are linear combinations of
  # earlier ones. The constant is moved first so it is never dropped
  # in favour of a regressor, matching -regress-'s handling.
  ord <- c(ncol(X), seq_len(ncol(X) - 1L))
  if (!constant) ord <- seq_len(ncol(X))
  sw <- sqrt(wt)
  Xw <- X[, ord, drop = FALSE] * sw
  keep_ord <- ie_independent_cols(Xw)
  keep <- sort(ord[keep_ord])
  omitted <- setdiff(colnames(X), colnames(X)[keep])
  Xk <- X[, keep, drop = FALSE]
  k <- ncol(Xk)

  XtWX <- crossprod(Xk * sw)
  XtWX_inv <- solve(XtWX)
  b <- drop(XtWX_inv %*% crossprod(Xk, wt * y))
  names(b) <- colnames(Xk)
  e <- drop(y - Xk %*% b)
  rss <- sum(wt * e^2)
  ybar <- sum(wt * y) / sum(wt)
  tss <- sum(wt * (y - ybar)^2)
  if (constant) {
    r2 <- if (tss > 0) 1 - rss / tss else NA_real_
    # Stata reports R-squared of exactly one when the residuals vanish.
    if (!is.na(r2) && rss <= tss * 1e-13) r2 <- 1
  } else {
    r2 <- NA_real_
  }
  df_r <- N - k
  N_clust <- NA_real_

  if (vce == "ols") {
    # With iweights Stata reports the truncated sum of weights as N and uses
    # it for df_r, but estimates the variance with sum(w) - k.
    df_v <- if (!is.null(wtype) && wtype == "iweight") sum(wt) - k else df_r
    V <- (rss / df_v) * XtWX_inv
  } else if (vce == "robust") {
    scores <- Xk * (wt * e)
    if (!is.null(wtype) && wtype == "fweight") {
      scores <- Xk * (sqrt(wt) * e)
    }
    meat <- crossprod(scores)
    V <- (N / (N - k)) * XtWX_inv %*% meat %*% XtWX_inv
  } else if (vce == "cluster") {
    scores <- Xk * (wt * e)
    g <- as.character(cluster)
    U <- rowsum(scores, g, reorder = FALSE)
    G <- nrow(U)
    meat <- crossprod(U)
    V <- ((N - 1) / (N - k)) * (G / (G - 1)) * XtWX_inv %*% meat %*% XtWX_inv
    df_r <- G - 1
    N_clust <- G
  } else if (vce == "bootstrap") {
    if (!is.null(seed)) set.seed(seed)
    draws <- matrix(NA_real_, nrow = reps, ncol = k)
    for (r in seq_len(reps)) {
      idx <- sample.int(nobs, nobs, replace = TRUE)
      fit <- try(stats::lm.wfit(Xk[idx, , drop = FALSE], y[idx], wt[idx]),
                 silent = TRUE)
      if (!inherits(fit, "try-error")) draws[r, ] <- fit$coefficients
    }
    draws <- draws[stats::complete.cases(draws), , drop = FALSE]
    V <- stats::cov(draws)
    df_r <- NA_real_
  } else {
    stop("Unknown vce type '", vce, "'.", call. = FALSE)
  }
  dimnames(V) <- list(names(b), names(b))

  list(b = b, V = V, N = N, N_clust = N_clust, df_r = df_r, rss = rss,
       r2 = r2, omitted = omitted, k = k, nobs = nobs, vce = vce)
}

#' Indices of linearly independent columns, keeping earlier columns first
#' @noRd
ie_independent_cols <- function(X, tol = 1e-9) {
  if (ncol(X) == 0L) return(integer(0))
  # Scale columns so the tolerance is relative, then use a pivoting QR
  # that only moves a column back when it is (near) dependent on the
  # columns to its left.
  scale <- sqrt(colSums(X^2))
  scale[scale == 0] <- 1
  q <- qr(sweep(X, 2L, scale, "/"), tol = tol, LAPACK = FALSE)
  sort(q$pivot[seq_len(q$rank)])
}

#' Standard error of a coefficient
#' @noRd
ie_se <- function(fit, name) {
  if (!name %in% names(fit$b)) return(NA_real_)
  sqrt(fit$V[name, name])
}

#' Wald test of linear restrictions that a set of coefficients equal zero
#'
#' Reproduces Stata's -test- and -testparm-: the F statistic is the Wald
#' statistic divided by the number of independent restrictions, with
#' `df_r` denominator degrees of freedom. Restrictions on omitted
#' coefficients are dropped, as are linearly dependent restrictions.
#' When `df_r` is missing (bootstrap) a chi-squared test is reported.
#' @noRd
ie_wald <- function(fit, names) {
  names <- intersect(names, names(fit$b))
  q <- length(names)
  if (q == 0L) return(list(F = NA_real_, p = NA_real_, df = 0L, chi2 = NA_real_))
  b <- fit$b[names]
  V <- fit$V[names, names, drop = FALSE]
  eg <- eigen(V, symmetric = TRUE)
  tol <- max(dim(V)) * max(eg$values) * 1e-12
  pos <- eg$values > tol
  rank <- sum(pos)
  if (rank == 0L) return(list(F = NA_real_, p = NA_real_, df = 0L, chi2 = NA_real_))
  Vinv <- eg$vectors[, pos, drop = FALSE] %*%
    (t(eg$vectors[, pos, drop = FALSE]) / eg$values[pos])
  W <- drop(t(b) %*% Vinv %*% b)
  if (is.na(fit$df_r)) {
    return(list(F = W / rank, p = stats::pchisq(W, rank, lower.tail = FALSE),
                df = rank, chi2 = W))
  }
  Fstat <- W / rank
  list(F = Fstat, p = stats::pf(Fstat, rank, fit$df_r, lower.tail = FALSE),
       df = rank, chi2 = W)
}
