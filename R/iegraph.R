#' Bar graph of treatment effects from a regression
#'
#' `iegraph()` is the R port of the Stata command `iegraph`. It takes a
#' regression of an outcome on treatment dummies and draws one bar for the
#' control group and one bar for each treatment dummy, with confidence
#' intervals and the number of observations in each group.
#'
#' @section Computation:
#' The control bar is the unweighted mean of the outcome among observations
#' in the estimation sample for which all dummies in `varlist` are zero. It is
#' not the regression constant, so the two differ when the model has
#' covariates or fixed effects. The bar of each treatment dummy is the control
#' mean plus the dummy's coefficient. The confidence interval of a treatment
#' bar is the control mean plus `coefficient +/- t * se`, where `t` is the
#' `(1 + confintval) / 2` quantile of a t distribution with the residual
#' degrees of freedom of the regression. Stars below a bar come from the test
#' that the coefficient is zero (`* p < 0.10`, `** p < 0.05`,
#' `*** p < 0.01`). The number below each treatment bar counts the
#' observations in the estimation sample for which the dummy is one.
#'
#' Stata writes these values to a text file with the format `%9.3f` and
#' reads them back to draw the graph, so the graph shows the values rounded
#' to three decimals. `iegraph()` does the same: `$data` holds the rounded
#' values that are drawn, and `$estimates` holds the values at full
#' precision.
#'
#' @section Variance and degrees of freedom:
#' By default the variance matrix and the residual degrees of freedom are
#' those of the `lm` fit, which equal Stata's `regress` without a `vce()`
#' option. To use robust or clustered standard errors, either set `vcov` to
#' `"robust"`, `"cluster"` (with `cluster`) or `"cluster varname"`, in which
#' case the variance is computed exactly as Stata's `regress, vce()` computes
#' it (HC1 for robust errors, and `G - 1` degrees of freedom for clustered
#' errors), or pass your own variance matrix in `vcov` together with the
#' matching degrees of freedom in `df` (Stata uses `G - 1` with `G` clusters).
#'
#' @section Model types:
#' The dummies must fit one of two models, which the command checks unless
#' `ignoredummytest = TRUE`. In the first model the dummies are mutually
#' exclusive treatment arms and the omitted category is the control group.
#' In the second model, a difference-in-differences, there are exactly three
#' dummies (time, treatment and their interaction) and the control bar is the
#' control group in the first period.
#'
#' @section Differences from Stata:
#' The graph is drawn with base R graphics and imitates the layout of Stata's
#' `stcolor` scheme; it is not pixel-identical. Stata's `baroptions()` and
#' twoway options are replaced by `baroptions`, a list of arguments for
#' [graphics::rect()], and `...`, arguments for [graphics::plot.default()]
#' such as `ylim`, `ylab`, `main` or `las`, which take precedence over the
#' defaults as Stata's twoway options do. `norestore` has no equivalent
#' because the prepared data are always returned. Stata's own `.gph` format
#' is not available: a `save` path without an extension gets `.png`.
#'
#' @param model A fitted [stats::lm()] model with an intercept.
#' @param varlist Character vector with the names of the treatment dummies,
#'   as they appear among the coefficients of `model`.
#' @param vcov Variance matrix of the coefficients, or one of `"robust"`,
#'   `"cluster"` or `"cluster varname"` to compute Stata's robust or
#'   clustered variance. Default: the OLS variance of `model`.
#' @param df Residual degrees of freedom used for the confidence intervals
#'   and tests. Default: those of `model`, or `G - 1` when `vcov` is
#'   `"cluster"`.
#' @param cluster Cluster variable for `vcov = "cluster"`: a column name in
#'   `data` or a vector with one value per observation used in `model`.
#' @param data The data frame used to fit `model`. Needed for `cluster` given
#'   as a column name and for `varlabels`; by default it is taken from the
#'   `data` argument of the `lm()` call.
#' @param noconfbars Do not draw confidence intervals.
#' @param confbarsnone Dummies in `varlist` whose confidence intervals are
#'   not drawn.
#' @param confintval Confidence level of the intervals, between 0 and 1.
#'   Default `0.95`.
#' @param barlabel Write the value of each bar above it.
#' @param barcolors Colors of the bars, recycled over the bars. Stata color
#'   names (`"navy"`), `"R G B"` strings and R colors are accepted.
#' @param mlabcolor,mlabposition,mlabsize Color, clock position (`12` above,
#'   `6` below, `3` right, `9` left, `0` centred) and size (a Stata
#'   text size such as `"medium"` or a number used as `cex`) of the bar
#'   labels. Require `barlabel = TRUE`.
#' @param baroptions A named list of arguments passed to [graphics::rect()]
#'   when drawing the bars, such as `list(border = NA)`.
#' @param barlabelformat Stata format of the bar labels, `%#.#f` or `%#.#e`.
#'   Default `"%9.1f"`.
#' @param greyscale,grayscale Use shades of gray instead of colors.
#' @param yzero Start the y-axis at zero. Ignored, with a warning, when the
#'   graph has both positive and negative values.
#' @param basictitle Title of the graph.
#' @param varlabels Use the variable labels of the dummies (the `label`
#'   attribute of the columns in `data`) in the legend instead of their names.
#' @param ignoredummytest Skip the checks that the dummies fit one of the two
#'   models described above.
#' @param save Path of a file to save the graph to. The format follows the
#'   extension: `png`, `tiff`, `jpeg`, `pdf`, `svg`, `ps` or `eps`. When
#'   `save` is given the graph is only written to the file.
#' @param width,height Size of the saved graph in pixels (inches times 100
#'   for `pdf`, `svg`, `ps` and `eps`).
#' @param ... Graphical arguments passed to [graphics::plot.default()].
#'
#' @return Invisibly, a list with
#'   * `data`: the data set Stata prepares to draw the graph (what
#'     `norestore` leaves in memory), one row per bar, with `position`,
#'     `xlabeled`, `mean`, `coeff`, `conf_int_min`, `conf_int_max`, `obs`,
#'     `star` and, with `barlabel`, `label`. Values are rounded as in Stata.
#'   * `estimates`: one row per dummy with the coefficient, standard error,
#'     p-value, stars, treatment mean and confidence bounds at full
#'     precision.
#'   * `ctl_mean`, `ctl_sd`, `ctl_N`: mean, standard deviation and number of
#'     observations of the outcome in the control group.
#'   * `df`, `tstat`, `confintval`: degrees of freedom, critical value and
#'     confidence level of the intervals.
#'   * `depvar`, `yzero_ticks` (the y-axis labels used by `yzero`, or
#'     `NULL`) and `file` (the saved file, or `NULL`).
#' @export
#' @examples
#' d <- ie_sample
#' d$tmt_a <- as.numeric(d$treatment == 1)
#' d$tmt_b <- as.numeric(d$treatment == 2)
#' fit <- lm(income ~ tmt_a + tmt_b + age + educ_years, data = d)
#' res <- iegraph(fit, c("tmt_a", "tmt_b"), vcov = "cluster village",
#'                basictitle = "Treatment effect on income",
#'                save = file.path(tempdir(), "iegraph.png"))
#' res$data
iegraph <- function(model, varlist, vcov = NULL, df = NULL, cluster = NULL,
                    data = NULL, noconfbars = FALSE, confbarsnone = NULL,
                    confintval = 0.95, barlabel = FALSE, barcolors = NULL,
                    mlabcolor = NULL, mlabposition = NULL, mlabsize = NULL,
                    baroptions = NULL, barlabelformat = NULL, greyscale = FALSE,
                    grayscale = FALSE, yzero = FALSE, basictitle = "",
                    varlabels = FALSE, ignoredummytest = FALSE, save = NULL,
                    width = 800, height = 480, ...) {

  # ---- model inputs (Stata: e(b), e(V), e(df_r), e(sample)) ---------------
  if (!inherits(model, "lm") || inherits(model, "glm") || inherits(model, "mlm")) {
    stop("`model` must be a linear regression fitted with lm().", call. = FALSE)
  }
  if (missing(varlist) || !is.character(varlist) || length(varlist) == 0L) {
    stop("`varlist` must name at least one treatment dummy.", call. = FALSE)
  }
  if (!is.numeric(confintval) || length(confintval) != 1L || confintval <= 0 ||
      confintval >= 1) {
    stop("`confintval` must be a single number between 0 and 1.", call. = FALSE)
  }
  if (is.null(data)) data <- iegraph_model_data(model)
  est <- iegraph_model(model, vcov = vcov, df = df, cluster = cluster, data = data)
  b <- est$b
  X <- est$X
  y <- est$y

  if (greyscale) grayscale <- TRUE
  for (v in varlist) {
    if (!v %in% names(b) || is.na(b[[v]]) || !v %in% colnames(X)) {
      stop("Dummy variable ", v, " was not included in the regression, or was ",
           "omitted from it.", call. = FALSE)
    }
  }
  D <- X[, varlist, drop = FALSE]
  coeff <- b[varlist]
  se <- sqrt(diag(est$V)[varlist])
  obs <- colSums(D == 1)

  if (!ignoredummytest) iegraph_test_dummies(D)

  if (!all(confbarsnone %in% varlist)) {
    stop("Variables defined in confbarsnone (", paste(confbarsnone, collapse = " "),
         ") cannot be found in the graph variable list.", call. = FALSE)
  }

  # ---- bar label options ---------------------------------------------------
  label_opts <- !is.null(barlabelformat) || !is.null(mlabposition) ||
    !is.null(mlabcolor) || !is.null(mlabsize)
  if (!barlabel && label_opts) {
    stop("Options barlabelformat, mlabsize, mlabposition and mlabcolor can only ",
         "be specified when barlabel is TRUE.", call. = FALSE)
  }
  label_pos <- 3L
  label_cex <- 1
  label_col <- "black"
  if (barlabel) {
    if (!is.null(barlabelformat)) {
      if (!grepl("^%", barlabelformat) || !grepl("[ef]$", barlabelformat) ||
          !grepl(".", barlabelformat, fixed = TRUE)) {
        stop("Option barlabelformat was incorrectly specified. Only fixed and ",
             "exponential formats are allowed, for example \"%9.2f\".", call. = FALSE)
      }
      parse_stata_format(barlabelformat)
    } else {
      barlabelformat <- "%9.1f"
    }
    if (!is.null(mlabposition)) label_pos <- iegraph_clock(mlabposition)
    if (!is.null(mlabsize)) label_cex <- iegraph_textsize(mlabsize)
    if (!is.null(mlabcolor)) {
      label_col <- if (mlabcolor %in% c("background", "bg")) "white" else
        if (mlabcolor %in% c("foreground", "fg")) "black" else
          iegraph_stata_color(mlabcolor, "mlabcolor")
    }
  }

  if (!is.null(save)) save <- iegraph_check_save(save)

  # ---- values (Stata: sum depvar if control, invt(), test) -----------------
  control <- apply(D, 1L, max) == 0
  ctl_N <- sum(control)
  ctl_mean <- mean(y[control])
  ctl_sd <- if (ctl_N > 1) stats::sd(y[control]) else NA_real_
  tstat <- stats::qt(confintval + (1 - confintval) / 2, est$df)
  fit <- list(b = b[!is.na(b)], V = est$V, df_r = est$df)
  pvalue <- vapply(varlist, function(v) ie_wald(fit, v)$p, numeric(1))
  star <- ifelse(pvalue < 0.01, "***", ifelse(pvalue < 0.05, "**",
                 ifelse(pvalue < 0.10, "*", "")))
  star[is.na(star)] <- ""
  ci_min <- coeff - tstat * se + ctl_mean
  ci_max <- coeff + tstat * se + ctl_mean
  tmt_mean <- ctl_mean + coeff

  legend_labels <- varlist
  if (varlabels) {
    legend_labels <- vapply(varlist, function(v) {
      if (!is.null(data) && v %in% names(data)) var_label(data[[v]]) else ""
    }, character(1))
  }

  estimates <- data.frame(
    var = varlist, coeff = unname(coeff), se = unname(se),
    pvalue = unname(pvalue), star = unname(star), mean = unname(tmt_mean),
    conf_int_min = unname(ci_min), conf_int_max = unname(ci_max),
    obs = unname(obs), stringsAsFactors = FALSE
  )
  rownames(estimates) <- NULL

  # The values Stata writes with %9.3f and reads back to draw the graph
  r3 <- function(x) {
    out <- rep(NA_real_, length(x))
    ok <- !is.na(x)
    out[ok] <- as.numeric(stata_format(x[ok], "%9.3f"))
    out
  }
  nob <- varlist %in% confbarsnone
  plot_data <- data.frame(
    position = seq_len(length(varlist) + 1L),
    xlabeled = c("Control", unname(legend_labels)),
    mean = r3(c(ctl_mean, tmt_mean)),
    coeff = r3(c(NA, coeff)),
    conf_int_min = r3(c(NA, ifelse(nob, NA, ci_min))),
    conf_int_max = r3(c(NA, ifelse(nob, NA, ci_max))),
    obs = r3(c(ctl_N, obs)),
    star = c("", unname(star)),
    stringsAsFactors = FALSE
  )
  if (barlabel) plot_data$label <- plot_data$mean

  # ---- yzero ---------------------------------------------------------------
  yzero_ticks <- NULL
  if (yzero) {
    vals <- c(plot_data$mean, plot_data$conf_int_min, plot_data$conf_int_max)
    min_value <- min(vals, na.rm = TRUE)
    max_value <- max(vals, na.rm = TRUE)
    if (max_value * min_value < 0) {
      warning("Option yzero will be ignored as the graph has values both on the ",
              "positive and negative part of the y-axis. This only affects ",
              "formatting of the graph.", call. = FALSE)
    } else {
      negative <- max_value <= 0
      abs_max <- if (!negative) max_value else abs(min_value)
      abs_max <- 10^ceiling(log10(abs_max))
      quarter <- abs_max / 4
      yzero_ticks <- if (!negative) seq(0, abs_max, by = quarter) else
        seq(-abs_max, 0, by = quarter)
    }
  }

  # ---- colors --------------------------------------------------------------
  n_bars <- nrow(plot_data)
  fills <- vapply(seq_len(n_bars), function(g) {
    if (grayscale) iegraph_gray(g, n_bars) else iegraph_color_pick(g, n_bars, barcolors)
  }, character(1))

  res <- list(data = plot_data, estimates = estimates, ctl_mean = ctl_mean,
              ctl_sd = ctl_sd, ctl_N = ctl_N, df = est$df, tstat = tstat,
              confintval = confintval, depvar = est$depvar,
              yzero_ticks = yzero_ticks, file = save)

  draw <- function() {
    iegraph_draw(plot_data, fills = fills, confbars = !noconfbars,
                 barlabel = barlabel, barlabelformat = barlabelformat,
                 label_pos = label_pos, label_cex = label_cex,
                 label_col = label_col, baroptions = baroptions,
                 title = basictitle, ytitle = est$depvar,
                 yzero_ticks = yzero_ticks, ...)
  }
  if (is.null(save)) {
    draw()
  } else {
    iegraph_save(save, draw, width = width, height = height)
  }
  invisible(res)
}

