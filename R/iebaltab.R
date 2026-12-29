#' Balance tables with multiple groups or treatment arms
#'
#' `iebaltab()` is the R port of the Stata command `iebaltab`. It tests for
#' differences in the means of a set of balance variables across the groups
#' defined by `groupvar`, using the same regressions, variance estimators
#' and missing-value conventions as the Stata command, and exports the
#' table to CSV, Excel or LaTeX in the same layout.
#'
#' @section Estimation:
#' For each balance variable and group, the descriptive statistics come from
#' `reg balancevar if groupvar == code [weights], vce()`: the mean is the
#' constant, the variance is `rss / df_r`, and the standard deviation is the
#' standard error of the mean times `sqrt(N)`. For each test pair the
#' statistics come from regressing the balance variable on a dummy that is 1
#' for the first group and 0 for the second, plus `covariates` and
#' `fixedeffect` indicators. The F-test across balance variables (`ftest`)
#' regresses the pair dummy on all balance variables and tests them jointly;
#' the F-test across groups (`feqtest`) regresses each balance variable on
#' group indicators and tests them jointly. Robust errors use the HC1
#' correction and clustered errors use Stata's `(N-1)/(N-k) * G/(G-1)`
#' correction with `G - 1` degrees of freedom, exactly as Stata's `regress`.
#'
#' @section Missing value codes:
#' Statistics that cannot be computed are `NA` in `rmat`/`fmat`, and the
#' matching cell of `rmat_codes`/`fmat_codes` holds the Stata extended
#' missing code that explains why: `.b` bootstrap (no variance), `.c` no
#' clusters, `.f` F-test not requested, `.m` section skipped with
#' `stats = "pair(none)"`, `.n` R-squared undefined, `.o` a balance variable
#' was omitted from the F-test, `.t` no total column, `.v` R-squared of one.
#'
#' @param data A data frame.
#' @param balancevars Character vector of continuous or binary balance
#'   variables.
#' @param groupvar Name of the variable defining the groups. Numeric
#'   variables must hold integers; character and factor variables are
#'   converted to integer codes as Stata's `encode` does.
#' @param control Group code tested against all other groups. By default all
#'   groups are tested against each other.
#' @param order Group codes in the order the columns should appear.
#' @param total Add a column with descriptive statistics for the full sample.
#' @param onerow Report the number of observations (and clusters) in one row
#'   at the bottom of the table.
#' @param vce Variance estimator: `NULL` (OLS), `"robust"`, `"cluster"` (with
#'   `cluster`), `"cluster varname"` as in Stata, or `"bootstrap"`.
#' @param cluster Name of the cluster variable when `vce = "cluster"`.
#' @param fixedeffect Name of a single fixed-effect variable.
#' @param covariates Character vector of covariates. Factor or character
#'   covariates enter as indicator sets, like Stata's `i.var`.
#' @param ftest Add a row with the F-test across all balance variables for
#'   each test pair.
#' @param feqtest Add a column with the F-test across all groups for each
#'   balance variable.
#' @param weights Name of a weight variable, or a numeric vector.
#' @param weight_type One of `"aweight"`, `"fweight"`, `"pweight"` or
#'   `"iweight"` (Stata abbreviations are accepted).
#' @param stats Statistics to display, either as a Stata string such as
#'   `"desc(sd) pair(p) f(p) feq(p)"` or as a list such as
#'   `list(desc = "sd", pair = "p")`. Allowed values: `desc` = `se`, `var`,
#'   `sd`; `pair` = `diff`, `beta`, `t`, `p`, `nrmd`, `nrmb`, `se`, `sd`,
#'   `none`; `f` and `feq` = `f`, `p`.
#' @param starlevels Three significance levels in descending order.
#' @param nostars Do not add significance stars.
#' @param format Stata display format for non-integer values, such as
#'   `"%9.3f"` (default) or `"%12.2fc"`.
#' @param groupcodes Use group codes instead of value labels as column titles.
#' @param grouplabels Column titles, as a named vector (`c("0" = "Control")`)
#'   or a Stata string (`"0 Control @ 1 Treatment"`).
#' @param totallabel Title of the total column. Default `"Total"`.
#' @param rowvarlabels Use variable labels (the `label` attribute) as row
#'   titles.
#' @param rowlabels Row titles, as a named vector or a Stata string
#'   (`"age Age in years @ income Income"`).
#' @param nonote Suppress the default technical note.
#' @param addnote Text added to the note.
#' @param savexlsx,savecsv,savetex Paths to export the table to.
#' @param texnotefile Path to save the note as a separate LaTeX file.
#' @param replace Overwrite existing files.
#' @param texnotewidth Width of the LaTeX note as a multiple of `\textwidth`.
#' @param texcaption,texlabel LaTeX caption and label (require
#'   `texdocument = TRUE`).
#' @param texdocument Write a stand-alone LaTeX document.
#' @param texcolwidth Width of the first LaTeX column, such as `"5cm"`.
#' @param browse Return the table as a data frame instead of an `iebaltab`
#'   object, the counterpart of Stata's `browse` option, which replaces the
#'   data in memory with the table. The data frame has one character
#'   column per table column, named `v1`, `v2`, ... as in Stata, and the
#'   full `iebaltab` object is kept in its `"iebaltab"` attribute. Files
#'   requested with `savecsv` and the other export arguments are still
#'   written.
#' @param subset Optional logical expression evaluated in `data`, the
#'   equivalent of Stata's `if`.
#' @param reps,seed Replications and seed for `vce = "bootstrap"`.
#'
#' @return An object of class `iebaltab`: a list with the result matrices
#'   `rmat` and `fmat` (named exactly as Stata's `r(iebtab_rmat)` and
#'   `r(iebtab_fmat)`), the missing-value codes `rmat_codes` and
#'   `fmat_codes`, the exported `table` as a character matrix, and the
#'   `note`. The object prints as a formatted table, and
#'   [as.data.frame()][as.data.frame.iebaltab] converts the statistics to a
#'   data frame. With `browse = TRUE`, the formatted table as a data frame.
#' @seealso [as.data.frame.iebaltab()] for the statistics as a data frame.
#' @export
#' @examples
#' bt <- iebaltab(ie_sample, c("age", "female", "educ_years", "income"),
#'                groupvar = "treatment", control = 0, total = TRUE,
#'                vce = "cluster", cluster = "village", feqtest = TRUE)
#' bt
#' bt$rmat["income", "p_1_0"]
#'
#' # The statistics as a data frame, one row per balance variable ...
#' head(as.data.frame(bt)[, c("variable", "mean_0", "mean_1", "diff_1_0", "p_1_0")])
#' # ... or one row per statistic
#' head(as.data.frame(bt, shape = "long"))
#'
#' # The formatted table as a data frame, as Stata's browse option shows it
#' tab <- iebaltab(ie_sample, c("age", "female"), groupvar = "treatment",
#'                 control = 0, browse = TRUE)
#' tab
iebaltab <- function(data, balancevars, groupvar, control = NULL, order = NULL,
                     total = FALSE, onerow = FALSE, vce = NULL, cluster = NULL,
                     fixedeffect = NULL, covariates = NULL, ftest = FALSE,
                     feqtest = FALSE, weights = NULL, weight_type = "aweight",
                     stats = NULL, starlevels = c(0.1, 0.05, 0.01),
                     nostars = FALSE, format = "%9.3f", groupcodes = FALSE,
                     grouplabels = NULL, totallabel = NULL,
                     rowvarlabels = FALSE, rowlabels = NULL, nonote = FALSE,
                     addnote = NULL, savexlsx = NULL, savecsv = NULL,
                     savetex = NULL, texnotefile = NULL, replace = FALSE,
                     texnotewidth = NULL, texcaption = NULL, texlabel = NULL,
                     texdocument = FALSE, texcolwidth = NULL, browse = FALSE,
                     subset = NULL, reps = 50L, seed = NULL) {

  call <- match.call()
  stopifnot(is.data.frame(data))
  data <- as.data.frame(data)

  # ---- sample (Stata: marksample touse, novarlist) --------------------------
  sub <- eval(substitute(subset), data, parent.frame())
  if (!is.null(sub)) {
    if (!is.logical(sub) || length(sub) != nrow(data)) {
      stop("`subset` must evaluate to a logical vector with one value per row.",
           call. = FALSE)
    }
    data <- subset_rows(data, !is.na(sub) & sub)
  }

  # ---- input checks ---------------------------------------------------------
  if (missing(groupvar) || is.null(groupvar)) {
    stop("The argument `groupvar` is required.", call. = FALSE)
  }
  check_vars(data, balancevars, "balancevars")
  check_vars(data, groupvar, "groupvar")
  if (groupvar %in% balancevars) {
    stop("The variable [", groupvar, "] may not be in both `groupvar` and ",
         "`balancevars`.", call. = FALSE)
  }
  nonnum <- balancevars[!vapply(data[balancevars], is.numeric, logical(1))]
  if (length(nonnum)) {
    stop("Balance variables must be numeric: ", paste(nonnum, collapse = ", "),
         ".", call. = FALSE)
  }

  # vce parsing: allow Stata style "cluster village"
  vce_type <- "ols"
  cluster_var <- NULL
  if (!is.null(vce)) {
    parts <- strsplit(trimws(gsub(",", " ", vce)), "\\s+")[[1]]
    vce_type <- parts[1]
    if (vce_type %in% c("cl", "clu", "clus", "clust", "cluste")) vce_type <- "cluster"
    if (vce_type %in% c("r", "ro", "rob", "robu", "robus")) vce_type <- "robust"
    if (vce_type %in% c("boot", "bootstrap")) vce_type <- "bootstrap"
    if (vce_type == "cluster") {
      cluster_var <- if (length(parts) > 1L) parts[2] else cluster
      if (is.null(cluster_var)) {
        stop("`vce = \"cluster\"` requires a cluster variable in `cluster`.",
             call. = FALSE)
      }
      check_vars(data, cluster_var, "cluster")
    } else if (!vce_type %in% c("robust", "bootstrap")) {
      stop("The vce type ", vce_type, " is not allowed. Only robust, cluster ",
           "and bootstrap are allowed.", call. = FALSE)
    }
  }
  if (!is.null(fixedeffect)) {
    check_vars(data, fixedeffect, "fixedeffect")
    if (length(fixedeffect) != 1L) stop("`fixedeffect` takes a single variable.", call. = FALSE)
    if (anyNA(data[[fixedeffect]])) {
      warning("At least one observation in the sample has a missing value in ",
              "`fixedeffect` (", fixedeffect, "). Make sure that the number of ",
              "observations in the table is as expected.", call. = FALSE)
    }
  }
  if (!is.null(covariates)) {
    check_vars(data, covariates, "covariates")
    both <- intersect(covariates, balancevars)
    if (length(both)) {
      stop("The covariate variable(s) [", paste(both, collapse = " "),
           "] is/are also among the balance variable(s), which is not allowed.",
           call. = FALSE)
    }
    for (cv in covariates) {
      if (anyNA(data[[cv]])) {
        warning("At least one observation in the sample has a missing value in ",
                "the covariate [", cv, "]. Make sure that the number of ",
                "observations in the table is as expected.", call. = FALSE)
      }
    }
  }
  w <- resolve_weights(data, weights)
  wtype <- if (is.null(w)) NULL else ie_weight_type(weight_type)
  weight_var <- if (is.character(weights) && length(weights) == 1L) weights else "weights"

  stats_list <- parse_baltab_stats(stats)
  if (!ftest && !is.null(stats_list$user$f)) {
    warning("A stats preference was specified for the F-test across all ",
            "variables, but `ftest` is FALSE, so no such test is done.", call. = FALSE)
  }
  if (!feqtest && !is.null(stats_list$user$feq)) {
    warning("A stats preference was specified for the F-test across all ",
            "groups, but `feqtest` is FALSE, so no such test is done.", call. = FALSE)
  }
  if (stats_list$pair == "none" && ftest) {
    warning("`ftest` cannot be combined with pair(none) as there would be ",
            "nowhere to display the F-test results. `ftest` is ignored.", call. = FALSE)
    ftest <- FALSE
  }
  if (vce_type == "bootstrap" &&
      (stats_list$desc == "var" || stats_list$pair %in% c("nrmb", "nrmd"))) {
    stop("The vce type bootstrap may not be combined with desc(var), ",
         "pair(nrmb) or pair(nrmd).", call. = FALSE)
  }
  if (nostars) starlevels <- NULL
  if (!is.null(starlevels)) {
    if (length(starlevels) != 3L || any(diff(starlevels) >= 0) ||
        any(starlevels <= 0 | starlevels >= 1)) {
      stop("`starlevels` must be three values between 0 and 1 in descending order.",
           call. = FALSE)
    }
  }
  parse_stata_format(format)

  if (!is.null(savecsv)) savecsv <- check_extension(savecsv, ".csv", ".csv", "savecsv")
  if (!is.null(savexlsx)) savexlsx <- check_extension(savexlsx, c(".xlsx", ".xls"), ".xlsx", "savexlsx")
  if (!is.null(savetex)) savetex <- check_extension(savetex, ".tex", ".tex", "savetex")
  if (!is.null(texnotefile)) {
    if (nonote && is.null(addnote)) {
      stop("`texnotefile` cannot be used if `nonote` is used without `addnote`.",
           call. = FALSE)
    }
    texnotefile <- check_extension(texnotefile, ".tex", ".tex", "texnotefile")
  }
  if (!is.null(savetex)) {
    if (!is.null(texnotewidth) && texnotewidth <= 0) {
      stop("`texnotewidth` must be positive.", call. = FALSE)
    }
    if (!is.null(texlabel) && length(strsplit(trimws(texlabel), "\\s+")[[1]]) != 1L) {
      stop("`texlabel` must be a single word.", call. = FALSE)
    }
    if ((!is.null(texcaption) || !is.null(texlabel)) && !texdocument) {
      stop("`texlabel` and `texcaption` may only be used with `texdocument = TRUE`.",
           call. = FALSE)
    }
    if (!is.null(texcolwidth)) {
      unit <- substr(texcolwidth, nchar(texcolwidth) - 1L, nchar(texcolwidth))
      if (!unit %in% c("cm", "mm", "pt", "in", "ex", "em") ||
          is.na(suppressWarnings(as.numeric(substr(texcolwidth, 1L, nchar(texcolwidth) - 2L))))) {
        stop("`texcolwidth` must be a number followed by one of cm, mm, pt, ",
             "in, ex or em, such as \"5cm\".", call. = FALSE)
      }
    }
  } else if (!is.null(texnotewidth) || !is.null(texlabel) || !is.null(texcaption) ||
             texdocument || !is.null(texcolwidth)) {
    stop("`texnotewidth`, `texdocument`, `texlabel`, `texcaption` and ",
         "`texcolwidth` may only be used together with `savetex`.", call. = FALSE)
  }

  # ---- group variable -------------------------------------------------------
  gx <- data[[groupvar]]
  if (is.character(gx) || is.factor(gx)) {
    if (is.character(gx) && (!is.null(control) || !is.null(order) || groupcodes ||
                             !is.null(grouplabels))) {
      stop("`control`, `order`, `grouplabels` and `groupcodes` can only be used ",
           "when `groupvar` is numeric or a factor.", call. = FALSE)
    }
  } else if (is.numeric(gx) && any(gx[!is.na(gx)] != round(gx[!is.na(gx)]))) {
    stop("The variable in groupvar (", groupvar, ") may only include integers.",
         call. = FALSE)
  }
  gc <- group_codes(gx)
  keep <- !is.na(gc$codes)
  data <- subset_rows(data, keep)
  if (!is.null(w)) w <- w[keep]
  g <- gc$codes[keep]
  grp_codes <- sort(unique(g))
  grp_lab <- gc$labels

  if (!is.null(control) && !control %in% grp_codes) {
    stop("The code listed in `control` (", control, ") is not used in groupvar (",
         groupvar, ").", call. = FALSE)
  }
  if (!is.null(order) && !all(order %in% grp_codes)) {
    stop("One or more codes listed in `order` are not used in groupvar (",
         groupvar, ").", call. = FALSE)
  }

  order_codes <- numeric(0)
  if (!is.null(order)) order_codes <- order
  if (!is.null(control) && !control %in% order_codes) order_codes <- c(order_codes, control)
  order_codes <- c(order_codes, setdiff(grp_codes, order_codes))
  cs <- function(x) stata_num(x)

  # test pairs
  if (!is.null(control)) {
    pairs <- lapply(setdiff(order_codes, control), function(c1) c(c1, control))
  } else {
    pairs <- list()
    for (i in seq_along(order_codes)) for (j in seq_along(order_codes)) {
      if (j > i) pairs[[length(pairs) + 1L]] <- c(order_codes[i], order_codes[j])
    }
  }
  pair_names <- vapply(pairs, function(p) paste0(cs(p[1]), "_", cs(p[2])), character(1))

  # ---- labels ---------------------------------------------------------------
  glab_manual <- parse_label_spec(grouplabels)
  if (!is.null(glab_manual)) {
    bad <- setdiff(names(glab_manual), cs(grp_codes))
    if (length(bad)) stop("Item(s) [", paste(bad, collapse = " "), "] in `grouplabels` ",
                          "are not values used in groupvar (", groupvar, ").", call. = FALSE)
    if (any(!nzchar(glab_manual))) stop("Every group listed in `grouplabels` needs a label.",
                                        call. = FALSE)
  }
  col_labels <- vapply(order_codes, function(cd) {
    key <- cs(cd)
    if (!is.null(glab_manual) && key %in% names(glab_manual)) return(glab_manual[[key]])
    if (groupcodes || is.null(grp_lab)) return(key)
    if (key %in% names(grp_lab)) return(grp_lab[[key]])
    key
  }, character(1))

  rlab_manual <- parse_label_spec(rowlabels)
  if (!is.null(rlab_manual)) {
    bad <- setdiff(names(rlab_manual), balancevars)
    if (length(bad)) stop("Item(s) [", paste(bad, collapse = " "), "] in `rowlabels` ",
                          "are not balance variables.", call. = FALSE)
    if (any(!nzchar(rlab_manual))) stop("Every variable listed in `rowlabels` needs a label.",
                                        call. = FALSE)
  }
  row_labels <- vapply(balancevars, function(v) {
    if (!is.null(rlab_manual) && v %in% names(rlab_manual)) return(rlab_manual[[v]])
    if (rowvarlabels) {
      l <- var_label(data[[v]])
      if (nzchar(l)) return(l)
    }
    v
  }, character(1))
  if (!is.null(totallabel) && !total) {
    warning("`totallabel` is ignored as `total` is FALSE.", call. = FALSE)
  }
  tot_lbl <- totallabel %||% "Total"

  # ---- estimation -----------------------------------------------------------
  desc_stats <- c("n", "cl", "mean", "var", "se", "sd")
  pair_stats <- c("diff", "n", "cl", "beta", "t", "p", "se", "sd", "nrmd", "nrmb")
  feq_stats <- c("feqn", "feqcl", "feqf", "feqp")
  ftest_stats <- c("fn", "fcl", "ff", "fp")
  colnames_r <- c(
    as.vector(outer(desc_stats, cs(order_codes), paste, sep = "_")),
    paste0(desc_stats, "_t"),
    if (length(pairs)) as.vector(outer(pair_stats, pair_names, paste, sep = "_")),
    feq_stats
  )
  colnames_f <- if (length(pairs)) as.vector(outer(ftest_stats, pair_names, paste, sep = "_")) else character(0)

  rmat <- matrix(NA_real_, nrow = length(balancevars), ncol = length(colnames_r),
                 dimnames = list(balancevars, colnames_r))
  rcodes <- matrix("", nrow = nrow(rmat), ncol = ncol(rmat), dimnames = dimnames(rmat))
  fmat <- matrix(NA_real_, nrow = 1L, ncol = length(colnames_f),
                 dimnames = list("fstats", colnames_f))
  fcodes <- matrix("", nrow = 1L, ncol = length(colnames_f), dimnames = dimnames(fmat))

  setr <- function(row, col, val, code = "") {
    rmat[row, col] <<- if (nzchar(code)) NA_real_ else val
    rcodes[row, col] <<- if (nzchar(code)) code else if (is.na(val)) "." else ""
  }
  setf <- function(col, val, code = "") {
    fmat[1L, col] <<- if (nzchar(code)) NA_real_ else val
    fcodes[1L, col] <<- if (nzchar(code)) code else if (is.na(val)) "." else ""
  }

  is_cl <- vce_type == "cluster"
  clv <- if (is_cl) data[[cluster_var]] else NULL
  fe_X <- if (!is.null(fixedeffect)) ie_design(data, fixedeffect, factors = fixedeffect) else NULL
  cov_X <- if (!is.null(covariates)) ie_design(data, covariates) else NULL
  reg <- function(y, X = NULL, rows = rep(TRUE, length(y))) {
    ie_reg(y[rows], if (is.null(X)) NULL else X[rows, , drop = FALSE],
           w = if (is.null(w)) NULL else w[rows], wtype = wtype, vce = vce_type,
           cluster = if (is_cl) clv[rows] else NULL, reps = reps, seed = seed)
  }
  ctrl_X <- cbind(cov_X, fe_X)
  pair_dummy <- lapply(pairs, function(p) ifelse(g == p[1], 1, ifelse(g == p[2], 0, NA)))

  for (v in balancevars) {
    y <- as.numeric(data[[v]])
    desc_keys <- c(cs(order_codes), if (total) "t")
    for (j in seq_along(desc_keys)) {
      key <- desc_keys[j]
      rows <- if (key == "t") rep(TRUE, length(y)) else g == order_codes[j]
      fit <- reg(y, NULL, rows)
      se <- ie_se(fit, "_cons")
      setr(v, paste0("n_", key), fit$N)
      if (is_cl) setr(v, paste0("cl_", key), fit$N_clust) else setr(v, paste0("cl_", key), NA, ".c")
      setr(v, paste0("mean_", key), unname(fit$b["_cons"]))
      if (vce_type == "bootstrap" && key != "t") {
        setr(v, paste0("var_", key), NA, ".b")
      } else {
        setr(v, paste0("var_", key), fit$rss / fit$df_r)
      }
      setr(v, paste0("se_", key), se)
      setr(v, paste0("sd_", key), se * sqrt(fit$N))
    }
    if (!total) for (s in desc_stats) setr(v, paste0(s, "_t"), NA, ".t")

    for (i in seq_along(pairs)) {
      pn <- pair_names[i]
      p <- pairs[[i]]
      if (stats_list$pair == "none") {
        for (s in pair_stats) setr(v, paste0(s, "_", pn), NA, ".m")
        next
      }
      X <- cbind(tp_dummy = pair_dummy[[i]], ctrl_X)
      fit <- reg(y, X)
      if (is.na(fit$r2)) {
        for (s in pair_stats) setr(v, paste0(s, "_", pn), NA, ".n")
        next
      }
      if (fit$r2 == 1) {
        for (s in pair_stats) setr(v, paste0(s, "_", pn), NA, ".v")
        next
      }
      m1 <- rmat[v, paste0("mean_", cs(p[1]))]
      m2 <- rmat[v, paste0("mean_", cs(p[2]))]
      setr(v, paste0("diff_", pn), m1 - m2)
      setr(v, paste0("n_", pn), fit$N)
      if (is_cl) setr(v, paste0("cl_", pn), fit$N_clust) else setr(v, paste0("cl_", pn), NA, ".c")
      b <- unname(fit$b["tp_dummy"])
      se <- ie_se(fit, "tp_dummy")
      setr(v, paste0("beta_", pn), b)
      setr(v, paste0("t_", pn), b / se)
      setr(v, paste0("p_", pn), ie_wald(fit, "tp_dummy")$p)
      setr(v, paste0("se_", pn), se)
      setr(v, paste0("sd_", pn), se * sqrt(fit$N))
      if (vce_type == "bootstrap") {
        setr(v, paste0("nrmd_", pn), NA, ".b")
        setr(v, paste0("nrmb_", pn), NA, ".b")
      } else {
        den <- sqrt(0.5 * (rmat[v, paste0("var_", cs(p[1]))] + rmat[v, paste0("var_", cs(p[2]))]))
        setr(v, paste0("nrmd_", pn), (m1 - m2) / den)
        setr(v, paste0("nrmb_", pn), b / den)
      }
    }

    if (feqtest) {
      G <- ie_dummies(g, "grp")
      fit <- reg(y, cbind(G, ctrl_X))
      if (is.na(fit$r2)) {
        for (s in feq_stats) setr(v, s, NA, ".n")
      } else if (fit$r2 == 1) {
        for (s in feq_stats) setr(v, s, NA, ".v")
      } else {
        setr(v, "feqn", fit$N)
        if (is_cl) setr(v, "feqcl", fit$N_clust) else setr(v, "feqcl", NA, ".c")
        tst <- ie_wald(fit, colnames(G))
        setr(v, "feqf", tst$F)
        setr(v, "feqp", tst$p)
      }
    } else {
      for (s in feq_stats) setr(v, s, NA, ".f")
    }
  }

  if (ftest) {
    BX <- as.matrix(data[balancevars])
    storage.mode(BX) <- "double"
    for (i in seq_along(pairs)) {
      pn <- pair_names[i]
      fit <- reg(pair_dummy[[i]], cbind(BX, ctrl_X))
      if (any(balancevars %in% fit$omitted)) {
        for (s in ftest_stats) setf(paste0(s, "_", pn), NA, ".o")
      } else if (!is.na(fit$r2) && fit$r2 == 1) {
        for (s in ftest_stats) setf(paste0(s, "_", pn), NA, ".v")
      } else {
        setf(paste0("fn_", pn), fit$N)
        if (is_cl) setf(paste0("fcl_", pn), fit$N_clust) else setf(paste0("fcl_", pn), NA, ".c")
        tst <- ie_wald(fit, balancevars)
        setf(paste0("ff_", pn), tst$F)
        setf(paste0("fp_", pn), tst$p)
      }
    }
  } else {
    for (cn in colnames_f) setf(cn, NA, ".f")
  }

  # ---- note -----------------------------------------------------------------
  full_input <- paste(trimws(deparse(call, width.cutoff = 500L)), collapse = " ")
  note <- ""
  if (!nonote) {
    note <- baltab_note(full_input, stats_list, fixedeffect, covariates, ftest,
                        feqtest, starlevels, vce_type, cluster_var, wtype,
                        weight_var)
  }
  # Stata appends a space to the default note and then the user's note
  if (nzchar(note)) note <- paste0(note, " ")
  if (!is.null(addnote)) note <- paste0(note, addnote)

  # ---- onerow check ---------------------------------------------------------
  if (onerow) {
    baltab_check_onerow(rmat, fmat, "n", ftest, feqtest)
    if (is_cl) baltab_check_onerow(rmat, fmat, "cl", ftest, feqtest)
  }

  disp_pairs <- if (stats_list$pair == "none") character(0) else pair_names
  spec <- list(
    rmat = rmat, rcodes = rcodes, fmat = fmat, fcodes = fcodes,
    order_codes = cs(order_codes), pairs = disp_pairs, col_labels = col_labels,
    row_labels = row_labels, tot_lbl = tot_lbl, total = total, onerow = onerow,
    feqtest = feqtest, ftest = ftest, stats = stats_list,
    ntitle = if (is_cl) "N/Clusters" else "N", cl_used = is_cl,
    format = format, starlevels = starlevels, note = note
  )
  tab <- baltab_tab(spec)

  if (!is.null(savecsv)) {
    check_replace(savecsv, replace)
    write_quoted_csv(tab, savecsv)
    message("Balance table saved in csv format to: ", savecsv)
  }
  if (!is.null(savexlsx)) {
    if (!requireNamespace("openxlsx", quietly = TRUE)) {
      stop("Saving to Excel requires the 'openxlsx' package.", call. = FALSE)
    }
    check_replace(savexlsx, replace)
    wb <- openxlsx::createWorkbook()
    openxlsx::addWorksheet(wb, "Sheet1")
    openxlsx::writeData(wb, "Sheet1", as.data.frame(tab, stringsAsFactors = FALSE),
                        colNames = FALSE)
    openxlsx::saveWorkbook(wb, savexlsx, overwrite = TRUE)
    message("Balance table saved in Excel format to: ", savexlsx)
  }
  tex <- NULL
  if (!is.null(savetex)) {
    tex <- baltab_tex(spec, full_input, texdocument, texcaption, texlabel,
                      texcolwidth, texnotewidth, texnotefile)
    check_replace(savetex, replace)
    if (!is.null(texnotefile) && nzchar(note)) {
      check_replace(texnotefile, replace)
      writeLines(tex$note, texnotefile, useBytes = TRUE)
    }
    writeLines(tex$table, savetex, useBytes = TRUE)
    message("Balance table saved in LaTeX format to: ", savetex)
  }

  res <- structure(list(rmat = rmat, fmat = fmat, rmat_codes = rcodes,
                        fmat_codes = fcodes, table = tab, note = note,
                        tex = tex$table, row_labels = row_labels,
                        groups = stats::setNames(col_labels, cs(order_codes)),
                        total_label = tot_lbl,
                        call = call),
                   class = "iebaltab")
  if (browse) return(baltab_browse(res))
  res
}

