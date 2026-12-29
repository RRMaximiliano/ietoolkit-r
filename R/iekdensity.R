#' Kernel densities of an outcome by treatment arm
#'
#' `iekdensity()` is the R port of the Stata command `iekdensity`. It draws
#' the kernel density of a variable for each treatment arm, and can add
#' vertical lines at a statistic of each arm and a note with the treatment
#' effect estimated by regression.
#'
#' @section Kernel density:
#' Stata draws each density with `twoway kdensity`, and `iekdensity()`
#' computes the same estimate. The density is evaluated at `n` equally
#' spaced points (300 by default) from the minimum to the maximum of the
#' variable in the arm. The default kernel is Stata's Epanechnikov kernel,
#' `K(z) = 3/4 (1 - z^2/5) / sqrt(5)` for `|z| < sqrt(5)`. The estimate is
#' computed exactly at each point, whereas [stats::density()] bins the data
#' and uses a different default bandwidth and grid. The default
#' bandwidth is Stata's `0.9 * min(sd, IQR / 1.349) / N^(1/5)`, where the
#' standard deviation, the quartiles and `N` are those of Stata's
#' `summarize, detail`, with weights when weights are given. The other
#' kernels are `epan2`, `biweight`, `cosine`, `gaussian`, `parzen`,
#' `rectangle` and `triangle`, defined as in Stata.
#'
#' @section Statistics and treatment effects:
#' `stat` adds a dashed vertical line for each arm at the unweighted
#' statistic Stata's `summarize, detail` reports (`mean`, `min`, `max`, or a
#' percentile `p1` to `p99`; `"median"` is accepted for `p50`). With
#' `effect = TRUE` the outcome is regressed on the treatment indicator (two
#' arms) or on one indicator per treatment arm with `control` as the omitted
#' arm, with `absorb` fixed effects and the variance estimator in
#' `regressionoptions`. The note reports each coefficient and its standard
#' error in `effectformat`, stars for p-values below 0.10, 0.05 and 0.01, and
#' the number of observations. As in Stata, the arms in the note of a
#' multi-arm graph are numbered 1, 2, ... in the order of their codes, not by
#' their codes.
#'
#' @section Differences from Stata:
#' The graph is drawn with base R graphics in the style of Stata's
#' `s2color` scheme, which `iekdensity` sets when no colors are given; it is
#' not pixel-identical. Stata's twoway options are replaced by `...`,
#' arguments for [graphics::plot.default()] such as `xlim`, `main` or `xlab`.
#' `kdensityoptions` supports `kernel()`, `bwidth()` and `n()`; other
#' `kdensity` options (line styles) are ignored with a warning.
#' `regressionoptions` supports `robust`, `vce(robust)`, `vce(cluster var)`
#' and `cluster(var)`. Importance weights are not allowed because Stata's
#' `twoway kdensity` does not allow them.
#'
#' @param data A data frame.
#' @param var Name of the numeric outcome whose distribution is drawn.
#' @param by Name of the numeric treatment variable (a dummy or a variable
#'   with one integer code per arm). Value labels (the `labels` attribute)
#'   are used in the legend.
#' @param subset Optional logical expression evaluated in `data`, the
#'   equivalent of Stata's `if`.
#' @param weights Name of a weight variable, or a numeric vector.
#' @param weight_type `"aweight"` or `"fweight"` (Stata abbreviations are
#'   accepted).
#' @param color Colors of the arms, one per arm in the order of the codes of
#'   `by`. Stata color names, `"R G B"` strings and R colors are accepted.
#'   Default: Stata's navy, maroon, forest green, dark orange, teal and
#'   cranberry.
#' @param stat Statistic drawn as a vertical line for each arm: `"mean"`,
#'   `"min"`, `"max"`, `"p1"`, `"p5"`, `"p10"`, `"p25"`, `"p50"` (or
#'   `"median"`), `"p75"`, `"p90"`, `"p95"` or `"p99"`.
#' @param statstyle Style of the statistic lines: a list of arguments for
#'   [graphics::abline()] such as `list(lty = 1, lwd = 2)`, or a Stata string
#'   such as `"lpattern(solid) lwidth(thick)"`. Requires `stat`.
#' @param effect Add a note with the treatment effect.
#' @param control Code of `by` for the control arm. Required for the
#'   treatment effect when `by` is not a 0/1 dummy.
#' @param effectformat Stata format of the coefficients and standard errors
#'   in the note (`f`, `fc`, `g`, `gc` or `e`). Default `"%9.3f"`.
#' @param absorb Name of a fixed-effects variable for the treatment-effect
#'   regression (Stata's `areg, absorb()`). Requires `effect`.
#' @param regressionoptions Variance options of the treatment-effect
#'   regression as a Stata string, such as `"vce(cluster village)"` or
#'   `"robust"`. Requires `effect`.
#' @param kdensityoptions Kernel options as a Stata string, such as
#'   `"kernel(epan2) bwidth(500) n(100)"`, or a list with elements `kernel`,
#'   `bwidth` and `n`.
#' @param save Path of a file to save the graph to (`png`, `tiff`, `jpeg`,
#'   `pdf`, `svg`, `ps` or `eps`). When `save` is given the graph is only
#'   written to the file.
#' @param width,height Size of the saved graph in pixels (inches times 100
#'   for vector formats).
#' @param ... Graphical arguments passed to [graphics::plot.default()].
#'
#' @return Invisibly, a list with
#'   * `densities`: a data frame with the arm code (`group`), its legend
#'     `label`, the evaluation points `x` and the `density`.
#'   * `bandwidths`: one row per arm with the bandwidth, kernel, number of
#'     points and number of observations.
#'   * `stats`: one row per arm with the value of `stat` (or `NULL`).
#'   * `effect`: one row per treatment arm with the coefficient, standard
#'     error, p-value and stars (or `NULL`), `N` the number of observations
#'     in the regression, and `note` the lines of the note.
#'   * `fit`: the treatment-effect regression (coefficients `b`, variance `V`,
#'     `df_r` and so on), or `NULL`.
#' @export
#' @examples
#' res <- iekdensity(ie_sample, "consumption", by = "treatment", stat = "mean",
#'                   effect = TRUE, control = 0, absorb = "district",
#'                   regressionoptions = "vce(cluster village)",
#'                   save = file.path(tempdir(), "iekdensity.png"))
#' res$effect
#' res$note
iekdensity <- function(data, var, by, subset = NULL, weights = NULL,
                       weight_type = "aweight", color = NULL, stat = NULL,
                       statstyle = NULL, effect = FALSE, control = NULL,
                       effectformat = NULL, absorb = NULL,
                       regressionoptions = NULL, kdensityoptions = NULL,
                       save = NULL, width = 800, height = 581, ...) {

  stopifnot(is.data.frame(data))
  data <- as.data.frame(data)
  if (missing(var) || !is.character(var) || length(var) != 1L) {
    stop("`var` must be the name of one variable.", call. = FALSE)
  }
  if (missing(by) || !is.character(by) || length(by) != 1L) {
    stop("The argument `by` is required and must name one variable.", call. = FALSE)
  }
  check_vars(data, var, "var")
  check_vars(data, by, "by")
  if (!is.numeric(data[[var]])) stop("`var` must be a numeric variable.", call. = FALSE)

  w_all <- resolve_weights(data, weights)
  if (!is.null(w_all)) data$.iek_w <- w_all

  # ---- sample (Stata: marksample touse, novarlist; drop if missing(by)) -----
  sub <- eval(substitute(subset), data, parent.frame())
  if (!is.null(sub)) {
    if (!is.logical(sub) || length(sub) != nrow(data)) {
      stop("`subset` must evaluate to a logical vector with one value per row.",
           call. = FALSE)
    }
    data <- subset_rows(data, !is.na(sub) & sub)
  }
  byx <- data[[by]]
  if (is.factor(byx)) {
    gc <- group_codes(byx)
    labs <- gc$labels
    byx <- gc$codes
  } else if (is.numeric(byx) || is.logical(byx)) {
    labs <- value_labels(byx)
    byx <- as.numeric(byx)
  } else {
    stop("The variable listed in by (", by, ") is not a numeric variable.",
         call. = FALSE)
  }
  data <- subset_rows(data, !is.na(byx))
  byx <- byx[!is.na(byx)]
  if (any(byx != round(byx))) {
    stop("The variable in by (", by, ") is not a categorical variable. The ",
         "variable may only include integers where each integer indicates which ",
         "group each observation belongs to.", call. = FALSE)
  }
  levels <- sort(unique(byx))
  n_groups <- length(levels)
  y <- as.numeric(data[[var]])
  w <- if (is.null(w_all)) NULL else data$.iek_w
  wtype <- NULL
  if (!is.null(w)) {
    wtype <- ie_weight_type(weight_type)
    if (!wtype %in% c("aweight", "fweight")) {
      stop("Only analytic (aweight) and frequency (fweight) weights are allowed, ",
           "as in Stata's twoway kdensity.", call. = FALSE)
    }
  }

  # ---- colors --------------------------------------------------------------
  default_colors <- c("navy", "maroon", "forest_green", "dkorange", "teal",
                      "cranberry")
  if (is.null(color)) {
    cols <- default_colors[(seq_len(n_groups) - 1L) %% length(default_colors) + 1L]
  } else {
    if (length(color) == 1L && grepl("\\s", trimws(color)) &&
        !grepl("^[0-9 .]+$", trimws(color))) {
      color <- strsplit(trimws(color), "\\s+")[[1]]
    }
    if (length(color) > n_groups) {
      stop("The number of colors you specified in color is higher than the number ",
           "of categories in the treatment variable by. Please define one color ",
           "for each category.", call. = FALSE)
    }
    if (length(color) < n_groups) {
      stop("The number of colors you specified in color is smaller than the number ",
           "of categories in the treatment variable by. Please define one color ",
           "for each category.", call. = FALSE)
    }
    cols <- color
  }
  cols <- vapply(cols, iegraph_stata_color, character(1), option = "color")
  names(cols) <- as.character(levels)

  # ---- control and effect options ------------------------------------------
  if (!is.null(control)) {
    if (length(control) != 1L || !control %in% levels) {
      stop("The code listed in control (", paste(control, collapse = " "),
           ") is not used in by (", by, ").", call. = FALSE)
    }
  }
  if (!effect) {
    if (!is.null(absorb)) {
      stop("absorb requires the option effect to be specified.", call. = FALSE)
    }
    if (!is.null(regressionoptions)) {
      stop("regressionoptions requires the option effect to be specified.",
           call. = FALSE)
    }
  }
  if (!is.null(absorb)) check_vars(data, absorb, "absorb")

  # Groups in the order they are drawn, with their legend labels. When a
  # control arm is used, Stata recodes the arms to 0 (control), 1, 2, ...
  aux <- NULL
  if (effect || (n_groups == 2L && !is.null(control))) {
    if (n_groups > 2L && is.null(control)) {
      stop("The treatment variable in by is a factor variable. If you want to ",
           "compute the treatment effect, you need to indicate which value is ",
           "referred to the control group using the option control.", call. = FALSE)
    }
    if (n_groups == 2L && is.null(control) && !identical(levels, c(0, 1))) {
      stop("The treatment variable in by is not a 0/1 dummy variable. If you want ",
           "to compute the treatment effect, you need to indicate which value is ",
           "referred to the control group using the option control.", call. = FALSE)
    }
    if (!is.null(control)) {
      order_codes <- c(control, setdiff(levels, control))
      aux <- match(byx, order_codes) - 1L
      if (n_groups == 2L) aux <- as.integer(byx != control)
    }
  }
  if (!is.null(aux) && n_groups > 2L) {
    # Multiple arms with effect: groups are the recoded arms 0, 1, 2, ...
    group <- aux
    codes <- seq_len(n_groups) - 1L
    orig <- order_codes
    labels <- if (is.null(labs)) as.character(codes) else
      iekdensity_label(labs, orig)
    gcols <- cols[as.character(levels)][seq_len(n_groups)]
  } else if (!is.null(aux)) {
    # Two arms with a control code: the recoded dummy, labelled with the
    # labels of the original codes 0 and 1 (as Stata does)
    group <- aux
    codes <- c(0L, 1L)
    labels <- if (is.null(labs)) as.character(codes) else iekdensity_label(labs, codes)
    gcols <- cols[seq_len(2L)]
  } else {
    group <- byx
    codes <- levels
    labels <- if (is.null(labs)) stata_num(codes) else iekdensity_label(labs, codes)
    gcols <- cols
  }
  names(gcols) <- as.character(codes)

  # ---- treatment effect ----------------------------------------------------
  eff <- NULL
  note <- NULL
  fit <- NULL
  N <- NULL
  if (effect) {
    fmt <- if (is.null(effectformat)) "%9.3f" else effectformat
    parse_stata_format(fmt)
    vce <- iekdensity_parse_regopts(regressionoptions)
    tvar <- if (is.null(aux)) byx else aux
    X <- ie_dummies(tvar, "tmt")
    if (!is.null(absorb)) {
      X <- cbind(X, ie_dummies(as.numeric(data[[absorb]]), "absorb"))
    }
    cl <- NULL
    if (vce$type == "cluster") {
      check_vars(data, vce$cluster, "regressionoptions")
      cl <- data[[vce$cluster]]
    }
    fit <- ie_reg(y, X, w = w, wtype = wtype, vce = vce$type, cluster = cl)
    terms <- grep("[.]tmt$", names(fit$b), value = TRUE)
    beta <- fit$b[terms]
    se <- sqrt(diag(fit$V)[terms])
    pval <- 2 * stats::pt(abs(beta / se), fit$df_r, lower.tail = FALSE)
    stars <- vapply(pval, function(p) strrep("*", sum(p < c(0.1, 0.05, 0.01))),
                    character(1))
    N <- fit$N
    eff <- data.frame(arm = seq_along(terms), beta = unname(beta),
                      se = unname(se), pvalue = unname(pval),
                      stars = unname(stars), stringsAsFactors = FALSE)
    b_txt <- stata_format(beta, fmt)
    se_txt <- stata_format(se, fmt)
    if (length(terms) == 1L) {
      note <- paste0("Treatment effect = ", b_txt, " (", se_txt, ")", stars,
                     ". N = ", stata_num(N), ".")
    } else {
      note <- c("{bf:Treatment effects} =",
                paste0("  [", by, " == ", seq_along(terms), "] ", b_txt, " (",
                       se_txt, ")", stars, ";"),
                paste0("  N = ", stata_num(N), "."))
    }
  }

  # ---- statistics ----------------------------------------------------------
  stats_df <- NULL
  if (is.null(stat) && !is.null(statstyle)) {
    stop("statstyle requires the option stat to be specified.", call. = FALSE)
  }
  line_style <- list(lty = 2, lwd = 1.3)
  if (!is.null(stat)) {
    allowed <- c("mean", "min", "max", "p1", "p5", "p10", "p25", "p50", "p75",
                 "p90", "p95", "p99")
    if (identical(stat, "median")) stat <- "p50"
    if (length(stat) != 1L || !stat %in% allowed) {
      stop("The stat you selected cannot be shown in the graph. The available ",
           "statistics are: ", paste(allowed, collapse = ", "), ".", call. = FALSE)
    }
    vals <- vapply(codes, function(g) {
      iekdensity_stat(y[group == g & !is.na(y)], stat)
    }, numeric(1))
    stats_df <- data.frame(group = codes, label = labels, stat = stat,
                           value = vals, stringsAsFactors = FALSE)
    if (!is.null(statstyle)) line_style <- iekdensity_statstyle(statstyle)
  }

  # ---- densities (Stata: twoway kdensity var if group == g) ----------------
  kopt <- iekdensity_parse_kopts(kdensityoptions)
  dens <- list()
  bws <- list()
  for (i in seq_along(codes)) {
    g <- codes[i]
    use <- group == g & !is.na(y)
    if (!is.null(w)) use <- use & !is.na(w) & w > 0
    if (!any(use)) {
      stop("There are no observations of ", var, " for ", by, " group ",
           labels[i], ".", call. = FALSE)
    }
    kd <- iekdensity_kde(y[use], w = if (is.null(w)) NULL else w[use],
                         wtype = wtype, kernel = kopt$kernel, bwidth = kopt$bwidth,
                         n = kopt$n)
    dens[[i]] <- data.frame(group = g, label = labels[i], x = kd$x,
                            density = kd$density, stringsAsFactors = FALSE)
    bws[[i]] <- data.frame(group = g, label = labels[i], bwidth = kd$bwidth,
                           kernel = kopt$kernel, n = kopt$n, N = kd$N,
                           stringsAsFactors = FALSE)
  }
  dens <- do.call(rbind, dens)
  bws <- do.call(rbind, bws)

  if (!is.null(save)) save <- iegraph_check_save(save)
  xtitle <- var_label(data[[var]])
  draw <- function() {
    iekdensity_draw(dens, codes = codes, labels = labels, cols = gcols,
                    stats = stats_df, line_style = line_style, note = note,
                    xtitle = xtitle, binary = n_groups == 2L, ...)
  }
  if (is.null(save)) {
    draw()
  } else {
    iegraph_save(save, draw, width = width, height = height)
  }

  invisible(list(densities = dens, bandwidths = bws, stats = stats_df,
                 effect = eff, N = N, note = note, fit = fit, file = save))
}