# ---- model extraction --------------------------------------------------------

#' The data an lm() model was fitted on, if it can be found
#' @noRd
iegraph_model_data <- function(model) {
  dcall <- model$call$data
  if (is.null(dcall)) return(NULL)
  env <- environment(stats::formula(model))
  out <- tryCatch(eval(dcall, env), error = function(e) NULL)
  if (is.data.frame(out)) out else NULL
}

#' Outcome, regressors, coefficients, variance and df of an lm() model
#' @noRd
iegraph_model <- function(model, vcov = NULL, df = NULL, cluster = NULL,
                          data = NULL) {
  mf <- stats::model.frame(model)
  y <- as.numeric(stats::model.response(mf))
  X <- stats::model.matrix(model)
  w <- stats::model.weights(mf)
  depvar <- names(mf)[1L]
  # Stata's e(sample) excludes observations with zero weight
  keep <- if (is.null(w)) rep(TRUE, length(y)) else w != 0
  b <- stats::coef(model)
  V <- NULL
  df_r <- model$df.residual

  if (is.character(vcov)) {
    parts <- strsplit(trimws(gsub(",", " ", vcov)), "\\s+")[[1]]
    type <- parts[1]
    if (type %in% c("r", "ro", "rob", "robu", "robus")) type <- "robust"
    if (type %in% c("cl", "clu", "clus", "clust", "cluste")) type <- "cluster"
    if (!type %in% c("robust", "cluster")) {
      stop("`vcov` must be a matrix, \"robust\" or \"cluster\".", call. = FALSE)
    }
    if (!"(Intercept)" %in% colnames(X)) {
      stop("`vcov = \"", type, "\"` requires a model with an intercept.", call. = FALSE)
    }
    cl <- NULL
    if (type == "cluster") {
      cvar <- if (length(parts) > 1L) parts[2] else cluster
      if (is.null(cvar)) {
        stop("`vcov = \"cluster\"` requires a cluster variable in `cluster`.",
             call. = FALSE)
      }
      cl <- iegraph_cluster(cvar, model, mf, data)
    }
    Xn <- X[, colnames(X) != "(Intercept)", drop = FALSE]
    fit <- ie_reg(y[keep], Xn[keep, , drop = FALSE],
                  w = if (is.null(w)) NULL else w[keep],
                  wtype = if (is.null(w)) NULL else "aweight",
                  vce = type, cluster = if (is.null(cl)) NULL else cl[keep])
    names(fit$b)[names(fit$b) == "_cons"] <- "(Intercept)"
    dimnames(fit$V) <- list(names(fit$b), names(fit$b))
    b <- fit$b
    V <- fit$V
    df_r <- fit$df_r
  } else if (is.null(vcov)) {
    V <- stats::vcov(model)
  } else {
    V <- as.matrix(vcov)
    if (is.null(rownames(V)) || is.null(colnames(V))) {
      if (nrow(V) != sum(!is.na(b))) {
        stop("`vcov` must have one row and column per estimated coefficient.",
             call. = FALSE)
      }
      dimnames(V) <- list(names(b)[!is.na(b)], names(b)[!is.na(b)])
    }
  }
  if (!is.null(df)) df_r <- df
  list(y = y[keep], X = X[keep, , drop = FALSE], b = b, V = V, df = df_r,
       depvar = depvar)
}

