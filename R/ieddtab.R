#' Difference-in-differences tables
#'
#' `ieddtab()` is the R port of the Stata command `ieddtab`. For each outcome
#' variable it runs the difference-in-differences regression and reports the
#' baseline means of the control and treatment groups, the first difference
#' (the change between the two periods) in each group and the second
#' difference (the difference-in-differences coefficient). It reproduces the
#' regressions, variance estimators, the result matrix `r(ieddtabResults)`,
#' the table shown in the Stata Results window and the LaTeX file written by
#' `savetex()` of the Stata command (ietoolkit 7.5).
#'
#' @section Estimation:
#' For each outcome `y` the second difference comes from
#' `reg y treatment time treatment*time covariates [weights], vce()`; the
#' reported coefficient is the one on the interaction. The observations used
#' in that regression define the sample of every other statistic in the row.
#' The first differences are the coefficients on `time` in
#' `reg y time covariates if treatment == 0` (control) and
#' `if treatment == 1` (treatment). The four group means come from
#' `mean y if treatment == a & time == b`. The means use clustered or
#' bootstrapped errors when `vce` asks for them, but never robust errors,
#' as in Stata. Robust errors use the HC1 correction and clustered errors use
#' Stata's `(N-1)/(N-k) * G/(G-1)` correction with `G - 1` degrees of
#' freedom. With `errortype = "sd"` the error shown is the standard error
#' times the square root of the number of observations of that estimation.
#'
#' @section Differences from the Stata command:
#' `in` is not supported; use `subset`. With `nonotes = TRUE` and no
#' `addnotes`, Stata 7.5 stops with `option note() required` when `savetex()`
#' is used; `ieddtab()` stops with an explanatory error in the same case.
#' With `vce = "bootstrap"` the results depend on random draws and cannot
#' reproduce Stata's. General (`g`) display formats are approximated.
#'
#' @param data A data frame.
#' @param varlist Character vector of numeric outcome variables.
#' @param time Name of the time dummy (0 baseline, 1 follow-up).
#' @param treatment Name of the treatment dummy (0 control, 1 treatment).
#' @param covariates Character vector of covariates included in the first
#'   and second difference regressions. Use `"i.var"` (or a factor or
#'   character column) for indicator sets with the lowest level as base,
#'   like Stata's `i.var`.
#' @param vce Variance estimator: `NULL` (OLS), `"robust"`, `"cluster"` (with
#'   `cluster`), `"cluster varname"` as in Stata, or `"bootstrap"`.
#' @param cluster Name of the cluster variable when `vce = "cluster"`.
#' @param weights Name of a weight variable, or a numeric vector.
#' @param weight_type One of `"aweight"`, `"fweight"`, `"pweight"` or
#'   `"iweight"` (Stata abbreviations are accepted).
#' @param starlevels Three significance levels in strictly descending order.
#' @param stardrop Do not add significance stars and drop the note on them.
#' @param rowlabtype `"varname"` (default) or `"varlab"` to use variable
#'   labels (the `label` attribute) as row titles.
#' @param rowlabtext Row titles, as a Stata label string
#'   (`"income Income @@ consumption Consumption"`) or a named vector
#'   (`c(income = "Income")`).
#' @param errortype `"se"` (default) for standard errors, `"sd"` for
#'   standard deviations or `"errhide"` to show no errors.
#' @param format Stata display format for all statistics other than the
#'   numbers of observations and clusters, such as `"%9.2f"` (default) or
#'   `"%12.3fc"`. Only `f`, `fc`, `g`, `gc` and `e` formats are allowed.
#' @param onerow Show the numbers of observations (and clusters) in one row
#'   at the bottom of the LaTeX table. They must be the same for all
#'   outcomes.
#' @param addnotes Text added before the automatic note.
#' @param nonotes Suppress the automatic note.
#' @param savetex Path of a LaTeX file to write the table to. Without an
#'   extension `.tex` is added; only `.tex` and `.txt` are allowed.
#' @param replace Overwrite an existing file.
#' @param texdocument Write a stand-alone LaTeX document.
#' @param texcaption,texlabel LaTeX caption and label (used with
#'   `texdocument = TRUE`).
#' @param texnotewidth Width of the LaTeX note as a multiple of `\textwidth`.
#' @param texvspace Space between rows in the LaTeX table, a number followed
#'   by one of `cm`, `mm`, `pt`, `in`, `ex` or `em`. Default `"3ex"`.
#' @param nonumbers Omit the column numbers from the LaTeX table header.
#' @param subset Optional logical expression evaluated in `data`, the
#'   equivalent of Stata's `if`.
#' @param reps,seed Replications and seed for `vce = "bootstrap"`.
#'
#' @return An object of class `ieddtab`: a list with the result matrix
#'   `ieddtabResults` (one row per outcome and the 31 columns of Stata's
#'   `r(ieddtabResults)`; statistics that do not apply, such as the number of
#'   clusters without clustering, are `NA`), the `note`, the table as shown
#'   in the Stata Results window (`window`), the lines of the LaTeX file
#'   (`tex`, when `savetex` is used) and the call. The object prints as the
#'   Results-window table followed by the note.
#' @export
#' @examples
#' dd <- ieddtab(ie_panel, c("income", "consumption"), time = "round",
#'               treatment = "tmt", vce = "cluster village")
#' dd
#' dd$ieddtabResults["income", c("2D", "2D_err", "2D_N", "2D_clus")]
ieddtab <- function(data, varlist, time, treatment, covariates = NULL,
                    vce = NULL, cluster = NULL, weights = NULL,
                    weight_type = "aweight", starlevels = c(0.1, 0.05, 0.01),
                    stardrop = FALSE, rowlabtype = NULL, rowlabtext = NULL,
                    errortype = NULL, format = NULL, onerow = FALSE,
                    addnotes = NULL, nonotes = FALSE, savetex = NULL,
                    replace = FALSE, texdocument = FALSE, texcaption = NULL,
                    texlabel = NULL, texnotewidth = NULL, texvspace = NULL,
                    nonumbers = FALSE, subset = NULL, reps = 50L, seed = NULL) {

  call <- match.call()
  stopifnot(is.data.frame(data))
  data <- as.data.frame(data)

  # ---- sample (Stata: marksample touse, novarlist; keep if touse) ----------
  sub <- eval(substitute(subset), data, parent.frame())
  if (!is.null(sub)) {
    if (!is.logical(sub) || length(sub) != nrow(data)) {
      stop("`subset` must evaluate to a logical vector with one value per row.",
           call. = FALSE)
    }
    keep <- !is.na(sub) & sub
  } else {
    keep <- rep(TRUE, nrow(data))
  }
  w_all <- resolve_weights(data, weights)
  data <- subset_rows(data, keep)
  w <- if (is.null(w_all)) NULL else w_all[keep]
  wtype <- if (is.null(w)) NULL else ie_weight_type(weight_type)
  weight_var <- if (is.character(weights) && length(weights) == 1L) weights else "weights"

  # ---- variables ------------------------------------------------------------
  if (missing(varlist) || length(varlist) == 0L) {
    stop("At least one outcome variable is required in `varlist`.", call. = FALSE)
  }
  if (missing(time) || is.null(time)) stop("The argument `time` is required.", call. = FALSE)
  if (missing(treatment) || is.null(treatment)) {
    stop("The argument `treatment` is required.", call. = FALSE)
  }
  varlist <- as.character(varlist)
  check_vars(data, varlist, "varlist")
  check_vars(data, time, "time")
  check_vars(data, treatment, "treatment")
  for (v in c(varlist, time, treatment)) {
    if (!is.numeric(data[[v]])) {
      stop("The variable [", v, "] must be numeric.", call. = FALSE)
    }
  }
  if (time %in% varlist) {
    stop("The variable ", time, " listed in `time` is also listed in the outcome ",
         "variables, which is not allowed.", call. = FALSE)
  }
  if (treatment %in% varlist) {
    stop("The variable ", treatment, " listed in `treatment` is also listed in the ",
         "outcome variables, which is not allowed.", call. = FALSE)
  }

  # ---- row labels -----------------------------------------------------------
  rl <- ieddtab_rowlabels(data, varlist, rowlabtype, rowlabtext)

  # ---- error type -----------------------------------------------------------
  if (is.null(errortype) || identical(errortype, "")) {
    errortype <- "se"
  } else {
    errortype <- tolower(errortype)
    if (length(errortype) != 1L || !errortype %in% c("sd", "se", "errhide")) {
      stop("The value in `errortype` (", paste(errortype, collapse = " "), ") can ",
           "only be one of the following words: se, sd, errhide.", call. = FALSE)
    }
  }

  # ---- vce ------------------------------------------------------------------
  vce_type <- "ols"
  cluster_var <- NULL
  if (!is.null(vce) && nzchar(trimws(vce))) {
    parts <- strsplit(trimws(sub(",", " ", vce, fixed = TRUE)), "\\s+")[[1]]
    vce_type <- parts[1]
    if (vce_type == "cluster") {
      cluster_var <- if (length(parts) > 1L) parts[2] else cluster
      if (is.null(cluster_var) || !cluster_var %in% names(data)) {
        stop("The cluster variable in `vce = \"", vce, "\"` does not exist. Use ",
             "`vce = \"cluster varname\"` or `vce = \"cluster\", cluster = \"varname\"`.",
             call. = FALSE)
      }
    } else if (!vce_type %in% c("robust", "bootstrap")) {
      stop("The vce type ", vce_type, " in `vce = \"", vce, "\"` is not allowed. ",
           "Only robust, cluster or bootstrap are allowed.", call. = FALSE)
    }
  }
  is_cl <- vce_type == "cluster"
  mean_vce <- if (vce_type == "robust") "ols" else vce_type

  # ---- stars and format -----------------------------------------------------
  if (is.null(starlevels)) starlevels <- c(0.1, 0.05, 0.01)
  if (!is.numeric(starlevels) || length(starlevels) != 3L || anyNA(starlevels) ||
      any(diff(starlevels) >= 0) || any(starlevels <= 0 | starlevels >= 1)) {
    stop("`starlevels` must be three values strictly between 0 and 1 in ",
         "descending order, such as c(.1, .05, .01).", call. = FALSE)
  }
  if (is.null(format) || identical(format, "")) {
    format <- "%9.2f"
  } else {
    ieddtab_check_format(format)
  }

  # ---- LaTeX options (checked before any estimation) ------------------------
  if (!is.null(savetex)) {
    savetex <- ieddtab_texname(savetex)
    if (is.null(texvspace) || identical(texvspace, "")) {
      texvspace <- "3ex"
    } else {
      ieddtab_check_vspace(texvspace)
    }
    if (!is.null(texnotewidth) && (!is.numeric(texnotewidth) || length(texnotewidth) != 1L ||
                                   texnotewidth <= 0)) {
      stop("The value in `texnotewidth` must be a single positive number.", call. = FALSE)
    }
    if (nonotes && is.null(addnotes)) {
      stop("`nonotes = TRUE` cannot be combined with `savetex` unless `addnotes` ",
           "is also used. The Stata command (ietoolkit 7.5) stops with \"option ",
           "note() required\" in this case.", call. = FALSE)
    }
    if (file.exists(savetex) && !isTRUE(replace)) {
      stop("File '", savetex, "' already exists. Use `replace = TRUE` to overwrite it.",
           call. = FALSE)
    }
  }

  # ---- covariates -----------------------------------------------------------
  cov_X <- NULL
  if (!is.null(covariates) && length(covariates)) {
    cov_X <- ieddtab_covariates(data, covariates)
  }

  # ---- estimation -----------------------------------------------------------
  colnames_r <- c(paste0("2D", c("", "_err", "_stars", "_N", "_clus")),
                  paste0("1DC", c("", "_err", "_stars", "_N", "_clus")),
                  paste0("1DT", c("", "_err", "_stars", "_N", "_clus")),
                  as.vector(t(outer(c("C0", "T0", "C1", "T1"),
                                    c("_mean", "_err", "_N", "_clus"), paste0))))
  res <- matrix(NA_real_, nrow = length(varlist), ncol = length(colnames_r),
                dimnames = list(varlist, colnames_r))

  tr <- as.numeric(data[[treatment]])
  tm <- as.numeric(data[[time]])
  inter <- tr * tm
  clv <- if (is_cl) data[[cluster_var]] else NULL

  fit_reg <- function(y, X, rows, vtype) {
    ie_reg(y[rows], if (is.null(X)) NULL else X[rows, , drop = FALSE],
           w = if (is.null(w)) NULL else w[rows], wtype = wtype, vce = vtype,
           cluster = if (vtype == "cluster") clv[rows] else NULL,
           reps = reps, seed = seed)
  }
  coef_stats <- function(fit, name) {
    if (!name %in% names(fit$b)) return(c(b = 0, se = NA_real_, p = NA_real_))
    b <- unname(fit$b[name])
    se <- sqrt(fit$V[name, name])
    p <- if (is.na(fit$df_r)) 2 * stats::pnorm(-abs(b / se)) else
      2 * stats::pt(-abs(b / se), fit$df_r)
    c(b = b, se = se, p = p)
  }
  conv_err <- function(se, N) if (errortype == "sd") se * sqrt(N) else se
  nstars <- function(p) {
    if (stardrop || is.na(p)) return(0)
    sum(p < starlevels)
  }

  for (v in varlist) {
    y <- as.numeric(data[[v]])
    X2 <- cbind(`_treatment` = tr, `_time` = tm, `_interaction` = inter, cov_X)
    # The estimation sample of the second difference regression (e(sample))
    regsample <- !is.na(y) & stats::complete.cases(X2)
    if (!is.null(w)) regsample <- regsample & !is.na(w) & w != 0
    if (is_cl) regsample <- regsample & !is.na(clv)

    fit <- fit_reg(y, X2, rep(TRUE, length(y)), vce_type)
    ieddtab_test_dummies(tm, tr, regsample, time, treatment, v)

    cs <- coef_stats(fit, "_interaction")
    res[v, "2D"] <- cs[["b"]]
    res[v, "2D_err"] <- conv_err(cs[["se"]], fit$N)
    res[v, "2D_stars"] <- nstars(cs[["p"]])
    res[v, "2D_N"] <- fit$N
    if (is_cl) res[v, "2D_clus"] <- fit$N_clust

    X1 <- cbind(`_time` = tm, cov_X)
    for (g in c(0, 1)) {
      key <- if (g == 0) "1DC" else "1DT"
      rows <- regsample & tr == g
      f1 <- fit_reg(y, X1, rows, vce_type)
      cs <- coef_stats(f1, "_time")
      res[v, key] <- cs[["b"]]
      res[v, paste0(key, "_err")] <- conv_err(cs[["se"]], f1$N)
      res[v, paste0(key, "_stars")] <- nstars(cs[["p"]])
      res[v, paste0(key, "_N")] <- f1$N
      if (is_cl) res[v, paste0(key, "_clus")] <- f1$N_clust
    }

    for (tt in c(0, 1)) for (g in c(0, 1)) {
      key <- paste0(if (g == 0) "C" else "T", tt)
      rows <- regsample & tr == g & tm == tt
      fm <- fit_reg(y, NULL, rows, mean_vce)
      # -mean- reports the sum of importance weights as N, without truncation
      if (identical(wtype, "iweight")) fm$N <- sum(w[rows & !is.na(y)])
      res[v, paste0(key, "_mean")] <- unname(fm$b["_cons"])
      res[v, paste0(key, "_err")] <- conv_err(ie_se(fm, "_cons"), fm$N)
      res[v, paste0(key, "_N")] <- fm$N
      if (is_cl) {
        cl_rows <- clv[rows]
        res[v, paste0(key, "_clus")] <- length(unique(cl_rows[!is.na(cl_rows)]))
      }
    }
  }

  # ---- onerow check ---------------------------------------------------------
  if (onerow) ieddtab_test_onerow(res, varlist, is_cl)

  # ---- note -----------------------------------------------------------------
  note <- ""
  if (!nonotes) {
    note_obs <- paste("The baseline means only include observations not omitted in the",
                      "1st and 2nd differences. The number of observations in the 1st",
                      "and 2nd differences includes both baseline and follow-up observations.")
    note_stars <- ""
    if (!stardrop) {
      sl <- ieddtab_numstr(starlevels)
      note_stars <- paste0("***, **, and * indicate significance at the ", sl[3], ", ",
                           sl[2], ", and ", sl[1], " percent critical level.")
    }
    note_cov <- ""
    if (!is.null(covariates) && length(covariates)) {
      note_cov <- paste0("The following variable(s) was included as covariates [",
                         paste(covariates, collapse = " "), "].")
    }
    note_error <- ""
    if (vce_type != "ols" && errortype != "errhide") {
      vname <- if (errortype == "se") "standard errors" else "standard deviations"
      note_error <- switch(vce_type,
        robust = paste0("1st and 2nd difference ", vname, " are robust. "),
        cluster = paste0("All columns display ", vname, " clustered at variable ",
                         cluster_var, ". "),
        bootstrap = paste0("All columns display ", vname, " estimated using bootstrap. "))
    }
    note_weight <- ""
    if (!is.null(wtype)) {
      wname <- c(aweight = "analytical", fweight = "frequency",
                 pweight = "probability", iweight = "importance")[[wtype]]
      note_weight <- paste0("Variable ", weight_var, " used as ", wname, " weight. ")
    }
    note <- paste(note_obs, note_stars, note_cov, note_error, note_weight)
  }
  if (!is.null(addnotes) && nzchar(addnotes)) note <- paste(addnotes, note)
  note <- ieddtab_stritrim(note)

  # ---- outputs --------------------------------------------------------------
  spec <- list(res = res, labels = rl$labels, labmaxlen = rl$maxlen,
               errortype = errortype, format = format, cluster = is_cl,
               onerow = onerow, note = note)
  window <- ieddtab_window(spec)

  tex <- NULL
  if (!is.null(savetex)) {
    tex <- ieddtab_tex(spec, texdocument = texdocument, texcaption = texcaption,
                       texlabel = texlabel, texnotewidth = texnotewidth,
                       texvspace = texvspace, nonumbers = nonumbers)
    writeLines(tex, savetex, useBytes = TRUE)
    message("Table saved to: ", savetex)
  }

  structure(list(ieddtabResults = res, note = note, window = window, tex = tex,
                 call = call),
            class = "ieddtab")
}