#' The exported table as a data frame of strings, as Stata's browse shows it
#' @noRd
baltab_browse <- function(x) {
  tab <- x$table
  out <- as.data.frame(tab, stringsAsFactors = FALSE)
  names(out) <- paste0("v", seq_len(ncol(tab)))
  rownames(out) <- NULL
  attr(out, "iebaltab") <- x
  out
}

#' Convert iebaltab results to a data frame
#'
#' Returns the statistics that [iebaltab()] estimated, unrounded, as a data
#' frame. For the formatted table as it is exported, use
#' `iebaltab(..., browse = TRUE)` instead.
#'
#' @param x An object returned by [iebaltab()].
#' @param row.names,optional Not used; part of the generic.
#' @param shape `"wide"` (default) returns one row per balance variable with
#'   one numeric column per statistic, named as the columns of Stata's
#'   `r(iebtab_rmat)` (for example `mean_0`, `se_0`, `diff_1_0`, `p_1_0`,
#'   `feqf`). `"long"` returns one row per statistic, which is convenient
#'   for filtering and plotting, and also includes the F-tests across all
#'   balance variables (Stata's `r(iebtab_fmat)`).
#' @param ... Not used.
#'
#' @return A data frame.
#'
#'   In the wide shape, the columns `variable` and `label` (the row title
#'   used in the table) are followed by every statistic. Statistics that
#'   were not computed are `NA`; the reason is in `x$rmat_codes`.
#'
#'   In the long shape, the columns are `variable`, `label`, `section`
#'   (`"desc"` for group descriptive statistics, `"pair"` for pairwise
#'   tests, `"feq"` for the F-test across groups and `"ftest"` for the F-test
#'   across balance variables), `group` (the group code, `"t"` for the total
#'   column, or the test pair such as `"1_0"`), `group_label` (the column
#'   title, or `"(1)-(2)"`-style pair titles for pairs), `stat` (for example
#'   `"mean"`, `"se"`, `"diff"`, `"p"`, `"f"`), `value`, and `missing`, the
#'   Stata extended missing code explaining an `NA` value (`".c"`, `".n"`,
#'   ... ; empty when the value is present). Rows for the F-test across
#'   balance variables have `variable` and `label` set to `NA`.
#' @export
#' @examples
#' bt <- iebaltab(ie_sample, c("age", "female", "income"),
#'                groupvar = "treatment", control = 0, ftest = TRUE)
#' as.data.frame(bt)
#' long <- as.data.frame(bt, shape = "long")
#' long[long$stat == "p", ]
as.data.frame.iebaltab <- function(x, row.names = NULL, optional = FALSE, ...,
                                   shape = c("wide", "long")) {
  shape <- match.arg(shape)
  vars <- rownames(x$rmat)
  labels <- x$row_labels %||% stats::setNames(vars, vars)
  if (shape == "wide") {
    out <- data.frame(variable = vars, label = unname(labels[vars]),
                      stringsAsFactors = FALSE)
    out <- cbind(out, as.data.frame(x$rmat, stringsAsFactors = FALSE))
    rownames(out) <- NULL
    return(out)
  }

  groups <- x$groups %||% character(0)
  pair_title <- function(pr) {
    cds <- strsplit(pr, "_", fixed = TRUE)[[1]]
    paste0(groups[cds[1]], " - ", groups[cds[2]])
  }
  parse_col <- function(cn) {
    if (startsWith(cn, "feq")) {
      return(c(section = "feq", group = NA_character_, stat = sub("^feq", "", cn)))
    }
    stat <- sub("_.*$", "", cn)
    grp <- sub("^[^_]+_", "", cn)
    section <- if (grepl("_", grp, fixed = TRUE)) "pair" else "desc"
    c(section = section, group = grp, stat = stat)
  }
  parts <- t(vapply(colnames(x$rmat), parse_col, character(3)))
  nv <- length(vars)
  nc <- ncol(x$rmat)
  long <- data.frame(
    variable = rep(vars, times = nc),
    label = rep(unname(labels[vars]), times = nc),
    section = rep(parts[, "section"], each = nv),
    group = rep(parts[, "group"], each = nv),
    stat = rep(parts[, "stat"], each = nv),
    value = as.vector(x$rmat),
    missing = as.vector(x$rmat_codes),
    stringsAsFactors = FALSE
  )
  if (ncol(x$fmat)) {
    fc <- colnames(x$fmat)
    fstat <- sub("^f", "", sub("_.*$", "", fc))
    long <- rbind(long, data.frame(
      variable = NA_character_, label = NA_character_, section = "ftest",
      group = sub("^[^_]+_", "", fc), stat = fstat,
      value = as.vector(x$fmat), missing = as.vector(x$fmat_codes),
      stringsAsFactors = FALSE))
  }
  long$group_label <- NA_character_
  is_desc <- long$section == "desc"
  long$group_label[is_desc] <- ifelse(long$group[is_desc] == "t", x$total_label %||% "Total",
                                      unname(groups[long$group[is_desc]]))
  is_pair <- long$section %in% c("pair", "ftest")
  long$group_label[is_pair] <- vapply(long$group[is_pair], pair_title, character(1))
  long <- long[, c("variable", "label", "section", "group", "group_label",
                   "stat", "value", "missing")]
  # One block per balance variable in table order, then the F-tests
  long <- long[order(match(long$variable, vars, nomatch = nv + 1L),
                     seq_len(nrow(long))), ]
  rownames(long) <- NULL
  long
}