#' Cluster identifiers aligned with the observations of an lm() model
#' @noRd
iegraph_cluster <- function(cluster, model, mf, data) {
  n <- nrow(mf)
  if (is.character(cluster) && length(cluster) == 1L) {
    if (is.null(data) || !cluster %in% names(data)) {
      stop("The cluster variable '", cluster, "' was not found. Pass the data ",
           "used to fit the model in `data`.", call. = FALSE)
    }
    idx <- match(rownames(mf), rownames(data))
    if (anyNA(idx)) {
      stop("The rows of `data` do not match the observations used in `model`.",
           call. = FALSE)
    }
    return(data[[cluster]][idx])
  }
  if (length(cluster) == n) return(cluster)
  if (!is.null(data) && length(cluster) == nrow(data)) {
    idx <- match(rownames(mf), rownames(data))
    if (!anyNA(idx)) return(cluster[idx])
  }
  stop("`cluster` must be a column name or a vector with one value per ",
       "observation used in `model`.", call. = FALSE)
}

#' Check that the dummies fit the treatment-arm or the diff-in-diff model
#' (Stata: testDums and testDumsDD)
#' @noRd
iegraph_test_dummies <- function(D) {
  for (v in colnames(D)) {
    if (!all(D[, v] %in% c(0, 1))) {
      stop("The variable ", v, " is not a dummy. Treatment variable needs to be ",
           "a dummy (0 or 1) variable.", call. = FALSE)
    }
  }
  overlap <- paste0("There is overlap in the treatment dummies. The dummies must ",
                    "be mutually exclusive meaning that no observation has the ",
                    "value 1 in more than one treatment dummy. The exception is ",
                    "when you use a diff-and-diff, but these dummies are not a ",
                    "valid diff-and-diff. Disable this test with ",
                    "ignoredummytest = TRUE.")
  cnt <- rowSums(D)
  if (sum(cnt == 0) == 0) {
    stop("There are no control observations. One category must be omitted and ",
         "it should be the omitted category in the regression. The omitted ",
         "category will be considered the control group. Disable this test with ",
         "ignoredummytest = TRUE.", call. = FALSE)
  }
  if (sum(cnt == 1) == 0) {
    stop("There are no treatment observations. None of the dummies have ",
         "observations for which the dummy has the value 1. Disable this test ",
         "with ignoredummytest = TRUE.", call. = FALSE)
  }
  if (sum(cnt == 2 | cnt > 3) > 0) stop(overlap, call. = FALSE)
  if (sum(cnt == 3) > 0) {
    if (ncol(D) != 3L) stop(overlap, call. = FALSE)
    # Exactly two of the three dummies (time and treatment, not the
    # interaction) must have observations where only that dummy is one
    only <- vapply(seq_len(3L), function(j) any(D[, j] == 1 & cnt == 1), logical(1))
    if (sum(only) != 2L) stop(overlap, call. = FALSE)
  }
  invisible(TRUE)
}