#' Value labels of codes, falling back to the code (Stata: `: label (var) #`)
#' @noRd
iekdensity_label <- function(labs, codes) {
  out <- unname(labs[as.character(codes)])
  out[is.na(out)] <- stata_num(codes[is.na(out)])
  out
}

#' Percentile as Stata's summarize, detail computes it
#'
#' With cumulative weights W(i) of the sorted data and P = W * p / 100, the
#' percentile is the mean of x(i) and x(i+1) when W(i) = P, and x(i) for the
#' first i with W(i) > P otherwise.
#' @noRd
iekdensity_pctile <- function(x, p, w = NULL) {
  o <- order(x)
  x <- x[o]
  w <- if (is.null(w)) rep(1, length(x)) else w[o]
  W <- cumsum(w)
  P <- W[length(W)] * p / 100
  i <- which(W >= P)[1L]
  if (W[i] == P && i < length(x)) (x[i] + x[i + 1L]) / 2 else x[i]
}

#' A statistic of summarize, detail (unweighted, as iekdensity uses it)
#' @noRd
iekdensity_stat <- function(x, stat) {
  if (length(x) == 0L) return(NA_real_)
  switch(stat,
    mean = mean(x),
    min = min(x),
    max = max(x),
    iekdensity_pctile(x, as.numeric(sub("^p", "", stat)))
  )
}