#' @export
print.ieddtab <- function(x, ...) {
  cat(x$window, sep = "\n")
  if (nzchar(x$note)) cat(strwrap(x$note, width = getOption("width", 80L)), sep = "\n")
  invisible(x)
}

# ---- input helpers -----------------------------------------------------------

#' Stata's strtrim (blanks only)
#' @noRd
ieddtab_trim <- function(x) sub(" +$", "", sub("^ +", "", x))

#' Stata's stritrim(strtrim(x)): trim and collapse repeated blanks
#' @noRd
ieddtab_stritrim <- function(x) gsub(" {2,}", " ", ieddtab_trim(x))

#' A number as Stata writes it in a numlist (".05", "1.2")
#' @noRd
ieddtab_numstr <- function(x) {
  s <- vapply(x, function(z) format(z, digits = 15, scientific = FALSE, trim = TRUE),
              character(1))
  sub("^(-?)0\\.", "\\1.", s)
}

#' Stata's -gettoken- with parse("@@"): every "@" is a parsing character
#' @noRd
ieddtab_gettoken_at <- function(s) {
  if (!nzchar(s)) return(list(token = "", rest = ""))
  if (substr(s, 1L, 1L) == "@") {
    return(list(token = "@", rest = substr(s, 2L, nchar(s))))
  }
  pos <- regexpr("@", s, fixed = TRUE)
  if (pos < 0) return(list(token = s, rest = ""))
  list(token = substr(s, 1L, pos - 1L), rest = substr(s, pos, nchar(s)))
}