#' @export
print.iebaltab <- function(x, ...) {
  tab <- x$table
  note_row <- nrow(tab)
  has_note <- nzchar(x$note) && all(tab[note_row, -1L] == "")
  body <- if (has_note) tab[-note_row, , drop = FALSE] else tab
  w <- apply(body, 2L, function(col) max(nchar(col, type = "width"), 1L))
  for (i in seq_len(nrow(body))) {
    cells <- vapply(seq_along(w), function(j) {
      if (j == 1L) formatC(body[i, j], width = -w[j]) else formatC(body[i, j], width = w[j])
    }, character(1))
    cat(paste(cells, collapse = "  "), "\n", sep = "")
    if (i == 3L) cat(strrep("-", sum(w) + 2L * (length(w) - 1L)), "\n", sep = "")
  }
  if (has_note) cat("\n", strwrap(x$note, width = getOption("width", 80L)), sep = "\n")
  invisible(x)
}

# ---- stats() parsing -------------------------------------------------------

baltab_stat_labels <- list(
  desc = c(se = "SE", var = "Var", sd = "SD"),
  pair = c(diff = "Mean difference", beta = "Beta coefficient",
           nrmd = "Normalized difference", nrmb = "Normalized beta coefficient",
           t = "t-statistics", p = "P-value", se = "Standard error",
           sd = "Standard deviation", none = "none"),
  f = c(f = "F-stat", p = "P-value"),
  feq = c(f = "F-stat", p = "P-value")
)