#' Kernel functions as defined by Stata's kdensity
#' @noRd
iekdensity_kernel <- function(z, kernel) {
  a <- abs(z)
  switch(kernel,
    epanechnikov = ifelse(a < sqrt(5), 0.75 * (1 - z^2 / 5) / sqrt(5), 0),
    epan2 = ifelse(a < 1, 0.75 * (1 - z^2), 0),
    biweight = ifelse(a < 1, 15 / 16 * (1 - z^2)^2, 0),
    cosine = ifelse(a < 0.5, 1 + cos(2 * pi * z), 0),
    gaussian = stats::dnorm(z),
    parzen = ifelse(a <= 0.5, 4 / 3 - 8 * z^2 + 8 * a^3,
                    ifelse(a <= 1, 8 * (1 - a)^3 / 3, 0)),
    rectangle = ifelse(a < 1, 0.5, 0),
    triangle = ifelse(a < 1, 1 - a, 0)
  )
}

#' Kernel density as Stata's twoway kdensity computes it
#'
#' The bandwidth defaults to 0.9 * min(sd, IQR / 1.349) / N^0.2 from a
#' weighted summarize, detail; the grid has n points from min(x) to max(x)
#' built by repeated addition of (max - min) / (n - 1).
#' @noRd
iekdensity_kde <- function(x, w = NULL, wtype = NULL, kernel = "epanechnikov",
                           bwidth = 0, n = 300L) {
  ww <- if (is.null(w)) rep(1, length(x)) else w
  N <- if (!is.null(w) && identical(wtype, "fweight")) sum(ww) else length(x)
  h <- bwidth
  if (is.null(h) || h == 0) {
    wn <- ww * N / sum(ww)
    m <- sum(wn * x) / sum(wn)
    sdv <- sqrt(sum(wn * (x - m)^2) / (N - 1))
    iqr <- iekdensity_pctile(x, 75, w) - iekdensity_pctile(x, 25, w)
    h <- min(sdv, iqr / 1.349)
    if (is.na(h) || h <= 0) h <- sdv
    h <- 0.9 * h / N^0.2
  }
  lo <- min(x)
  hi <- max(x)
  grid <- if (n >= 2L) cumsum(c(lo, rep((hi - lo) / (n - 1L), n - 1L))) else lo
  sw <- sum(ww)
  dens <- vapply(grid, function(g) {
    sum(ww * iekdensity_kernel((g - x) / h, kernel)) / (h * sw)
  }, numeric(1))
  list(x = grid, density = dens, bwidth = h, N = N)
}