#' Row labels as Stata's prepRowLabels and the output writers produce them
#'
#' Stata collects the labels in one string separated by "@@" and splits it
#' again in the output writers. The split keeps a trailing blank on every
#' label but the last, and a variable without a label (with
#' `rowlabtype = "varlab"`) turns the following labels into "@". Both are
#' reproduced so that the LaTeX file is identical to Stata's.
#' @noRd
ieddtab_rowlabels <- function(data, varlist, rowlabtype, rowlabtext) {
  if (is.null(rowlabtype)) rowlabtype <- ""
  if (!rowlabtype %in% c("varlab", "", "varname")) {
    stop("Row label type [", rowlabtype, "] is not a valid row label type. Use ",
         "either \"varlab\" or \"varname\" (the default).", call. = FALSE)
  }
  manual <- character(0)
  if (!is.null(rowlabtext)) {
    if (!is.null(names(rowlabtext)) && all(nzchar(names(rowlabtext)))) {
      manual <- stats::setNames(ieddtab_trim(as.character(rowlabtext)), names(rowlabtext))
      bad <- setdiff(names(manual), varlist)
      if (length(bad)) {
        stop("Variable [", bad[1], "] listed in `rowlabtext` is not found among ",
             "the outcome variables.", call. = FALSE)
      }
      if (any(!nzchar(manual))) {
        stop("Every variable listed in `rowlabtext` needs a label.", call. = FALSE)
      }
    } else {
      if (length(rowlabtext) != 1L) {
        stop("`rowlabtext` must be a single string such as \"var1 Label 1 @@ ",
             "var2 Label 2\" or a named vector.", call. = FALSE)
      }
      rest <- ieddtab_trim(rowlabtext)
      nm <- character(0); lb <- character(0)
      while (nzchar(ieddtab_trim(rest))) {
        tk <- ieddtab_gettoken_at(ieddtab_trim(rest))
        rest <- tk$rest
        nal <- ieddtab_trim(tk$token)
        name <- sub(" .*$", "", nal)
        label <- if (grepl(" ", nal, fixed = TRUE)) sub("^[^ ]* ", "", nal) else ""
        if (!name %in% varlist) {
          stop("Variable [", name, "] listed in `rowlabtext` is not found among the ",
               "outcome variables.", call. = FALSE)
        }
        label <- ieddtab_trim(label)
        if (!nzchar(label)) {
          stop("For variable [", name, "] listed in `rowlabtext` you have not ",
               "specified any label. Labels are required for all variables listed ",
               "in `rowlabtext`.", call. = FALSE)
        }
        nm <- c(nm, name); lb <- c(lb, label)
        rest <- sub("@@", "", rest, fixed = TRUE)
      }
      manual <- stats::setNames(lb, nm)
    }
  }
  this <- vapply(varlist, function(v) {
    pos <- match(v, names(manual))
    if (!is.na(pos)) return(manual[[pos]])
    if (rowlabtype == "varlab") return(var_label(data[[v]]))
    v
  }, character(1))
  maxlen <- max(c(0L, nchar(this)))

  # Split the "@@"-joined string the way the Stata output writers do
  s <- ieddtab_trim(paste0(" @@", this, collapse = ""))
  labels <- character(length(varlist))
  for (i in seq_along(varlist)) {
    s <- ieddtab_trim(sub("@@", "", s, fixed = TRUE))
    tk <- ieddtab_gettoken_at(s)
    labels[i] <- tk$token
    s <- tk$rest
  }
  list(labels = labels, maxlen = maxlen, titles = unname(this))
}

