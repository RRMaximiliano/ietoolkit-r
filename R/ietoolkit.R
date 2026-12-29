#' Version of the ietoolkit package
#'
#' `ietoolkit()` is the R counterpart of the Stata command `ietoolkit`. It
#' prints and returns the version of this R package together with the
#' version of the Stata package `ietoolkit` that the R functions port. The
#' lists of Stata versions and `.dta` versions that the Stata commands accept
#' are returned as well, because [iesave()] uses them to validate its
#' `version` argument.
#'
#' @return Invisibly, a list with
#'   * `version`: version of this R package, as a character string;
#'   * `stata_version`: version of the Stata ietoolkit package that is ported
#'     (Stata's `r(version)`), as a number;
#'   * `stata_versiondate`: release date of that Stata version (Stata's
#'     `r(versiondate)`);
#'   * `stata_target_versions`: the Stata versions accepted by `iesave` and
#'     `ieboilstart` (Stata's `r(stata_target_versions)`);
#'   * `dta_target_versions`: the `.dta` versions `iesave` can save in
#'     (Stata's `r(dta_target_versions)`).
#' @export
#' @examples
#' v <- ietoolkit()
#' v$stata_version
ietoolkit <- function() {
  out <- list(
    version = ietk_r_version(),
    stata_version = 7.5,
    stata_versiondate = "20260331",
    stata_target_versions = ietk_stata_target_versions,
    dta_target_versions = ietk_dta_target_versions
  )
  message("This version of the ietoolkit R package is version ", out$version, ".")
  message("It ports version ", out$stata_version, " of the Stata package ietoolkit, ",
          "released on ", out$stata_versiondate, ".")
  invisible(out)
}

# Stata versions the Stata commands accept (ietoolkit 7.5, r(stata_target_versions))
ietk_stata_target_versions <- c(
  "12", "12.0", "12.1", "13", "13.0", "13.1", "14", "14.0", "14.1", "14.2",
  "15", "15.0", "15.1", "16.0", "16.1", "17.0", "18.0", "18.1", "18.2", "18.3",
  "18.4", "18.5", "19.0", "19.1", "19.2", "19.3", "19.4", "19.5"
)

# .dta versions iesave saves in (r(dta_target_versions))
ietk_dta_target_versions <- c("12", "13", "14")

ietk_r_version <- function() {
  v <- tryCatch(as.character(utils::packageVersion("ietoolkit")),
                error = function(e) NA_character_)
  if (is.na(v)) "unknown" else v
}

#' Signal an error that carries the Stata return code
#'
#' The condition has class `ietoolkit_error` and a field `rc` holding the
#' return code the Stata command uses for the same error, so tests can check
#' that R fails exactly where Stata fails.
#' @noRd
ietk_error <- function(..., rc = 198L) {
  msg <- paste0(...)
  cond <- structure(class = c("ietoolkit_error", "error", "condition"),
                    list(message = msg, call = NULL, rc = as.integer(rc)))
  stop(cond)
}