# ---- options -----------------------------------------------------------------

#' Check a save() path as Stata's iegraph does and add a default extension
#' @noRd
iegraph_check_save <- function(save) {
  fname <- basename(save)
  ext <- tolower(tools::file_ext(fname))
  if (!grepl(".", fname, fixed = TRUE)) {
    return(paste0(save, ".png"))
  }
  if (lengths(regmatches(fname, gregexpr(".", fname, fixed = TRUE))) > 1L) {
    stop("File names cannot have more than one dot. Please only use the dot to ",
         "separate the filename and file format.", call. = FALSE)
  }
  allowed <- c("png", "tiff", "tif", "jpeg", "jpg", "pdf", "svg", "ps", "eps")
  if (!ext %in% allowed) {
    stop("You are not using an allowed file format in save (", save, "). Only ",
         "the following formats are allowed: ", paste(allowed, collapse = " "),
         ".", call. = FALSE)
  }
  save
}

#' Open a graphics device for a file, draw, and close it
#' @noRd
iegraph_save <- function(path, draw, width, height) {
  ext <- tolower(tools::file_ext(path))
  inch_w <- width / 100
  inch_h <- height / 100
  raster <- function(dev, ...) {
    dev(filename = path, width = width, height = height, res = 100, ...)
  }
  switch(ext,
    png = raster(grDevices::png),
    tif = , tiff = raster(grDevices::tiff),
    jpg = , jpeg = raster(grDevices::jpeg, quality = 90),
    pdf = grDevices::pdf(path, width = inch_w, height = inch_h),
    svg = grDevices::svg(path, width = inch_w, height = inch_h),
    ps = grDevices::postscript(path, width = inch_w, height = inch_h,
                               horizontal = FALSE, paper = "special"),
    eps = grDevices::postscript(path, width = inch_w, height = inch_h,
                                horizontal = FALSE, onefile = FALSE,
                                paper = "special")
  )
  dev <- grDevices::dev.cur()
  on.exit(if (dev %in% grDevices::dev.list()) grDevices::dev.off(dev), add = TRUE)
  draw()
  invisible(path)
}