#' Check a display format the way ieddtab does
#' @noRd
ieddtab_check_format <- function(format) {
  ok <- is.character(format) && length(format) == 1L &&
    grepl("^%-?0?[0-9]+\\.[0-9]+(f|fc|e|g|gc)$", format)
  if (!ok) {
    stop("The format specified in `format` (", paste(format, collapse = " "),
         ") is not allowed. Only the Stata formats f, fc, g, gc and e are allowed, ",
         "for example \"%9.2f\".", call. = FALSE)
  }
  invisible(TRUE)
}

#' Format numbers with a Stata display format
#'
#' Exponential formats follow Stata's width rule: the number of decimals is
#' at most `max(w, 8) - 7` (`- 8` with a three-digit exponent), and all of
#' them when `d` is zero. Other formats use the shared `stata_format()`.
#' @noRd
ieddtab_format <- function(x, fmt) {
  spec <- parse_stata_format(fmt)
  if (spec$type != "e") return(stata_format(x, fmt))
  W <- max(spec$w, 8L)
  vapply(x, function(z) {
    if (is.na(z)) return(".")
    ef <- function(expd) {
      dd <- if (spec$d == 0L) W - 5L - expd else min(spec$d, W - 5L - expd)
      dd <- max(dd, 0L)
      s <- formatC(z, format = "e", digits = dd)
      if (dd == 0L) s <- sub("e", ".e", s, fixed = TRUE)
      s
    }
    s <- ef(2L)
    if (nchar(sub("^.*e[-+]", "", s)) > 2L) s <- ef(3L)
    s
  }, character(1))
}