#' @noRd
parse_baltab_stats <- function(stats) {
  defaults <- list(desc = "se", pair = "diff", f = "f", feq = "f")
  user <- list()
  if (is.character(stats) && length(stats) == 1L && is.null(names(stats))) {
    s <- gsub("\\s+", "", stats)
    m <- gregexpr("([a-z]+)\\(([a-z]+)\\)", s)
    items <- regmatches(s, m)[[1]]
    if (gsub("([a-z]+)\\(([a-z]+)\\)", "", s) != "") {
      stop("The stats string [", stats, "] is not formatted properly. Use for ",
           "example \"pair(t) f(p)\".", call. = FALSE)
    }
    for (it in items) {
      nm <- sub("\\(.*$", "", it)
      if (nm %in% names(user)) stop("The test name [", nm, "] is used more than once in `stats`.",
                                    call. = FALSE)
      user[[nm]] <- sub("^.*\\((.*)\\)$", "\\1", it)
    }
  } else if (!is.null(stats)) {
    user <- as.list(stats)
  }
  for (nm in names(user)) {
    if (!nm %in% names(defaults)) {
      stop("The test name [", nm, "] in `stats` is not allowed. Allowed names ",
           "are [desc pair f feq].", call. = FALSE)
    }
    if (!user[[nm]] %in% names(baltab_stat_labels[[nm]])) {
      stop("The name [", user[[nm]], "] in [", nm, "(", user[[nm]], ")] is not ",
           "an allowed statistic. Allowed are [",
           paste(names(baltab_stat_labels[[nm]]), collapse = " "), "].", call. = FALSE)
    }
  }
  out <- utils::modifyList(defaults, user)
  out$user <- user
  out
}