#' Map a Stata clock position to the `pos` argument of text()
#' @noRd
iegraph_clock <- function(x) {
  x <- suppressWarnings(as.integer(x))
  if (length(x) != 1L || is.na(x) || x < 0 || x > 12) {
    warning("Option mlabposition was incorrectly specified. Only clock ",
            "positions 0 to 12 are accepted. Default position used.", call. = FALSE)
    return(3L)
  }
  if (x == 0L) return(NULL)
  if (x %in% c(11L, 12L, 1L)) return(3L)
  if (x %in% 2:4) return(4L)
  if (x %in% 5:7) return(1L)
  2L
}

#' Map a Stata text size to cex
#' @noRd
iegraph_textsize <- function(x) {
  sizes <- c(zero = 0, miniscule = 0.3, quarter_tiny = 0.35, third_tiny = 0.4,
             half_tiny = 0.45, tiny = 0.55, vsmall = 0.65, small = 0.8,
             medsmall = 0.9, medium = 1, medlarge = 1.1, large = 1.25,
             vlarge = 1.5, huge = 2, vhuge = 2.5)
  if (is.numeric(x) && length(x) == 1L && x >= 0) return(x)
  if (is.character(x) && length(x) == 1L && x %in% names(sizes)) return(sizes[[x]])
  warning("Option mlabsize was incorrectly specified. Only Stata text sizes ",
          "(such as small, medium, large) or a number are accepted. Default size ",
          "used.", call. = FALSE)
  1
}

