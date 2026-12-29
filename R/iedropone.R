#' Drop observations with a check on how many are dropped
#'
#' `iedropone()` is the R port of the Stata command `iedropone`. It drops the
#' rows of `data` that satisfy `condition`, but only after checking that
#' exactly `numobs` rows satisfy it. If more or fewer rows match, the
#' function stops with an error and nothing is dropped. This protects a
#' cleaning script against silently dropping a different set of
#' observations after the raw data change.
#'
#' With `mvar` and `mval`, the check is done separately for each value in
#' `mval`: for each value `v`, exactly `numobs` rows must satisfy
#' `condition & mvar == v`. All values are checked before any row is
#' dropped, as in Stata.
#'
#' @section Missing values:
#' Stata treats a missing numeric value as larger than any number, so
#' `iedropone if age > 80` also matches observations with a missing `age`.
#' In R a comparison with `NA` is `NA`, and `iedropone()` does not drop rows
#' where `condition` is `NA`, as [base::subset()] does. To reproduce the
#' Stata selection, add the missing values explicitly:
#' `age > 80 | is.na(age)`.
#'
#' @param data A data frame.
#' @param condition A logical expression evaluated in `data`, the equivalent
#'   of Stata's `if` condition. It may be omitted when `mvar` and `mval` are
#'   used.
#' @param numobs The number of rows that must match the condition (for each
#'   value in `mval`). Default 1.
#' @param mvar Name of a variable for which several values are dropped. Must
#'   be used together with `mval`.
#' @param mval Vector of values of `mvar` to drop. Values that contain spaces
#'   need no special quoting, unlike in Stata.
#' @param zerook Allow that no row matches the condition. A count that is
#'   positive but different from `numobs` is still an error.
#'
#' @return `data` without the dropped rows. Column attributes such as
#'   variable and value labels are kept. The number of rows dropped is
#'   reported in a message.
#' @export
#' @examples
#' d <- iedropone(ie_sample, hhid == 17)
#' nrow(d)
#'
#' # Exactly 10 households live in village 3
#' d <- iedropone(ie_sample, village == 3, numobs = 10)
#'
#' # One household per value of hhid, all within district 2
#' d <- iedropone(ie_sample, district == 2, mvar = "hhid", mval = c(101, 105, 110))
#'
#' # An error: ten households, not one, live in village 3
#' try(iedropone(ie_sample, village == 3))
iedropone <- function(data, condition, numobs = 1, mvar = NULL, mval = NULL,
                      zerook = FALSE) {
  stopifnot(is.data.frame(data))
  if_used <- !missing(condition)
  cond_expr <- if (if_used) substitute(condition) else NULL

  # ---- input tests (Stata error 197 for the option combinations) ----------
  if (!is.null(mvar) && is.null(mval)) {
    ietk_error("The argument `mval` is required when using the argument `mvar`.", rc = 197)
  }
  if (is.null(mvar) && !is.null(mval)) {
    ietk_error("The argument `mvar` is required when using the argument `mval`.", rc = 197)
  }
  multi <- !is.null(mvar) && !is.null(mval)
  if (!if_used && !multi) {
    ietk_error("A `condition` is required when `mvar` and `mval` are not used.", rc = 197)
  }
  if (!is.numeric(numobs) || length(numobs) != 1L || is.na(numobs)) {
    ietk_error("`numobs` must be a single positive integer.", rc = 126)
  }
  if (numobs != round(numobs)) {
    ietk_error("`numobs` must be a single positive integer; ", numobs,
               " is not an integer.", rc = 126)
  }
  if (numobs <= 0) {
    ietk_error("`numobs` must be a single positive integer; ", numobs,
               " is not positive.", rc = 125)
  }
  if (multi) {
    if (!is.character(mvar) || length(mvar) != 1L) {
      ietk_error("`mvar` must be the name of one variable.", rc = 198)
    }
    if (!mvar %in% names(data)) {
      ietk_error("Variable not found in data for mvar: ", mvar, ".", rc = 111)
    }
  }

  # ---- the base condition -------------------------------------------------
  n <- nrow(data)
  if (if_used) {
    base <- eval(cond_expr, data, parent.frame())
    if (!is.logical(base) || length(base) != n) {
      ietk_error("`condition` must evaluate to a logical vector with one value ",
                 "per row.", rc = 198)
    }
    base[is.na(base)] <- FALSE
    cond_txt <- paste(deparse(cond_expr, width.cutoff = 500L), collapse = " ")
  } else {
    base <- rep(TRUE, n)
    cond_txt <- NULL
  }

  # ---- the conditions to test: one, or one per value in mval --------------
  if (!multi) {
    tests <- list(list(match = base, txt = cond_txt))
  } else {
    x <- data[[mvar]]
    is_str <- is.character(x) || is.factor(x)
    if (is_str) {
      xv <- as.character(x)
      vals <- as.character(mval)
    } else {
      vals <- suppressWarnings(as.numeric(mval))
      if (anyNA(vals) && !all(is.na(mval))) {
        bad <- mval[is.na(vals) & !is.na(mval)]
        ietk_error("The variable in `mvar` (", mvar, ") is numeric, but `mval` ",
                   "contains the non-numeric value(s): ",
                   paste(bad, collapse = ", "), ".", rc = 111)
      }
      xv <- as.numeric(x)
    }
    tests <- lapply(seq_along(vals), function(i) {
      v <- vals[i]
      # mval(.) in Stata matches missing values
      m <- if (is.na(v)) is.na(xv) else !is.na(xv) & xv == v
      v_txt <- if (is_str) paste0("\"", v, "\"") else format(v, digits = 15)
      txt <- paste0(mvar, " == ", v_txt)
      if (!is.null(cond_txt)) txt <- paste0(cond_txt, " & ", txt)
      list(match = base & m, txt = txt)
    })
  }

  # ---- check every condition before dropping anything ---------------------
  n_dropped <- 0
  for (t in tests) {
    n_dropped <- n_dropped + iedropone_test_match(sum(t$match), numobs, zerook, t$txt)
  }

  # ---- drop ---------------------------------------------------------------
  drop <- Reduce(`|`, lapply(tests, `[[`, "match"))
  if (n_dropped == 1) {
    message(n_dropped, " observation was dropped")
  } else {
    message(n_dropped, " observations were dropped")
  }
  subset_rows(data, !drop)
}

#' Test that the number of matching rows is allowed (Stata's
#' iedropone_test_match); returns the number of rows to drop.
#' @noRd
iedropone_test_match <- function(count, nobs, zero, txt) {
  if (count == 0 && !isTRUE(zero)) {
    ietk_error("No observation matches the drop condition \"", txt, "\". Consider ",
               "using `zerook = TRUE` to suppress this error. No observations dropped.",
               rc = 2000)
  }
  if (count == 0) return(0)
  if (count < nobs) {
    ietk_error("There are less than exactly ", nobs, " observations that match ",
               "the drop condition \"", txt, "\". No observations dropped.", rc = 910)
  }
  if (count > nobs) {
    ietk_error("There are more than exactly ", nobs,
               if (nobs == 1) " observation" else " observations",
               " that match the drop condition \"", txt, "\". No observations dropped.",
               rc = 912)
  }
  count
}