baltab_label <- function(stats, test) baltab_stat_labels[[test]][[stats[[test]]]]

# ---- note ------------------------------------------------------------------

#' @noRd
baltab_note <- function(full_input, stats, fix, covars, ftest, feqtest,
                        starlevels, vce_type, clustervar, wtype, weight_var) {
  note <- paste0("If the table includes missing values (.n, .o, .v etc.) see the ",
                 "Missing values section in the help file for the Stata command ",
                 "iebaltab for definitions of these values. ")
  pout_lbl <- baltab_label(stats, "pair")
  if ((ftest || feqtest) && pout_lbl != "none") {
    test_sentence <- "pairwise and f-test regressions"
  } else if (ftest || feqtest) {
    test_sentence <- "f-test regressions"
  } else {
    test_sentence <- "pairwise regressions"
  }
  if (!is.null(covars)) {
    note <- paste0(note, " Covariate(s) used in ", test_sentence, ": [",
                   paste(covars, collapse = " "), "].")
  }
  if (!is.null(fix)) {
    note <- paste0(note, " Fixed effect used in ", test_sentence, ": [", fix, "].")
  }
  if (!is.null(starlevels)) {
    sl <- vapply(starlevels, stata_level, character(1))
    note <- paste0(note, " Significance: ***=", sl[3], ", **=", sl[2], ", *=", sl[1], ".")
  }
  if (vce_type == "robust") note <- paste0(note, " Errors are robust. ")
  if (vce_type == "cluster") note <- paste0(note, " Errors are clustered at variable: [",
                                            clustervar, "]. ")
  if (vce_type == "bootstrap") note <- paste0(note, " Errors are estimeated using bootstrap. ")
  if (!is.null(wtype)) {
    wname <- c(fweight = "frequency", aweight = "analytical",
               pweight = "probability", iweight = "importance")[[wtype]]
    note <- paste0(note, " Observations are weighted using variable ", weight_var,
                   " as ", wname, " weights.")
  }
  note <- paste0(note, " Full user input as written by user: [", full_input, "]")
  gsub("\\s+", " ", trimws(note))
}