# Stata's named colors (ado/base/style/color-*.style, Stata 19)
iegraph_stata_colors <- c(
  black = "0 0 0", blue = "0 0 255", bluishgray = "217 230 235",
  bluishgray8 = "210 215 228", brown = "156 136 71", chocolate = "128 64 0",
  cranberry = "193 5 52", cyan = "0 255 255", dimgray = "232 232 232",
  dkgreen = "0 96 0", dknavy = "30 45 83", dkorange = "227 126 0",
  ebblue = "0 139 188", ebg = "198 211 223", edkbg = "178 191 203",
  edkblue = "62 100 125", eggshell = "255 251 240", eltblue = "130 192 233",
  eltgreen = "151 182 176", emerald = "45 109 102", emidblue = "123 146 168",
  erose = "191 161 156", forest_green = "85 117 47", gold = "255 210 0",
  gray = "128 128 128", green = "0 128 0", gs0 = "0 0 0", gs1 = "16 16 16",
  gs2 = "32 32 32", gs3 = "48 48 48", gs4 = "64 64 64", gs5 = "80 80 80",
  gs6 = "96 96 96", gs7 = "112 112 112", gs8 = "128 128 128",
  gs9 = "144 144 144", gs10 = "160 160 160", gs11 = "176 176 176",
  gs12 = "192 192 192", gs13 = "208 208 208", gs14 = "224 224 224",
  gs15 = "240 240 240", gs16 = "255 255 255", khaki = "202 194 126",
  lavender = "147 141 210", lime = "0 255 0", ltblue = "173 216 230",
  ltbluishgray = "234 242 243", ltbluishgray8 = "225 230 240",
  ltkhaki = "229 218 165", magenta = "255 0 255", maroon = "144 53 59",
  midblue = "0 128 255", midgreen = "0 176 0", mint = "0 255 128",
  navy = "26 71 111", navy8 = "39 63 111", olive = "92 71 23",
  olive_teal = "192 220 192", orange = "255 127 0", orange_red = "255 69 0",
  pink = "255 0 128", purple = "128 0 128", red = "255 0 0", sand = "217 194 99",
  sandb = "255 228 116", sienna = "160 82 45", stblue = "26 133 255",
  stc1 = "26 133 255", stc2 = "212 17 89", stc3 = "0 191 127",
  stc4 = "255 212 0", stc5 = "79 44 153", stc6 = "255 99 51",
  stc7 = "77 183 255", stc8 = "124 0 21", stc9 = "15 239 175",
  stc10 = "250 163 7", stc11 = "117 139 253", stc12 = "254 217 183",
  stc13 = "8 35 76", stc14 = "248 141 173", stc15 = "15 81 86",
  stgreen = "0 191 127", stone = "215 210 158", stred = "212 17 89",
  styellow = "255 212 0", sunflowerlime = "234 255 170", teal = "110 142 132",
  white = "255 255 255", yellow = "255 255 0"
)