#' Parse kdensityoptions: kernel(), bwidth() and n()
#' @noRd
iekdensity_parse_kopts <- function(opts) {
  out <- list(kernel = "epanechnikov", bwidth = 0, n = 300L)
  if (is.null(opts)) return(out)
  if (is.list(opts)) {
    if (!is.null(opts$kernel)) out$kernel <- iekdensity_kernel_name(opts$kernel)
    if (!is.null(opts$bwidth)) out$bwidth <- as.numeric(opts$bwidth)
    if (!is.null(opts$n)) out$n <- as.integer(opts$n)
  } else {
    s <- paste(opts, collapse = " ")
    tok <- regmatches(s, gregexpr("[A-Za-z_][A-Za-z0-9_]*(\\([^)]*\\))?", s))[[1]]
    ignored <- character(0)
    for (t in tok) {
      name <- sub("\\(.*$", "", t)
      arg <- if (grepl("\\(", t)) sub("^[^(]*\\((.*)\\)$", "\\1", t) else NA
      if (name %in% c("k", "ke", "ker", "kern", "kerne", "kernel")) {
        out$kernel <- iekdensity_kernel_name(arg)
      } else if (name %in% c("bw", "bwi", "bwid", "bwidt", "bwidth", "w", "wi",
                             "wid", "widt", "width")) {
        out$bwidth <- as.numeric(arg)
      } else if (name == "n") {
        out$n <- as.integer(arg)
      } else if (is.na(arg) && !is.na(iekdensity_kernel_name(name, error = FALSE))) {
        out$kernel <- iekdensity_kernel_name(name)
      } else {
        ignored <- c(ignored, t)
      }
    }
    if (length(ignored)) {
      warning("These kdensityoptions are not supported and were ignored: ",
              paste(ignored, collapse = " "), ".", call. = FALSE)
    }
  }
  if (is.na(out$bwidth) || out$bwidth < 0) {
    stop("The bandwidth in kdensityoptions must be positive.", call. = FALSE)
  }
  if (is.na(out$n) || out$n < 1L) {
    stop("Option n() in kdensityoptions requires a positive integer.", call. = FALSE)
  }
  out
}