#' Check and complete the savetex file name (Stata's texnametest)
#'
#' The extension is what follows the last "." anywhere in the path. Without
#' a "." the extension .tex is added; otherwise it must be tex or txt.
#' @noRd
ieddtab_texname <- function(path) {
  if (!grepl(".", path, fixed = TRUE)) return(paste0(path, ".tex"))
  suffix <- sub("^.*\\.", "", path)
  if (suffix == "") return(paste0(path, ".tex"))
  if (!suffix %in% c("tex", "txt")) {
    stop("The file format specified in `savetex` (", path, ") is other than .tex ",
         "or .txt. Only those two formats are allowed. If no format is specified ",
         ".tex is the default. If the path contains a \".\", for example in a ",
         "folder name, the file extension .tex or .txt must be given.", call. = FALSE)
  }
  path
}

#' Check texvspace: a number followed by a LaTeX unit
#' @noRd
ieddtab_check_vspace <- function(texvspace) {
  n <- nchar(texvspace)
  unit <- substr(texvspace, max(1L, n - 1L), n)
  if (!unit %in% c("cm", "mm", "pt", "in", "ex", "em")) {
    stop("Option `texvspace` is incorrectly specified. The vertical space unit ",
         "must be one of \"cm\", \"mm\", \"pt\", \"in\", \"ex\" or \"em\".", call. = FALSE)
  }
  value <- gsub(unit, "", texvspace, fixed = TRUE)
  if (is.na(suppressWarnings(as.numeric(value)))) {
    stop("Option `texvspace` is incorrectly specified. The vertical space value ",
         "must be numeric.", call. = FALSE)
  }
  invisible(TRUE)
}