#' Translate a Stata color (name, "R G B", "C M Y K", with optional %opacity
#' or *intensity) or an R color into an R hex color
#' @noRd
iegraph_stata_color <- function(x, option = "color") {
  x <- trimws(as.character(x))
  bad <- function() {
    stop("The color ", x, " used in option ", option, " was incorrectly ",
         "specified. Use a Stata color name, an \"R G B\" string or an R color.",
         call. = FALSE)
  }
  alpha <- 1
  intensity <- 1
  base <- x
  if (grepl("%[0-9.]+$", base)) {
    alpha <- as.numeric(sub("^.*%", "", base)) / 100
    base <- sub("%[0-9.]+$", "", base)
  }
  if (grepl("\\*[0-9.]+$", base)) {
    intensity <- as.numeric(sub("^.*\\*", "", base))
    base <- sub("\\*[0-9.]+$", "", base)
  }
  if (base %in% names(iegraph_stata_colors)) base <- iegraph_stata_colors[[base]]
  nums <- suppressWarnings(as.numeric(strsplit(trimws(base), "\\s+")[[1]]))
  if (length(nums) %in% c(3L, 4L) && !anyNA(nums)) {
    if (length(nums) == 4L) {
      # Stata converts CMYK to RGB as 255 - min(255, C + K) (0-255 scale)
      if (all(nums <= 1)) nums <- nums * 255
      nums <- 255 - pmin(255, nums[1:3] + nums[4])
    }
    rgbv <- pmin(pmax(nums, 0), 255)
  } else {
    rgbv <- tryCatch(as.numeric(grDevices::col2rgb(base)), error = function(e) NULL)
    if (is.null(rgbv)) bad()
  }
  if (intensity != 1) {
    rgbv <- if (intensity < 1) 255 - (255 - rgbv) * intensity else rgbv / intensity
  }
  grDevices::rgb(rgbv[1], rgbv[2], rgbv[3], alpha * 255, maxColorValue = 255)
}

#' Bar color for group g of n (Stata: colorPicker)
#' @noRd
iegraph_color_pick <- function(g, n, colors = NULL) {
  if (is.null(colors) || length(colors) == 0L) {
    colors <- if (n == 2) c("215 25 28", "43 123 182") else
      if (n == 3) c("215 25 28", "255 255 191", "43 123 182") else
        if (n == 4) c("215 25 28", "255 255 191", "171 217 233", "43 123 182") else
          c("215 25 28", "253 174 93", "255 255 191", "171 217 233", "43 123 182")
  } else if (length(colors) == 1L && grepl("\\s", trimws(colors)) &&
             !grepl("^[0-9 ]+$", trimws(colors))) {
    colors <- strsplit(trimws(colors), "\\s+")[[1]]
  }
  k <- g %% length(colors)
  if (k == 0) k <- length(colors)
  iegraph_stata_color(colors[k], "barcolors")
}

#' Bar shade for group g of n (Stata: grayPicker)
#' @noRd
iegraph_gray <- function(g, n) {
  if (g == 1) return(iegraph_stata_color("black"))
  if (g == 2 && n <= 3) return(iegraph_stata_color("gs14"))
  s <- round((g - 1) * (100 / (n - 1)))
  iegraph_stata_color(paste(s, s, s, s))
}

#' Lighten a color to 80% intensity, as the stcolor scheme fills bars
#' @noRd
iegraph_fill <- function(col) {
  v <- grDevices::col2rgb(col, alpha = TRUE)
  rgbv <- 255 - (255 - v[1:3]) * 0.8
  grDevices::rgb(rgbv[1], rgbv[2], rgbv[3], v[4], maxColorValue = 255)
}

# ---- drawing -----------------------------------------------------------------

#' Axis range and ticks in Stata's style
#'
#' Ticks are R's pretty() values. An outer tick beyond the data is kept,
#' and the axis extended to it, only when it lies within 60% of a tick step
#' of the data, which approximates how Stata chooses its default axes.
#' @noRd
iegraph_axis_range <- function(r) {
  if (diff(r) == 0) r <- r + c(-1, 1) * max(1, abs(r[1]) * 0.1)
  t <- pretty(r)
  step <- t[2] - t[1]
  keep <- t >= r[1] - 1e-9 * step & t <= r[2] + 1e-9 * step
  if (t[1] < r[1] && (r[1] - t[1]) / step <= 0.6) keep[1] <- TRUE
  k <- length(t)
  if (t[k] > r[2] && (t[k] - r[2]) / step <= 0.6) keep[k] <- TRUE
  t <- t[keep]
  list(lim = range(r, t), ticks = t)
}