#' Resolve an abbreviated kernel name as Stata's _get_kernel_name does
#' @noRd
iekdensity_kernel_name <- function(x, error = TRUE) {
  kernels <- c("epan2", "epanechnikov", "biweight", "cosine", "gaussian",
               "parzen", "rectangle", "triangle")
  minabb <- c(5, 2, 2, 3, 3, 3, 3, 3)
  x <- trimws(as.character(x))
  for (i in seq_along(kernels)) {
    if (nchar(x) >= minabb[i] && startsWith(kernels[i], x)) return(kernels[i])
  }
  if (error) stop("Invalid kernel function '", x, "'.", call. = FALSE)
  NA_character_
}

#' Parse regressionoptions into a variance type and cluster variable
#' @noRd
iekdensity_parse_regopts <- function(opts) {
  out <- list(type = "ols", cluster = NULL)
  if (is.null(opts) || !nzchar(trimws(paste(opts, collapse = " ")))) return(out)
  s <- trimws(paste(opts, collapse = " "))
  tok <- regmatches(s, gregexpr("[A-Za-z_][A-Za-z0-9_]*(\\([^)]*\\))?", s))[[1]]
  robust <- c("r", "ro", "rob", "robu", "robus", "robust")
  for (t in tok) {
    name <- sub("\\(.*$", "", t)
    arg <- if (grepl("\\(", t)) trimws(sub("^[^(]*\\((.*)\\)$", "\\1", t)) else NA
    if (name %in% robust && is.na(arg)) {
      out$type <- "robust"
    } else if (name %in% c("cl", "clu", "clus", "clust", "cluste", "cluster") &&
               !is.na(arg)) {
      out <- list(type = "cluster", cluster = arg)
    } else if (name == "vce" && !is.na(arg)) {
      parts <- strsplit(arg, "\\s+")[[1]]
      if (parts[1] %in% robust) {
        out$type <- "robust"
      } else if (parts[1] %in% c("cl", "clu", "clus", "clust", "cluste", "cluster") &&
                 length(parts) == 2L) {
        out <- list(type = "cluster", cluster = parts[2])
      } else {
        stop("vce(", arg, ") in regressionoptions is not supported. Use ",
             "vce(robust) or vce(cluster varname).", call. = FALSE)
      }
    } else {
      stop("The regression option '", t, "' is not supported. Use robust, ",
           "vce(robust), vce(cluster varname) or cluster(varname).", call. = FALSE)
    }
  }
  out
}