#' Design matrix of the covariates; "i.var" enters as indicators
#' @noRd
ieddtab_covariates <- function(data, covariates) {
  covariates <- as.character(covariates)
  base <- sub("^i\\.", "", covariates)
  check_vars(data, base, "covariates")
  factors <- base[grepl("^i\\.", covariates)]
  ie_design(data, base, factors = factors)
}

#' Stata's testDDdums: time and treatment must be 0/1 dummies in the
#' estimation sample, with at least two observations in each of the four
#' combinations
#' @noRd
ieddtab_test_dummies <- function(tm, tr, regsample, time, treatment, outcome) {
  for (d in list(list(tm, time), list(tr, treatment))) {
    x <- d[[1]][regsample]
    if (any(!x %in% c(0, 1))) {
      vals <- sort(unique(x))
      stop("In the differences-in-differences regression for outcome variable [",
           outcome, "], the dummy [", d[[2]], "] must contain only values 1 and 0. ",
           "Values found in the estimation sample: ", paste(vals, collapse = ", "),
           ".", call. = FALSE)
    }
  }
  for (tt in c(0, 1)) for (g in c(0, 1)) {
    if (sum(regsample & tr == g & tm == tt) < 2L) {
      tab <- table(factor(tr[regsample], levels = c(0, 1)),
                   factor(tm[regsample], levels = c(0, 1)))
      stop("In the differences-in-differences regression for outcome variable [",
           outcome, "] there were not enough observations in each combination of ",
           "treatment [", treatment, "] and time [", time, "]; each needs at least ",
           "two. Observations by treatment (rows) and time (columns): ",
           paste0("(", rep(c(0, 1), 2), ",", rep(c(0, 1), each = 2), ")=",
                  as.vector(tab), collapse = " "), ".", call. = FALSE)
    }
  }
  invisible(TRUE)
}

#' Stata's testonerow: the numbers of observations (and clusters) must be the
#' same for all outcomes
#' @noRd
ieddtab_test_onerow <- function(res, varlist, cluster) {
  ncols <- c("2D_N", "1DC_N", "1DT_N", "C0_N", "T0_N")
  if (cluster) ncols <- c(ncols, "2D_clus", "1DC_clus", "1DT_clus", "C0_clus", "T0_clus")
  colstr <- c("2D" = "2nd difference regression",
              "1DC" = "1st difference regression in control group",
              "1DT" = "1st difference regression in treatment group",
              "C0" = "mean of control group in time = 0",
              "T0" = "mean of treatment group in time = 0")
  for (cn in ncols) {
    vals <- res[, cn]
    for (r in seq_along(vals)[-1L]) {
      if (!identical(unname(vals[r]), unname(vals[1L]))) {
        stat <- if (grepl("_N$", cn)) "observations" else "clusters"
        stop("There are different numbers of ", stat, " in the variables ",
             varlist[1L], " and ", varlist[r], " in the ",
             colstr[[sub("_.*$", "", cn)]], ". The number of ", stat,
             " for each statistic must be the same in all variables for `onerow` ",
             "to be valid. Either remove `onerow` or investigate why the number ",
             "differs across variables.", call. = FALSE)
      }
    }
  }
  invisible(TRUE)
}

# ---- output writers ----------------------------------------------------------

#' One formatted statistic, as Stata's windowdiformat and texdiformat
#' prepare it before the padding
#' @noRd
ieddtab_stat <- function(spec, row, stat, tex = FALSE) {
  v <- spec$res[row, stat]
  if (grepl("_N$|_clus$", stat)) {
    s <- stata_format(v, "%9.0f")
  } else {
    s <- ieddtab_format(v, spec$format)
  }
  s <- sub("^ +", "", s)
  if (stat %in% c("2D", "1DT", "1DC")) {
    n <- spec$res[row, paste0(stat, "_stars")]
    s <- paste0(s, c("    ", "*   ", "**  ", "*** ")[n + 1L])
  }
  if (grepl("_err$", stat)) s <- paste0("(", s, ")")
  if (tex && grepl("_clus$", stat)) s <- paste0("{[}", s, "]")
  s
}