#' Axis labels in Stata's style: no trailing zeros and no leading zero
#' (".5" rather than "0.50")
#' @noRd
iegraph_axis_labels <- function(x) {
  lab <- format(x, trim = TRUE, drop0trailing = TRUE, scientific = FALSE)
  lab <- sub("^0[.]", ".", lab)
  sub("^-0[.]", "-.", lab)
}

#' Draw the iegraph bar graph with base graphics (stcolor-like layout)
#' @noRd
iegraph_draw <- function(pd, fills, confbars, barlabel, barlabelformat, label_pos,
                         label_cex, label_col, baroptions, title, ytitle,
                         yzero_ticks, ...) {
  n <- nrow(pd)
  has_ci <- confbars & !is.na(pd$conf_int_min)
  vals <- c(pd$mean, if (any(has_ci)) c(pd$conf_int_min[has_ci], pd$conf_int_max[has_ci]))
  ya <- iegraph_axis_range(range(vals, na.rm = TRUE))
  ylim <- ya$lim
  if (!is.null(yzero_ticks)) ylim <- range(yzero_ticks)

  # Width of the legend on the right, in lines of text
  leg_lines <- max(nchar(pd$xlabeled)) * 0.5 + 4
  op <- graphics::par(mar = c(3, 4.5, if (nzchar(title)) 3 else 1.5, 1),
                      oma = c(0, 0, 0, leg_lines), bg = "white",
                      mgp = c(3, 0.6, 0))
  on.exit(graphics::par(op), add = TRUE)

  args <- list(x = NA, type = "n", xlim = c(0.5, n + 0.5), ylim = ylim,
               axes = FALSE, xlab = "", ylab = ytitle, main = title,
               font.main = 1, cex.main = 1.3, xaxs = "i", yaxs = "r")
  user <- list(...)
  args[names(user)] <- user
  do.call(graphics::plot, args)
  ylim_used <- graphics::par("usr")[3:4]

  yt <- if (!is.null(yzero_ticks)) yzero_ticks else {
    p <- if (identical(ylim, args$ylim)) ya$ticks else pretty(ylim_used)
    p[p >= ylim_used[1] & p <= ylim_used[2]]
  }
  graphics::abline(h = yt, col = "#E6E6E6", lty = 2, lwd = 0.8)
  graphics::abline(v = seq_len(n), col = "#E6E6E6", lty = 2, lwd = 0.8)

  bar_args <- list(xleft = pd$position - 0.5, ybottom = 0,
                   xright = pd$position + 0.5, ytop = pd$mean,
                   col = vapply(fills, iegraph_fill, character(1)),
                   border = "black")
  if (!is.null(baroptions)) bar_args[names(baroptions)] <- baroptions
  graphics::clip(0.5, n + 0.5, ylim_used[1], ylim_used[2])
  do.call(graphics::rect, bar_args)
  graphics::clip(graphics::par("usr")[1], graphics::par("usr")[2],
                 ylim_used[1], ylim_used[2])

  if (any(has_ci)) {
    graphics::arrows(pd$position[has_ci], pd$conf_int_min[has_ci],
                     pd$position[has_ci], pd$conf_int_max[has_ci],
                     angle = 90, code = 3, length = 0.03, col = "black", lwd = 1)
  }
  if (barlabel) {
    lab <- stata_format(pd$mean, barlabelformat)
    graphics::text(pd$position, pd$mean, lab, pos = label_pos, cex = label_cex,
                   col = label_col, xpd = NA)
  }

  graphics::axis(2, at = yt, labels = iegraph_axis_labels(yt), las = 1,
                 cex.axis = 0.9, lwd = 0, lwd.ticks = 1, tcl = -0.3)
  xlab <- paste0("(N = ", stata_num(pd$obs), ") ", pd$star)
  graphics::axis(1, at = pd$position, labels = trimws(xlab, "right"), tick = FALSE,
                 cex.axis = 0.9, line = -0.4)
  graphics::box(bty = "l")

  usr <- graphics::par("usr")
  graphics::legend(x = graphics::grconvertX(1, "nfc", "user"),
                   y = mean(usr[3:4]), yjust = 0.5, legend = pd$xlabeled,
                   fill = vapply(fills, iegraph_fill, character(1)), border = "black",
                   bty = "n", xpd = NA, cex = 0.95)
  invisible(NULL)
}