#' Line style of the statistic lines from a list or a Stata string
#' @noRd
iekdensity_statstyle <- function(x) {
  out <- list(lty = 2, lwd = 1.3)
  if (is.list(x)) {
    out[names(x)] <- x
    return(out)
  }
  s <- paste(x, collapse = " ")
  patterns <- c(solid = 1, dash = 2, dot = 3, dash_dot = 4, longdash = 5,
                longdash_dot = 6, shortdash = "44", shortdash_dot = "4414",
                blank = 0)
  widths <- c(none = 0, vvthin = 0.3, vthin = 0.5, thin = 0.8, medthin = 1,
              medium = 1.3, medthick = 1.8, thick = 2.5, vthick = 3.5,
              vvthick = 5, vvvthick = 7)
  tok <- regmatches(s, gregexpr("[A-Za-z_]+\\([^)]*\\)", s))[[1]]
  rest <- trimws(gsub("[A-Za-z_]+\\([^)]*\\)", "", s))
  if (nzchar(rest)) stop("statstyle was incorrectly specified: ", s, call. = FALSE)
  for (t in tok) {
    name <- sub("\\(.*$", "", t)
    arg <- trimws(sub("^[^(]*\\((.*)\\)$", "\\1", t))
    if (name %in% c("lp", "lpattern")) {
      if (!arg %in% names(patterns)) {
        stop("Unknown line pattern '", arg, "' in statstyle.", call. = FALSE)
      }
      p <- patterns[[arg]]
      out$lty <- if (grepl("^[0-9]$", p)) as.integer(p) else p
    } else if (name %in% c("lw", "lwidth")) {
      if (arg %in% names(widths)) {
        out$lwd <- widths[[arg]]
      } else if (!is.na(suppressWarnings(as.numeric(arg)))) {
        out$lwd <- as.numeric(arg)
      } else {
        stop("Unknown line width '", arg, "' in statstyle.", call. = FALSE)
      }
    } else {
      stop("The option ", name, "() is not supported in statstyle. Use ",
           "lpattern() and lwidth().", call. = FALSE)
    }
  }
  out
}