#' Write a significance level the way Stata stores it in a numlist (".1")
#' @noRd
stata_level <- function(x) {
  s <- format(x, scientific = FALSE, trim = TRUE)
  sub("^0\\.", ".", s)
}

#' @noRd
baltab_check_onerow <- function(rmat, fmat, stat, ftest, feqtest) {
  unit <- if (stat == "n") "observations" else "clusters"
  cols <- grep(paste0("^", stat, "_"), colnames(rmat), value = TRUE)
  bad <- character(0)
  for (cn in cols) {
    gp <- sub(paste0("^", stat, "_"), "", cn)
    vals <- unname(rmat[, cn])
    if (length(unique(vals)) > 1L) bad <- union(bad, gp)
    if (ftest && grepl("_", gp)) {
      fv <- fmat[1L, paste0("f", stat, "_", gp)]
      if (!identical(unname(vals[1]), unname(fv))) bad <- union(bad, gp)
    }
  }
  if (feqtest && length(unique(rmat[, paste0("feq", stat)])) > 1L) bad <- union(bad, "feqtest")
  if (length(bad)) {
    stop("`onerow` may only be used if the number of ", unit, " with non-missing ",
         "values is the same in all groups across all balance variables. This is ",
         "not true for group(s): [", paste(sort(bad), collapse = " "), "].", call. = FALSE)
  }
}

# ---- table builders --------------------------------------------------------

#' Value lookup with Stata display of missing codes
#' @noRd
baltab_val <- function(spec, row, col, fmt = NULL, f = FALSE) {
  m <- if (f) spec$fmat else spec$rmat
  cd <- if (f) spec$fcodes else spec$rcodes
  v <- m[row, col]
  code <- cd[row, col]
  if (is.na(v)) return(if (nzchar(code)) code else ".")
  if (is.null(fmt)) stata_num(v) else stata_format(v, fmt)
}

#' @noRd
baltab_stars <- function(p, starlevels) {
  if (is.null(starlevels) || is.na(p)) return("")
  if (p < starlevels[3]) return("***")
  if (p < starlevels[2]) return("**")
  if (p < starlevels[1]) return("*")
  ""
}

