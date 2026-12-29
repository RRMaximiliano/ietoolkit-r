#' Harmonise R settings at the top of a master script
#'
#' `ieboilstart()` is the R counterpart of the Stata command `ieboilstart`.
#' Placed at the top of a project's master script, it reduces the risk that
#' the same code gives different results on different computers or in
#' different versions of R. It checks the running R version against
#' `versionnumber`, sets the random number generator to the one used by that
#' version of R, sets options that change results or output files to fixed
#' values, and optionally sets the project's package library. It reports what
#' it changed and returns the settings, including a function that restores
#' the previous state.
#'
#' @section Version control:
#' Stata's `version` command makes Stata behave as an older version. R has
#' no such command, so `ieboilstart()` does what R allows:
#' * It checks that `versionnumber` is a valid R version between 3.6.0 and
#'   the running version. The running version may not be older than
#'   `versionnumber`, because the project code may use features added since.
#'   Versions before 3.6.0 are not allowed because they used a biased
#'   sampling method (`sample.kind = "Rounding"`).
#' * It calls `RNGversion(versionnumber)`, which sets the random number
#'   generator (`RNGkind()`) to the one of that R version, so that
#'   `set.seed()` followed by `sample()`, `runif()` or `rnorm()` gives the
#'   same numbers whichever R version runs the code. This is the purpose of
#'   `version` in Stata's randomisation.
#'
#' Unlike Stata, R lets a function change these settings for the rest of the
#' session, so the user does not need to run `r(version)` after the command.
#' The returned element `version` is the call `RNGversion("x.y.z")`: running
#' `eval(res$version)` applies it again. Setting the generator
#' re-initialises the random number stream, so `set.seed()` must be called
#' after `ieboilstart()`, not before it.
#'
#' @section Stata settings and their R counterparts:
#' \tabular{lll}{
#'   \strong{Stata setting} \tab \strong{R counterpart} \tab \strong{Reason} \cr
#'   `version` \tab `RNGversion(versionnumber)` and the version check \tab
#'     Reproducible random numbers across versions. \cr
#'   `set varabbrev off` \tab `options(warnPartialMatchDollar = TRUE,
#'     warnPartialMatchAttr = TRUE)` \tab Warn when `x$ab` or `attr(x, "ab")`
#'     silently matches a longer name, as an abbreviated variable name does
#'     in Stata. \cr
#'   `adopath(path, strict)` \tab `.libPaths(adopath)` \tab Use only the
#'     project's package library (and R's base library). \cr
#'   `adopath(path, nostrict)` \tab `.libPaths(c(adopath, .libPaths()))` \tab
#'     The project library comes first. \cr
#'   `set more off` \tab `options(warn = 1)` \tab R never pauses output;
#'     as a setting of the code flow, warnings are printed when they occur. \cr
#'   `pause on` \tab no R counterpart \tab `browser()` is always available. \cr
#'   `set type float` \tab no R counterpart \tab R stores all non-integer
#'     numbers as doubles. \cr
#'   `set maxvar`, `set matsize` \tab no R counterpart \tab R has no limit on
#'     the number of variables or on matrix size. \cr
#'   `set niceness`, `min_memory`, `max_memory`, `segmentsize` \tab no R
#'     counterpart \tab R's memory is managed by the operating system. \cr
#'   `clear all` \tab not applied \tab A function should not delete the
#'     user's objects; run the master script in a new R session instead
#'     (for example with `Rscript`). \cr
#'   `, permanently` \tab not applied \tab Settings last for the session; R's
#'     counterpart of a permanent setting is the user's `.Rprofile`, which a
#'     package should not edit. \cr
#' }
#'
#' @section Options set by ieboilstart:
#' A user's `.Rprofile` can change these options, and each of them changes
#' results, output files or where problems are reported. `ieboilstart()` sets
#' them to R's defaults, except `warn`:
#' * `warn = 1`: print warnings as they occur, so that a log shows each
#'   warning next to the line that caused it (R's default, 0, prints them
#'   at the end of the top-level call). This is the counterpart of
#'   `set more off`: a setting of the code flow.
#' * `contrasts = c(unordered = "contr.treatment", ordered = "contr.poly")`
#'   and `na.action = "na.omit"`: the coding of factors and the handling of
#'   missing values in model formulas, which change regression estimates.
#' * `digits = 7`, `scipen = 0` and `OutDec = "."`: the number of
#'   significant digits, the choice between fixed and scientific notation,
#'   and the decimal mark in printed and `format()`ted numbers, which change
#'   numbers written to output files.
#' * `warnPartialMatchDollar = TRUE` and `warnPartialMatchAttr = TRUE`: see
#'   the table above.
#'
#' `stringsAsFactors` is not set: since R 4.0.0, `data.frame()` and
#' `read.table()` default to `stringsAsFactors = FALSE`, and setting the
#' option is deprecated.
#'
#' @param versionnumber The R version the project uses, as a string such as
#'   `"4.3"` or `"4.3.2"`. A number such as `4.3` is accepted, but a string
#'   is safer (the number `4.10` would be read as `"4.1"`).
#' @param adopath Optional path to the project's package library, the
#'   counterpart of Stata's project ado-folder. The folder must exist.
#' @param strict Required when `adopath` is used. `TRUE` (Stata's `strict`)
#'   makes the project library the only library apart from R's base
#'   library, so that only packages installed in it can be loaded, and
#'   [install.packages()] installs there. `FALSE` (Stata's `nostrict`) puts
#'   the project library first and keeps the other libraries. Packages that
#'   are already loaded stay loaded.
#' @param quietly Suppress the list of settings and the disclaimer.
#' @param veryquietly Suppress all output.
#'
#' @return Invisibly, a list of class `ieboilstart` with
#'   * `version`: the call `RNGversion("versionnumber")`, the counterpart of
#'     Stata's `r(version)`;
#'   * `versionnumber` and `r_version`: the requested and the running R
#'     version;
#'   * `settings`: a data frame with each setting, its new value and its
#'     previous value;
#'   * `restore`: a function that restores the random number generator, its
#'     state, the options and the library paths to their values before the
#'     call.
#' @export
#' @examples
#' res <- ieboilstart("4.1")
#' res$settings
#' set.seed(20261228)
#' runif(2)
#' res$restore()
ieboilstart <- function(versionnumber, adopath = NULL, strict = NULL,
                        quietly = FALSE, veryquietly = FALSE) {
  if (missing(versionnumber)) {
    ietk_error("The argument `versionnumber` is required.", rc = 198)
  }

  # ---- version check ----------------------------------------------------------
  vstr <- ieboilstart_version_string(versionnumber)
  running <- getRversion()
  min_v <- "3.6.0"
  if (is.na(vstr) || package_version(vstr) < min_v || package_version(vstr) > running) {
    ietk_error("The R version number provided in `versionnumber = ", versionnumber,
               "` is not valid or not allowed. The versions allowed are R versions ",
               "from ", min_v, " to the running version, ", running, ", written as ",
               "\"major.minor\" or \"major.minor.patch\".", rc = 198)
  }

  # ---- library path (Stata's adopath) -----------------------------------------
  new_lib <- NULL
  if (!is.null(adopath)) {
    if (!is.character(adopath) || length(adopath) != 1L) {
      ietk_error("`adopath` must be the path of one folder.", rc = 198)
    }
    if (is.null(strict) || !is.logical(strict) || length(strict) != 1L || is.na(strict)) {
      ietk_error("The argument `adopath = \"", adopath, "\"` requires `strict = TRUE` ",
                 "or `strict = FALSE` (Stata's sub-options strict and nostrict).",
                 rc = 198)
    }
    if (!dir.exists(adopath)) {
      ietk_error("The folder path [", adopath, "] in `adopath` does not exist.", rc = 198)
    }
    new_lib <- normalizePath(adopath, winslash = "/")
  }

  # ---- save the current state ---------------------------------------------------
  genv <- globalenv()
  had_seed <- exists(".Random.seed", envir = genv, inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = genv, inherits = FALSE) else NULL
  old_kind <- RNGkind()
  opts <- list(
    warn = 1,
    warnPartialMatchDollar = TRUE,
    warnPartialMatchAttr = TRUE,
    contrasts = c(unordered = "contr.treatment", ordered = "contr.poly"),
    na.action = "na.omit",
    digits = 7,
    scipen = 0,
    OutDec = "."
  )
  old_opts <- options(opts)
  old_lib <- .libPaths()

  # ---- apply ------------------------------------------------------------------------
  suppressWarnings(RNGversion(vstr))
  new_kind <- RNGkind()
  if (!is.null(new_lib)) {
    if (isTRUE(strict)) {
      if ("include.site" %in% names(formals(.libPaths))) {
        .libPaths(new_lib, include.site = FALSE)
      } else {
        .libPaths(new_lib)
      }
    } else {
      .libPaths(unique(c(new_lib, old_lib)))
    }
  }

  restore <- function() {
    suppressWarnings(do.call(RNGkind, as.list(unname(old_kind))))
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = genv)
    } else if (exists(".Random.seed", envir = genv, inherits = FALSE)) {
      rm(".Random.seed", envir = genv)
    }
    options(old_opts)
    if (!identical(.libPaths(), old_lib)) {
      if ("include.site" %in% names(formals(.libPaths))) {
        .libPaths(old_lib, include.site = FALSE)
      } else {
        .libPaths(old_lib)
      }
    }
    invisible(NULL)
  }

  # ---- report what was set ----------------------------------------------------------
  show <- function(x) {
    if (is.numeric(x) && length(x) == 1L) return(format(x))
    paste(deparse(x, width.cutoff = 500L), collapse = " ")
  }
  settings <- data.frame(
    setting = c("RNGkind", names(opts)),
    value = c(paste(new_kind, collapse = ", "), vapply(opts, show, character(1))),
    previous = c(paste(old_kind, collapse = ", "),
                 vapply(names(opts), function(n) show(old_opts[[n]]), character(1))),
    stringsAsFactors = FALSE, row.names = NULL
  )
  if (!is.null(new_lib)) {
    settings <- rbind(settings, data.frame(
      setting = ".libPaths", value = paste(.libPaths(), collapse = "; "),
      previous = paste(old_lib, collapse = "; "), stringsAsFactors = FALSE))
  }

  if (!isTRUE(veryquietly)) {
    if (!isTRUE(quietly)) {
      message("DISCLAIMER: Due to how settings work in R, this function can only ",
              "attempt to harmonise settings as much as possible across users. No ",
              "guarantee can be given that all code will behave identically unless ",
              "the same version of R is used, with the same versions of all packages.")
      message("")
      message("Settings set by ieboilstart():")
      message("  RNGversion(\"", vstr, "\")  # RNGkind: ", settings$value[1])
      for (i in seq_along(opts)) {
        message("  options(", names(opts)[i], " = ", settings$value[i + 1L], ")")
      }
      if (!is.null(new_lib)) {
        if (isTRUE(strict)) {
          message("\nLIBRARY: The package library was set to [", new_lib, "]. All ",
                  "other libraries except R's base library were removed for this ",
                  "session, so only packages installed there can be loaded. ",
                  "Packages that were already loaded stay loaded.")
        } else {
          message("\nLIBRARY: [", new_lib, "] was added as the first package ",
                  "library. All other libraries remain available.")
        }
      }
      message("")
    }
    message("IMPORTANT: ieboilstart() re-initialised the random number generator. ",
            "Call set.seed() after ieboilstart(), not before it. Use the function ",
            "returned in $restore to undo all settings.")
  }

  invisible(structure(list(
    version = call("RNGversion", vstr),
    versionnumber = vstr,
    r_version = as.character(running),
    settings = settings,
    restore = restore
  ), class = "ieboilstart"))
}

#' The version number as a string "major.minor" or "major.minor.patch", or NA if malformed
#' @noRd
ieboilstart_version_string <- function(x) {
  if (length(x) != 1L || is.na(x)) return(NA_character_)
  s <- if (is.numeric(x)) format(x, digits = 15) else trimws(as.character(x))
  if (!grepl("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", s)) return(NA_character_)
  s
}

#' @export
print.ieboilstart <- function(x, ...) {
  cat("ieboilstart(): R ", x$r_version, " running with ", deparse(x$version), "\n\n",
      sep = "")
  print(x$settings, row.names = FALSE)
  cat("\nUse $restore() to restore the previous settings.\n")
  invisible(x)
}