#' Draw the densities with base graphics (s2color-like layout)
#' @noRd
iekdensity_draw <- function(dens, codes, labels, cols, stats, line_style, note,
                            xtitle, binary, ...) {
  n_note <- length(note)
  leg <- c("Treatment assignment:", labels)
  ncol <- if (binary) length(leg) else 2L
  nrow <- ceiling(length(leg) / ncol)
  op <- graphics::par(bg = "#EAF2F3", mar = c(3.6, 4.2, 1.2, 1.5),
                      oma = c(1.6 * nrow + 1 + 1.05 * n_note, 0, 0, 0),
                      mgp = c(2.4, 0.6, 0))
  on.exit(graphics::par(op), add = TRUE)

  xvals <- dens$x
  if (!is.null(stats)) xvals <- c(xvals, stats$value)
  xa <- iegraph_axis_range(range(xvals, na.rm = TRUE))
  ya <- iegraph_axis_range(range(0, dens$density))
  args <- list(x = NA, type = "n", xlim = xa$lim, ylim = ya$lim, axes = FALSE,
               xlab = xtitle, ylab = "Density")
  user <- list(...)
  args[names(user)] <- user
  do.call(graphics::plot, args)
  usr <- graphics::par("usr")
  graphics::rect(usr[1], usr[3], usr[2], usr[4], col = "white", border = NA)
  graphics::abline(h = ya$ticks, col = "#EAF2F3", lwd = 1)

  if (!is.null(stats)) {
    for (i in seq_len(nrow(stats))) {
      col <- grDevices::adjustcolor(cols[as.character(stats$group[i])], alpha.f = 0.8)
      do.call(graphics::abline, c(list(v = stats$value[i], col = col), line_style))
    }
  }
  for (g in codes) {
    di <- dens[dens$group == g, ]
    graphics::lines(di$x, di$density, col = cols[as.character(g)], lwd = 1.3)
  }
  graphics::axis(1, at = xa$ticks, labels = iegraph_axis_labels(xa$ticks),
                 gap.axis = 0.25)
  graphics::axis(2, at = ya$ticks, labels = iegraph_axis_labels(ya$ticks),
                 gap.axis = 0.25)
  graphics::box(bty = "l")

  # Legend under the plot: a title entry, then one entry per group, filled by
  # rows (one row for two groups, two columns otherwise), as in Stata
  lcol <- c(NA, cols)
  lty <- c(0, rep(1, length(labels)))
  ord <- as.vector(matrix(c(seq_along(leg), rep(NA, nrow * ncol - length(leg))),
                          nrow = nrow, byrow = TRUE))
  ord <- ord[!is.na(ord)]
  y_leg <- graphics::grconvertY(0, "nfc", "user")
  lg <- graphics::legend(x = mean(usr[1:2]), y = y_leg, xjust = 0.5, yjust = 1,
                         legend = leg[ord], col = lcol[ord], lty = lty[ord],
                         lwd = 1.3, ncol = ncol, bg = "white", box.col = "black",
                         xpd = NA, seg.len = 3, x.intersp = 0.8,
                         text.width = max(graphics::strwidth(leg)))
  if (n_note) {
    # Stata's {bf:...} tags mark bold text
    font <- ifelse(grepl("\\{bf:", note), 2, 1)
    note <- gsub("\\{bf:([^}]*)\\}", "\\1", note)
    x_note <- graphics::grconvertX(0.08, "nfc", "user")
    line_h <- graphics::strheight("Mg", cex = 0.8) * 1.35
    y0 <- lg$rect$top - lg$rect$h - line_h * 0.4
    for (i in seq_len(n_note)) {
      graphics::text(x_note, y0 - (i - 1) * line_h, note[i], adj = c(0, 1),
                     cex = 0.8, font = font[i], xpd = NA)
    }
  }
  invisible(NULL)
}