#' Build the exported table as a character matrix (CSV/Excel layout)
#' @noRd
baltab_tab <- function(spec) {
  grp <- spec$order_codes
  lbls <- spec$col_labels
  if (spec$total) {
    grp <- c("t", grp)
    lbls <- c(spec$tot_lbl, lbls)
  }
  one <- spec$onerow
  dval <- spec$stats$desc
  pval <- spec$stats$pair
  fval <- spec$stats$f
  dlbl <- baltab_label(spec$stats, "desc")
  plbl <- baltab_label(spec$stats, "pair")
  flbl <- baltab_label(spec$stats, "f")
  fmt <- spec$format

  t1 <- ""; t2 <- ""; t3 <- "Variable"
  for (i in seq_along(grp)) {
    if (!one) { t1 <- c(t1, ""); t2 <- c(t2, ""); t3 <- c(t3, spec$ntitle) }
    t1 <- c(t1, paste0(" (", i, ") "))
    t2 <- c(t2, lbls[i])
    t3 <- c(t3, paste0("Mean/(", dlbl, ")"))
  }
  if (spec$feqtest) {
    if (!one) { t1 <- c(t1, ""); t2 <- c(t2, ""); t3 <- c(t3, spec$ntitle) }
    t1 <- c(t1, "F-test for balance")
    t2 <- c(t2, "across all groups")
    t3 <- c(t3, "F-stat/P-value")
  }
  for (pn in spec$pairs) {
    cds <- strsplit(pn, "_", fixed = TRUE)[[1]]
    if (!one) { t1 <- c(t1, ""); t2 <- c(t2, ""); t3 <- c(t3, spec$ntitle) }
    t1 <- c(t1, paste0("(", match(cds[1], grp), ")-(", match(cds[2], grp), ")"))
    t2 <- c(t2, "Pairwise t-test")
    t3 <- c(t3, plbl)
  }
  rows <- list(t1, t2, t3)

  for (r in seq_along(spec$row_labels)) {
    up <- spec$row_labels[[r]]; down <- ""
    for (gk in grp) {
      if (!one) {
        up <- c(up, baltab_val(spec, r, paste0("n_", gk)))
        down <- c(down, if (spec$cl_used) baltab_val(spec, r, paste0("cl_", gk)) else "")
      }
      up <- c(up, baltab_val(spec, r, paste0("mean_", gk), fmt))
      down <- c(down, paste0("(", baltab_val(spec, r, paste0(dval, "_", gk), fmt), ")"))
    }
    if (spec$feqtest) {
      if (!one) {
        up <- c(up, baltab_val(spec, r, "feqn"))
        down <- c(down, if (spec$cl_used) baltab_val(spec, r, "feqcl") else "")
      }
      st <- baltab_stars(spec$rmat[r, "feqp"], spec$starlevels)
      up <- c(up, paste0(baltab_val(spec, r, "feqf", fmt), st))
      down <- c(down, baltab_val(spec, r, "feqp", fmt))
    }
    for (pn in spec$pairs) {
      if (!one) {
        up <- c(up, baltab_val(spec, r, paste0("n_", pn)))
        down <- c(down, if (spec$cl_used) baltab_val(spec, r, paste0("cl_", pn)) else "")
      }
      st <- baltab_stars(spec$rmat[r, paste0("p_", pn)], spec$starlevels)
      up <- c(up, paste0(baltab_val(spec, r, paste0(pval, "_", pn), fmt), st))
      down <- c(down, "")
    }
    rows <- c(rows, list(up, down))
  }

  ncols <- length(t1)
  if (spec$ftest) {
    nskip <- (length(grp) + spec$feqtest) * (if (one) 1L else 2L)
    fup <- c(paste0("F-test of joint significance (", flbl, ")"), rep("", nskip))
    fdown <- c("F-test, number of observations", rep("", nskip))
    fcl <- c("F-test, number of clusters", rep("", nskip))
    for (pn in spec$pairs) {
      if (!one) { fup <- c(fup, ""); fdown <- c(fdown, ""); fcl <- c(fcl, "") }
      st <- baltab_stars(spec$fmat[1L, paste0("fp_", pn)], spec$starlevels)
      fup <- c(fup, paste0(baltab_val(spec, 1L, paste0("f", fval, "_", pn), fmt, f = TRUE), st))
      fdown <- c(fdown, baltab_val(spec, 1L, paste0("fn_", pn), f = TRUE))
      fcl <- c(fcl, baltab_val(spec, 1L, paste0("fcl_", pn), f = TRUE))
    }
    rows <- c(rows, list(fup))
    if (!one) rows <- c(rows, list(fdown))
    if (!one && spec$cl_used) rows <- c(rows, list(fcl))
  }
  if (one) {
    nrow_ <- "Number of observations"; clrow <- "Number of clusters"
    for (gk in grp) {
      nrow_ <- c(nrow_, baltab_val(spec, 1L, paste0("n_", gk)))
      clrow <- c(clrow, baltab_val(spec, 1L, paste0("cl_", gk)))
    }
    if (spec$feqtest) {
      nrow_ <- c(nrow_, baltab_val(spec, 1L, "feqn"))
      clrow <- c(clrow, baltab_val(spec, 1L, "feqcl"))
    }
    for (pn in spec$pairs) {
      nrow_ <- c(nrow_, baltab_val(spec, 1L, paste0("n_", pn)))
      clrow <- c(clrow, baltab_val(spec, 1L, paste0("cl_", pn)))
    }
    rows <- c(rows, list(nrow_))
    if (spec$cl_used) rows <- c(rows, list(clrow))
  }
  if (nzchar(spec$note)) rows <- c(rows, list(spec$note))

  ncols <- max(lengths(rows))
  tab <- t(vapply(rows, function(r) c(r, rep("", ncols - length(r))), character(ncols)))
  tab
}