#' The table shown in the Stata Results window (SMCL rendered as text)
#' @noRd
ieddtab_window <- function(spec) {
  dup <- function(n) strrep(" ", max(0, n))
  hl <- function(n) strrep("-", n)
  col <- function(s, n) if (nchar(s) < n - 1L) paste0(s, dup(n - 1L - nchar(s))) else s

  L <- max(spec$labmaxlen, 8L)
  first_hhline <- 2L + L
  first_col <- 4L + L
  bsln_width <- 12L
  diff_width <- 16L
  dd_width <- 17L
  ctrl_hline <- bsln_width + 1L + diff_width
  bsln_c_col <- first_col + bsln_width + 1L
  diff_c_col <- bsln_c_col + diff_width + 1L
  bsln_t_col <- diff_c_col + bsln_width + 1L
  diff_t_col <- bsln_t_col + diff_width + 1L
  didi_col <- diff_t_col + dd_width + 1L
  errhide <- spec$errortype == "errhide"
  errlabel <- if (spec$errortype == "sd") "SD" else "SE"

  title_row <- function(a, b) {
    s <- col("|", first_col)
    s <- col(paste0(s, "|", dup(3), a), bsln_c_col)
    s <- col(paste0(s, "|", dup(4), b), diff_c_col)
    s <- col(paste0(s, "|", dup(3), a), bsln_t_col)
    s <- col(paste0(s, "|", dup(4), b), diff_t_col)
    s <- col(paste0(s, "|", dup(4), b), didi_col)
    paste0(s, "|")
  }

  out <- c(
    paste0("+", hl(first_hhline), "-", hl(ctrl_hline), "-", hl(ctrl_hline), "-",
           hl(17), "+"),
    paste0(col("|", first_col), "|", dup(11), "Control", dup(11), "|", dup(10),
           "Treatment", dup(10), "|  Difference-in  |"),
    paste0(col("|", first_col), "|  Baseline  |   Difference   |  Baseline  |",
           "   Difference   |   -difference   |"),
    title_row(" Mean", " Coef."))
  if (!errhide) out <- c(out, title_row(paste0("(", errlabel, ")"), paste0("(", errlabel, ")")))
  if (spec$cluster) out <- c(out, title_row("Clusters", "Clusters"))
  last <- title_row(" N", " N")
  last <- paste0("| ", col("Variable", first_col - 2L), substr(last, first_col, nchar(last)))
  out <- c(out, last,
           paste0("|", hl(first_hhline), "+", hl(bsln_width), "+", hl(diff_width), "+",
                  hl(bsln_width), "+", hl(diff_width), "+", hl(17), "|"))

  # Value with padding: spaces before, the value, a suffix and the border
  cell <- function(r, stat) {
    s <- ieddtab_stat(spec, r, stat)
    grp <- substr(stat, 1L, 2L)
    cw <- if (grp %in% c("C0", "T0")) bsln_width else if (grp == "1D") diff_width else dd_width
    suffix <- if (stat %in% c("C0_mean", "T0_mean", "C0_N", "T0_N", "C0_clus", "T0_clus")) {
      2L
    } else if (stat %in% c("C0_err", "T0_err")) {
      1L
    } else if (stat %in% c("1DT", "1DC", "2D")) {
      0L
    } else if (stat %in% c("1DT_err", "1DC_err", "2D_err")) {
      3L
    } else {
      4L
    }
    paste0(dup(cw - nchar(s) - suffix), s, dup(suffix), "|")
  }
  line <- function(r, stats, label = "") {
    paste0(col(paste0("|", if (nzchar(label)) paste0(" ", label) else ""), first_col),
           "|", paste(vapply(stats, function(st) cell(r, st), character(1)), collapse = ""))
  }
  for (r in seq_along(spec$labels)) {
    out <- c(out, line(r, c("C0_mean", "1DC", "T0_mean", "1DT", "2D"), spec$labels[r]))
    if (!errhide) out <- c(out, line(r, c("C0_err", "1DC_err", "T0_err", "1DT_err", "2D_err")))
    if (spec$cluster) out <- c(out, line(r, c("C0_clus", "1DC_clus", "T0_clus", "1DT_clus", "2D_clus")))
    out <- c(out, line(r, c("C0_N", "1DC_N", "T0_N", "1DT_N", "2D_N")))
  }
  c(out, paste0("+", hl(first_hhline), "-", hl(bsln_width), "-", hl(diff_width), "-",
                hl(bsln_width), "-", hl(diff_width), "-", hl(17), "+"))
}

