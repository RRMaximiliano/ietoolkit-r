# R has no counterpart of Stata's `version` command, so ieboilstart() is
# compared with Stata where the comparison is meaningful: the names of the
# returned values (Stata's r(version) is R's $version) and the error cases
# (inst/validation/do/ieboilstart.do). Every test restores the session state.

boil <- function(...) suppressMessages(ieboilstart(...))

test_that("ieboilstart returns the values Stata returns in r()", {
  ref <- utils::read.csv(stata_ref("ieboilstart_return.csv"), colClasses = "character")
  res <- boil("4.1")
  on.exit(res$restore(), add = TRUE)
  expect_true(all(unique(ref$name) %in% names(res)))
  # Stata returns the line to run ("version 15.1"); R returns the call to run
  expect_match(ref$value, "^version [0-9.]+$")
  expect_identical(res$version, quote(RNGversion("4.1")))
  expect_identical(res$versionnumber, "4.1")
  expect_identical(res$r_version, as.character(getRversion()))
})

test_that("ieboilstart fails where Stata fails, with the same return code", {
  ref <- utils::read.csv(stata_ref("ieboilstart_errors.csv"),
                         colClasses = c("character", "integer"))
  rc <- stats::setNames(ref$rc, ref$case)
  rc_of <- function(expr) {
    tryCatch({
      res <- suppressMessages(expr)
      res$restore()
      0L
    }, ietoolkit_error = function(e) e$rc)
  }
  td <- withr_tempdir()
  newer <- package_version(paste0(getRversion()$major + 1, ".0"))
  r_rc <- c(
    version_too_old = rc_of(ieboilstart("3.5.0")),
    version_not_listed = rc_of(ieboilstart("4")),
    version_malformed = rc_of(ieboilstart("abc")),
    version_too_new = rc_of(ieboilstart(as.character(newer))),
    adopath_no_suboption = rc_of(ieboilstart("4.1", adopath = td)),
    adopath_bad_suboption = rc_of(ieboilstart("4.1", adopath = td, strict = "sloppy")),
    adopath_no_folder = rc_of(ieboilstart("4.1", adopath = file.path(td, "no", "such"),
                                          strict = TRUE))
  )
  expect_identical(r_rc, rc[names(r_rc)])
  # Stata's memory options and deprecated options have no R counterpart
  no_r <- setdiff(names(rc), names(r_rc))
  expect_setequal(no_r, c("noclear_maxvar", "maxvar_too_low", "matsize_too_high",
                          "setmem_deprecated"))
  expect_error(ieboilstart("4.1", maxvar = 5000), "unused argument")
})

test_that("ieboilstart sets the random number generator of the requested version", {
  old_kind <- RNGkind()
  on.exit(suppressWarnings(do.call(RNGkind, as.list(old_kind))), add = TRUE)
  suppressWarnings(RNGkind("L'Ecuyer-CMRG", "Box-Muller", "Rounding"))
  res <- boil("4.1")
  expect_identical(RNGkind()[1:3], c("Mersenne-Twister", "Inversion", "Rejection"))
  set.seed(20261228)
  x <- sample(100, 5)
  res$restore()
  expect_identical(RNGkind()[1:3], c("L'Ecuyer-CMRG", "Box-Muller", "Rounding"))
  # The same draws as under R's default generator since R 3.6.0
  res <- boil("3.6.0")
  set.seed(20261228)
  expect_identical(sample(100, 5), x)
  res$restore()
  # eval(res$version) applies the setting again, as `r(version)' does in Stata
  res <- boil("4.1")
  suppressWarnings(RNGkind(sample.kind = "Rounding"))
  suppressWarnings(eval(res$version))
  expect_identical(RNGkind()[3], "Rejection")
  res$restore()
})

test_that("ieboilstart sets options and restores them", {
  old <- options(warn = 0, digits = 3, scipen = 5, OutDec = ",",
                 warnPartialMatchDollar = FALSE)
  on.exit(options(old), add = TRUE)
  had_seed <- exists(".Random.seed", envir = globalenv())
  seed <- if (had_seed) get(".Random.seed", envir = globalenv())
  res <- boil("4.1")
  expect_equal(getOption("warn"), 1)
  expect_equal(getOption("digits"), 7)
  expect_equal(getOption("scipen"), 0)
  expect_identical(getOption("OutDec"), ".")
  expect_true(getOption("warnPartialMatchDollar"))
  expect_true(getOption("warnPartialMatchAttr"))
  expect_identical(getOption("na.action"), "na.omit")
  expect_identical(res$settings$previous[res$settings$setting == "digits"], "3")
  res$restore()
  expect_equal(getOption("digits"), 3)
  expect_identical(getOption("OutDec"), ",")
  expect_identical(exists(".Random.seed", envir = globalenv()), had_seed)
  if (had_seed) expect_identical(get(".Random.seed", envir = globalenv()), seed)
})

test_that("ieboilstart sets the package library in strict and nostrict mode", {
  td <- normalizePath(withr_tempdir(), winslash = "/")
  old <- .libPaths()
  on.exit(.libPaths(old), add = TRUE)
  res <- boil("4.1", adopath = td, strict = TRUE)
  expect_identical(.libPaths()[1], td)
  expect_true(all(.libPaths()[-1] %in% normalizePath(.Library, winslash = "/")))
  res$restore()
  expect_identical(.libPaths(), old)
  res <- boil("4.1", adopath = td, strict = FALSE)
  expect_identical(.libPaths(), unique(c(td, old)))
  res$restore()
  expect_identical(.libPaths(), old)
})

test_that("ieboilstart output follows quietly and veryquietly", {
  res <- NULL
  msgs <- testthat::capture_messages(res <- ieboilstart("4.1"))
  res$restore()
  expect_true(any(grepl("DISCLAIMER", msgs)))
  expect_true(any(grepl("IMPORTANT", msgs)))
  msgs <- testthat::capture_messages(res <- ieboilstart("4.1", quietly = TRUE))
  res$restore()
  expect_false(any(grepl("DISCLAIMER", msgs)))
  expect_true(any(grepl("IMPORTANT", msgs)))
  expect_silent(res <- ieboilstart("4.1", veryquietly = TRUE))
  res$restore()
})