#' Build the LaTeX table
#' @noRd
baltab_tex <- function(spec, userinput, texdocument, texcaption, texlabel,
                       texcolwidth, texnotewidth, texnotefile) {
  grp <- spec$order_codes
  lbls <- spec$col_labels
  if (spec$total) {
    grp <- c("t", grp)
    lbls <- c(spec$tot_lbl, lbls)
  }
  one <- spec$onerow
  fmt <- spec$format
  dval <- spec$stats$desc; pval <- spec$stats$pair; fval <- spec$stats$f
  dlbl <- baltab_label(spec$stats, "desc")
  plbl <- baltab_label(spec$stats, "pair")
  flbl <- baltab_label(spec$stats, "f")
  npairs <- length(spec$pairs)

  out <- c("%%% Table created in R by function iebaltab() of the ietoolkit package",
           "%%% (https://github.com/RRMaximiliano/ietoolkit-r)",
           "%%% (port of https://github.com/worldbank/ietoolkit)",
           "%%% The command was specified exactly like this: ",
           paste0("%%% ", userinput), "")
  if (texdocument) {
    if (!is.null(texcaption)) {
      texcaption <- gsub("%", "\\%", texcaption, fixed = TRUE)
      texcaption <- gsub("_", "\\_", texcaption, fixed = TRUE)
      texcaption <- gsub("&", "\\&", texcaption, fixed = TRUE)
    }
    out <- c("\\documentclass{article}", "", "% ----- Preamble ",
             "\\usepackage[utf8]{inputenc}", "\\usepackage{adjustbox}",
             "% ----- End of preamble ", "", " \\begin{document}", "",
             "\\begin{table}[!htbp]", "\\centering")
    if (!is.null(texcaption)) out <- c(out, paste0("\\caption{", texcaption, "}"))
    if (!is.null(texlabel)) out <- c(out, paste0("\\label{", texlabel, "}"))
    out <- c(out, "\\begin{adjustbox}{max width=\\textwidth}")
  }

  numcols <- if (one) 1L else 2L
  titlecols <- if (one) "c" else "cc"
  frowcols <- if (one) "& " else "& & "
  colstring <- if (is.null(texcolwidth)) "l" else paste0("p{", texcolwidth, "}")
  colstring <- paste0(colstring, strrep(titlecols, length(grp) + spec$feqtest + npairs))
  out <- c(out, paste0("\\begin{tabular}{@{\\extracolsep{5pt}}", colstring, "}"),
           "\\\\[-1.8ex]\\hline \\hline \\\\[-1.8ex]")

  r1 <- ""; r2 <- ""; r3 <- "Variable"
  for (i in seq_along(grp)) {
    gl <- tex_escape(lbls[i])
    r1 <- paste0(r1, " & \\multicolumn{", numcols, "}{c}{(", i, ")} ")
    r2 <- paste0(r2, " & \\multicolumn{", numcols, "}{c}{", gl, "} ")
    r3 <- if (one) paste0(r3, " & Mean/(", dlbl, ")") else
      paste0(r3, " & ", spec$ntitle, " & Mean/(", dlbl, ")")
  }
  if (spec$feqtest) {
    r1 <- paste0(r1, " & \\multicolumn{", numcols, "}{c}{F-test for balance}")
    r2 <- paste0(r2, " & \\multicolumn{", numcols, "}{c}{across all groups}")
    r3 <- if (one) paste0(r3, " & F-stat/P-value") else
      paste0(r3, " & ", spec$ntitle, " & F-stat/P-value")
  }
  if (npairs > 0L) {
    for (pn in spec$pairs) {
      cds <- strsplit(pn, "_", fixed = TRUE)[[1]]
      r1 <- paste0(r1, " & \\multicolumn{", numcols, "}{c}{(", match(cds[1], grp),
                   ")-(", match(cds[2], grp), ")}")
      r3 <- if (one) paste0(r3, " & ", plbl) else paste0(r3, " & ", spec$ntitle, " & ", plbl)
    }
    r2 <- paste0(r2, " & \\multicolumn{", npairs * numcols, "}{c}{Pairwise t-test} ")
  }
  out <- c(out, paste0(r1, " \\\\"), paste0(r2, " \\\\"),
           paste0(r3, " \\\\ \\hline \\\\[-1.8ex] "))

  for (r in seq_along(spec$row_labels)) {
    up <- tex_escape(spec$row_labels[[r]]); down <- ""
    for (gk in grp) {
      if (!one) {
        up <- paste0(up, "   & ", baltab_val(spec, r, paste0("n_", gk)), " ")
        cl <- if (spec$cl_used) baltab_val(spec, r, paste0("cl_", gk)) else ""
        down <- paste0(down, " & ", cl, " ")
      }
      up <- paste0(up, "   & ", baltab_val(spec, r, paste0("mean_", gk), fmt), " ")
      down <- paste0(down, " & (", baltab_val(spec, r, paste0(dval, "_", gk), fmt), ") ")
    }
    if (spec$feqtest) {
      if (!one) {
        up <- paste0(up, "   & ", baltab_val(spec, r, "feqn"), " ")
        cl <- if (spec$cl_used) baltab_val(spec, r, "feqcl") else ""
        down <- paste0(down, " & ", cl, " ")
      }
      st <- baltab_stars(spec$rmat[r, "feqp"], spec$starlevels)
      up <- paste0(up, "   & ", baltab_val(spec, r, "feqf", fmt), st, " ")
      down <- paste0(down, " & ", baltab_val(spec, r, "feqp", fmt), " ")
    }
    for (pn in spec$pairs) {
      if (!one) {
        up <- paste0(up, "   & ", baltab_val(spec, r, paste0("n_", pn)), " ")
        cl <- if (spec$cl_used) baltab_val(spec, r, paste0("cl_", pn)) else ""
        down <- paste0(down, " & ", cl, " ")
      }
      st <- baltab_stars(spec$rmat[r, paste0("p_", pn)], spec$starlevels)
      up <- paste0(up, "   & ", baltab_val(spec, r, paste0(pval, "_", pn), fmt), st, " ")
      down <- paste0(down, " & ")
    }
    out <- c(out, paste0(up, "  \\\\"), paste0(down, " \\\\ [1ex]"))
  }

  if (spec$ftest) {
    out <- c(out, "\\hline \\\\[-1.8ex]")
    skips <- strrep(paste0(" ", frowcols, " "), 0L)
    fup <- paste0("F-test of joint significance (", flbl, ")")
    fdown <- "F-test, number of observations"
    fcl <- "F-test, number of clusters"
    for (i in seq_len(length(grp) + spec$feqtest)) {
      fup <- paste0(fup, " ", frowcols, " ")
      fdown <- paste0(fdown, " ", frowcols, " ")
      fcl <- paste0(fcl, " ", frowcols, " ")
    }
    for (pn in spec$pairs) {
      st <- baltab_stars(spec$fmat[1L, paste0("fp_", pn)], spec$starlevels)
      fup <- paste0(fup, "   ", frowcols, " ",
                    baltab_val(spec, 1L, paste0("f", fval, "_", pn), fmt, f = TRUE), st, " ")
      fdown <- paste0(fdown, " ", frowcols, " ", baltab_val(spec, 1L, paste0("fn_", pn), f = TRUE), " ")
      fcl <- paste0(fcl, "   ", frowcols, " ", baltab_val(spec, 1L, paste0("fcl_", pn), f = TRUE), " ")
    }
    out <- c(out, paste0(fup, " \\\\"))
    if (!one) out <- c(out, paste0(fdown, " \\\\"))
    if (!one && spec$cl_used) out <- c(out, paste0(fcl, " \\\\"))
  }

  if (one) {
    out <- c(out, "\\hline \\\\[-1.8ex]")
    nr <- "Number of observations"; clr <- "Number of clusters"
    for (gk in grp) {
      nr <- paste0(nr, "  & ", baltab_val(spec, 1L, paste0("n_", gk)), " ")
      clr <- paste0(clr, " & ", baltab_val(spec, 1L, paste0("cl_", gk)), " ")
    }
    if (spec$feqtest) {
      nr <- paste0(nr, " & ", baltab_val(spec, 1L, "feqn"))
      clr <- paste0(clr, " & ", baltab_val(spec, 1L, "feqcl"))
    }
    for (pn in spec$pairs) {
      nr <- paste0(nr, " & ", baltab_val(spec, 1L, paste0("n_", pn)), " ")
      clr <- paste0(clr, " & ", baltab_val(spec, 1L, paste0("cl_", pn)), " ")
    }
    out <- c(out, paste0(nr, " \\\\"))
    if (spec$cl_used) out <- c(out, paste0(clr, " \\\\"))
  }
  out <- c(out, "\\hline \\hline \\\\[-1.8ex]")

  note_lines <- NULL
  if (nzchar(spec$note)) {
    note <- tex_escape(spec$note)
    if (is.null(texnotefile)) {
      total_cols <- 1L + numcols * length(grp) + npairs + if (spec$feqtest) numcols else 0L
      out <- c(out,
               paste0("%%% This is the note. If it does not have the correct margins, ",
                      "use texnotewidth() option or change the number before ",
                      "'\\textwidth' in line below to fit it to table size."),
               paste0("\\multicolumn{", total_cols, "}{@{} p{",
                      if (is.null(texnotewidth)) "" else stata_level(texnotewidth),
                      "\\textwidth}}{", note, "}"))
    } else {
      note_lines <- note
    }
  }
  out <- c(out, "", "\\end{tabular}")
  if (texdocument) out <- c(out, "\\end{adjustbox}", "\\end{table}", "\\end{document}")
  list(table = out, note = note_lines)
}