#' The LaTeX file, line by line, as Stata's outputtex writes it
#' @noRd
ieddtab_tex <- function(spec, texdocument, texcaption, texlabel, texnotewidth,
                        texvspace, nonumbers) {
  one <- spec$onerow
  errhide <- spec$errortype == "errhide"
  esc <- function(x) {
    x <- gsub("&", "\\&", x, fixed = TRUE)
    x <- gsub("%", "\\%", x, fixed = TRUE)
    gsub("_", "\\_", x, fixed = TRUE)
  }

  out <- c("%%% Table created in R by ieddtab() of the ietoolkit package",
           "%%% (port of the Stata command ieddtab, https://github.com/worldbank/ietoolkit)",
           "")
  if (texdocument) {
    out <- c(out, "\\documentclass{article}", "", "% ----- Preamble ",
             "\\usepackage[utf8]{inputenc}", "\\usepackage{adjustbox}",
             "% ----- End of preamble ", "", " \\begin{document}", "",
             "\\begin{table}[!htbp]", "\\centering")
    if (!is.null(texcaption) && nzchar(texcaption)) {
      cap <- gsub("%", "\\%", texcaption, fixed = TRUE)
      cap <- gsub("_", "\\_", cap, fixed = TRUE)
      cap <- gsub("&", "\\&", cap, fixed = TRUE)
      out <- c(out, paste0("\\caption{", cap, "}"))
    }
    if (!is.null(texlabel) && nzchar(texlabel)) out <- c(out, paste0("\\label{", texlabel, "}"))
    out <- c(out, "\\begin{adjustbox}{max width=\\textwidth}")
  }

  # Header
  if (one || errhide) {
    toprow <- 2L; bottomrow <- 1L; colstring <- "lccccc"; ncol <- ""
  } else {
    toprow <- 4L; bottomrow <- 2L; colstring <- "lcccccccccc"; ncol <- "& N "
    if (spec$cluster) ncol <- paste0(ncol, "/{[}Clusters]")
  }
  colnorow <- ""
  if (!nonumbers) {
    colnorow <- paste0(paste0("& (", seq_len(nchar(colstring) - 1L), ")", collapse = " "),
                       " \\\\")
  }
  et <- switch(spec$errortype, errhide = if (one) "" else "/N", se = "/(SE)", sd = "/(SD)")
  mc <- function(n, x) paste0("\\multicolumn{", n, "}{c}{", x, "}")
  out <- c(out,
    paste0("\\begin{tabular}{@{\\extracolsep{5pt}}", colstring, "}"),
    "\\hline \\hline \\\\[-1.8ex]",
    paste0("& ", mc(toprow, "Control"), " & ", mc(toprow, "Treatment"), "  & ",
           mc(bottomrow, "Difference-in-differences"), " \\\\"),
    paste0("& ", mc(bottomrow, "Baseline"), " & ", mc(bottomrow, "Difference"), " & ",
           mc(bottomrow, "Baseline"), " & ", mc(bottomrow, "Difference"), " & ",
           mc(bottomrow, ""), " \\\\"),
    paste0("Variable ", ncol, " & Mean", et, " ", ncol, " & Coef", et, " ", ncol,
           " & Mean", et, " ", ncol, " & Coef", et, " ", ncol, " & Coef", et, " \\\\"),
    paste0(colnorow, " \\hline"))

  # One line per outcome. Stata builds the line by wrapping it in blanks at
  # every column, which leaves the leading and doubled blanks reproduced here.
  labels <- esc(spec$labels)
  for (r in seq_along(labels)) {
    varline <- labels[r]
    for (cl in c("C0", "1DC", "T0", "1DT", "2D")) {
      coef <- if (cl %in% c("C0", "T0")) paste0(cl, "_mean") else cl
      n <- ieddtab_stat(spec, r, paste0(cl, "_N"), tex = TRUE)
      obs <- ""
      if (!one && !spec$cluster) {
        obs <- paste0(" & ", n)
      } else if (!one && spec$cluster) {
        obs <- paste0(" & \\begin{tabular}[t]{@{}c@{}} ", n, "  \\\\ ",
                      ieddtab_stat(spec, r, paste0(cl, "_clus"), tex = TRUE),
                      "  \\end{tabular}")
      }
      cf <- ieddtab_trim(ieddtab_stat(spec, r, coef, tex = TRUE))
      coefs <- if (errhide) paste0("& ", cf) else
        paste0("& \\begin{tabular}[t]{@{}c@{}} ", cf, " \\\\ ",
               ieddtab_stat(spec, r, paste0(cl, "_err"), tex = TRUE), " \\end{tabular}")
      varline <- paste0(" ", varline, " ", obs, " ", coefs, " ")
    }
    varline <- paste0(" ", varline, "   \\rule{0pt}{", texvspace, "}\\\\")
    out <- c(out, varline)
  }

  if (one) {
    ns <- vapply(c("C0_N", "1DC_N", "T0_N", "1DT_N", "2D_N"),
                 function(s) ieddtab_stat(spec, 1L, s), character(1))
    out <- c(out, paste0("N & ", paste(ns, collapse = " & "), " \\\\"))
    if (spec$cluster) {
      cs <- vapply(c("C0_clus", "1DC_clus", "T0_clus", "1DT_clus", "2D_clus"),
                   function(s) ieddtab_stat(spec, 1L, s), character(1))
      out <- c(out, paste0("Clusters & ", paste(cs, collapse = " & "), " \\\\"))
    }
  }

  # Footer
  countcols <- if (one || errhide) 6L else 11L
  out <- c(out, "\\hline \\hline \\\\[-1.8ex]")
  if (spec$note != "nonote") {
    nw <- if (is.null(texnotewidth)) "1" else ieddtab_numstr(texnotewidth)
    out <- c(out,
             paste0("%%% This is the note. If it does not have the correct margins, use ",
                    "texnotewidth() option or change the number before '\\textwidth' in ",
                    "line below to fit it to table size."),
             paste0("\\multicolumn{", countcols, "}{@{} p{", nw, "\\textwidth}}"),
             paste0("{\\textit{Notes}: ", esc(spec$note), "}"))
  }
  out <- c(out, "\\end{tabular}")
  if (texdocument) out <- c(out, "\\end{adjustbox}", "\\end{table}", "", "\\end{document}")
  out
}
