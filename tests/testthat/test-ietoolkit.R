# ietoolkit() returns the version of the Stata package it ports; these values
# must equal Stata's r() of `ietoolkit` (inst/validation/do/ieboilstart.do).

test_that("ietoolkit returns the Stata version information of ietoolkit 7.5", {
  ref <- utils::read.csv(stata_ref("ieboilstart_ietoolkit.csv"), colClasses = "character")
  ref <- stats::setNames(ref$value, ref$name)
  res <- suppressMessages(ietoolkit())
  expect_identical(res$stata_version, as.numeric(ref[["version"]]))
  expect_identical(res$stata_versiondate, ref[["versiondate"]])
  expect_identical(res$stata_target_versions,
                   strsplit(ref[["stata_target_versions"]], " ")[[1]])
  expect_identical(res$dta_target_versions,
                   strsplit(ref[["dta_target_versions"]], " ")[[1]])
})

test_that("ietoolkit returns and prints the R package version", {
  expect_message(res <- ietoolkit(), "version")
  expect_identical(res$version, as.character(utils::packageVersion("ietoolkit")))
})
