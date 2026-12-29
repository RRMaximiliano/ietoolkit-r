# Each case mirrors one call in inst/validation/do/iesave.do. Reports must be
# identical to Stata's line by line after iesave_normalize_report() replaces
# the fields that cannot match (program name, data signature, time and user
# of saving, value-label names, Stata's count of unlabelled levels, and the
# order of tied levels in "Top count").

# ie_sample plus the extra variables of add_edge_vars in iesave.do
edge_data <- function() {
  d <- sample_data()
  h <- as.vector(unclass(d$hhid))
  attributes(h) <- NULL
  d$survey_date <- as.Date("2024-01-01") + (h * 7) %% 120
  d$interview_time <- as.POSIXct("2024-01-01 08:00:00", tz = "UTC") + h * 5400
  d$half <- h / 2
  d$big <- structure(h * 1000, label = "Big number, scaled")
  d$edge_byte <- ifelse(h == 1, 100, ifelse(h == 2, -127, 0))
  d$edge_int <- ifelse(h == 1, 101, 0)
  d$edge_neg <- ifelse(h == 1, -128, 0)
  reg <- h %% 7
  reg[h %% 50 == 0] <- NA
  d$region <- structure(reg, label = "Region", labels = c(North = 0, South = 1, East = 2))
  d$note <- ifelse(h %% 3 == 0, "", paste("note", h %% 4))
  d$score <- (h * 13) %% 101 - 50
  d$allmiss <- NA_real_
  d$emptystr <- ""
  d
}

expect_same_report <- function(r_lines, ref) {
  s_lines <- readLines(stata_ref(ref), warn = FALSE)
  expect_identical(iesave_normalize_report(r_lines), iesave_normalize_report(s_lines))
}

# Release number in the header of a .dta file
dta_release <- function(path) {
  b <- readBin(path, "raw", 64L)
  if (b[1] == as.raw(0x3c)) {
    txt <- rawToChar(b[b != as.raw(0)])
    return(as.integer(sub("^.*<release>([0-9]+)</release>.*$", "\\1", txt)))
  }
  as.integer(b[1])
}

test_that("iesave markdown report matches Stata (basic)", {
  skip_if_not_installed("haven")
  td <- withr_tempdir()
  res <- suppressMessages(iesave(sample_data(), file.path(td, "basic.dta"), idvars = "hhid",
                                 version = 15, report_path = file.path(td, "basic.md")))
  expect_same_report(res$report, "iesave_basic.md")
  expect_identical(readLines(file.path(td, "basic.md")), res$report)
  # Only the fields that cannot match differ before normalisation
  s <- readLines(stata_ref("iesave_basic.md"))
  differ <- which(res$report != s)
  expect_true(all(grepl("^This report|Data signature|Last saved at|\\| treatment \\|",
                        res$report[differ])))
})

test_that("iesave CSV report in data order matches Stata", {
  skip_if_not_installed("haven")
  td <- withr_tempdir()
  res <- suppressMessages(iesave(sample_data(), file.path(td, "csv.dta"), idvars = "hhid",
                                 version = 13.1, report_path = file.path(td, "csv.csv"),
                                 noalpha = TRUE))
  expect_same_report(res$report, "iesave_csv.csv")
})

test_that("iesave edge-case reports match Stata (dates, labels, types, missing)", {
  skip_if_not_installed("haven")
  td <- withr_tempdir()
  for (ext in c("md", "csv")) {
    res <- suppressMessages(iesave(edge_data(), file.path(td, "edge.dta"),
                                   idvars = c("hhid", "district"), version = 14,
                                   replace = TRUE,
                                   report_path = file.path(td, paste0("edge.", ext))))
    expect_same_report(res$report, paste0("iesave_edge.", ext))
  }
})

slashes <- function(x) gsub("\\", "/", x, fixed = TRUE)

test_that("iesave default report path, csv option and replace follow Stata", {
  td <- withr_tempdir()
  f <- file.path(td, "d.rds")
  res <- suppressMessages(iesave(sample_data(), f, idvars = "hhid", report = TRUE))
  expect_identical(slashes(res$report_file), slashes(file.path(td, "d.md")))
  expect_true(file.exists(file.path(td, "d.md")))
  # replace also applies to the default report
  res <- suppressMessages(iesave(sample_data(), f, idvars = "hhid", replace = TRUE,
                                 csv = TRUE))
  expect_identical(slashes(res$report_file), slashes(file.path(td, "d.csv")))
  expect_identical(readLines(file.path(td, "d.csv"))[3], "Number of observations:,600")
  # Without replace, an existing report is an error even if the data file is new
  expect_error(suppressMessages(iesave(sample_data(), file.path(td, "d2.rds"),
                                       idvars = "hhid", report_path = file.path(td, "d.csv"))),
               "already exists")
  # The report may not overwrite a .csv data file
  expect_error(iesave(sample_data(), file.path(td, "d.csv"), idvars = "hhid", csv = TRUE,
                      replace = TRUE),
               "would overwrite the data file")
})

test_that("iesave returns the values Stata returns in r()", {
  td <- withr_tempdir()
  res <- suppressMessages(iesave(sample_data(), file.path(td, "r.rds"), idvars = "hhid"))
  ref <- utils::read.csv(stata_ref("iesave_return.csv"), colClasses = "character")
  ref <- stats::setNames(ref$value, ref$name)
  for (nm in c("idvars", "N", "numvars", "username", "computerid")) {
    expect_identical(res[[nm]], unname(ref[[nm]]), label = nm)
  }
  # Not comparable by design: Stata's checksum and Stata's version settings
  expect_match(res$datasig, "^600:15:[0-9a-f]{32}$")
  expect_match(res$versions, "^R.version:")
  expect_setequal(names(ref), intersect(names(ref), names(res)))
})

test_that("iesave saves in the .dta version Stata uses", {
  skip_if_not_installed("haven")
  ref <- utils::read.csv(stata_ref("iesave_dtaversion.csv"), colClasses = "character")
  td <- withr_tempdir()
  for (i in seq_len(nrow(ref))) {
    f <- file.path(td, "v.dta")
    suppressMessages(iesave(sample_data(), f, idvars = "hhid", version = ref$version[i],
                            replace = TRUE))
    expect_identical(dta_release(f), as.integer(ref$release[i]), label = ref$version[i])
  }
})

test_that("iesave fails exactly where Stata fails, with the same return code", {
  skip_if_not_installed("haven")
  ref <- utils::read.csv(stata_ref("iesave_errors.csv"), colClasses = c("character", "integer"))
  rc <- stats::setNames(ref$rc, ref$case)
  td <- withr_tempdir()
  d <- sample_data()
  f <- file.path(td, "err.dta")
  rc_of <- function(expr) {
    tryCatch({
      suppressMessages(expr)
      0L
    }, ietoolkit_error = function(e) e$rc)
  }
  d_dup <- d
  d_dup$hhid[2] <- 1L
  d_miss <- d
  d_miss$hhid[3] <- NA
  d_two <- d
  d_two$village[3] <- NA
  d_two$hhid[2] <- 1L
  suppressMessages(iesave(d, file.path(td, "exists.dta"), idvars = "hhid", version = 14))
  suppressMessages(iesave(d, file.path(td, "rep.dta"), idvars = "hhid", version = 14,
                          replace = TRUE, report_path = file.path(td, "rep.md")))
  r_rc <- c(
    dup_id = rc_of(iesave(d_dup, f, idvars = "hhid", version = 14, replace = TRUE)),
    missing_id = rc_of(iesave(d_miss, f, idvars = "hhid", version = 14, replace = TRUE)),
    missing_dup_two_ids = rc_of(iesave(d_two, f, idvars = c("hhid", "village"),
                                       version = 14, replace = TRUE)),
    version_16 = rc_of(iesave(d, f, idvars = "hhid", version = "16", replace = TRUE)),
    version_11 = rc_of(iesave(d, f, idvars = "hhid", version = 11, replace = TRUE)),
    bad_extension = rc_of(iesave(d, file.path(td, "err.txt"), idvars = "hhid",
                                 version = 14, replace = TRUE)),
    no_folder = rc_of(iesave(d, file.path(td, "no", "such", "folder", "err.dta"),
                             idvars = "hhid", version = 14, replace = TRUE)),
    idvar_not_found = rc_of(iesave(d, f, idvars = "nosuchvar", version = 14,
                                   replace = TRUE)),
    file_exists = rc_of(iesave(d, file.path(td, "exists.dta"), idvars = "hhid",
                               version = 14)),
    report_exists = rc_of(iesave(d, file.path(td, "rep.dta"), idvars = "hhid",
                                 version = 14, replace = TRUE,
                                 report_path = file.path(td, "rep.md"))),
    report_bad_extension = rc_of(iesave(d, file.path(td, "rep.dta"), idvars = "hhid",
                                        version = 14, replace = TRUE,
                                        report_path = file.path(td, "rep.txt"))),
    report_no_folder = rc_of(iesave(d, file.path(td, "rep.dta"), idvars = "hhid",
                                    version = 14, replace = TRUE,
                                    report_path = file.path(td, "no", "such", "rep.md")))
  )
  expect_identical(r_rc[names(rc)], rc)
  # Nothing was saved when the ID check failed
  expect_false(file.exists(f))
})

test_that("iesave error messages name the problem", {
  td <- withr_tempdir()
  d <- sample_data()
  d$hhid[2] <- 1L
  d$hhid[5] <- NA
  expect_error(iesave(d, file.path(td, "x.rds"), idvars = "hhid"),
               "missing values in 1 observation")
  expect_error(iesave(d, file.path(td, "x.rds"), idvars = "hhid"),
               "has duplicate observations")
  expect_error(iesave(sample_data(), file.path(td, "x.dta"), idvars = "hhid"),
               "`version` is required")
  # The numbers 16 and 16.0 are the same in R, so 16 is read as "16.0"
  skip_if_not_installed("haven")
  res <- suppressMessages(iesave(sample_data(), file.path(td, "x.dta"), idvars = "hhid",
                                 version = 16))
  expect_identical(res$dtaversion, 14L)
})

test_that("iesave writes .rds, .csv and .dta files with their metadata", {
  td <- withr_tempdir()
  d <- sample_data()
  res <- suppressMessages(iesave(d, file.path(td, "d.rds"), idvars = "hhid"))
  back <- readRDS(file.path(td, "d.rds"))
  expect_identical(attr(back, "iesave")$idvars, "hhid")
  expect_identical(attr(back, "iesave")$datasignature, res$datasig)
  attr(back, "iesave") <- NULL
  expect_identical(back, d)

  suppressMessages(iesave(d, file.path(td, "d.csv"), idvars = "hhid"))
  back <- utils::read.csv(file.path(td, "d.csv"))
  expect_equal(back$income, as.vector(d$income))

  skip_if_not_installed("haven")
  suppressMessages(iesave(d, file.path(td, "d.dta"), idvars = "hhid", version = 14))
  back <- haven::read_dta(file.path(td, "d.dta"))
  expect_identical(attr(back$treatment, "label"), "Treatment arm")
  expect_identical(unname(attr(back$treatment, "labels")), c(0, 1, 2))
  expect_identical(names(attr(back$treatment, "labels")),
                   c("Control", "Treatment A", "Treatment B"))
  expect_equal(as.numeric(back$income), as.numeric(d$income))
})

test_that("the %9.4g format reproduces Stata's display", {
  x <- c(0, 1, -1, 0.5, 123.456, 1234.5678, 12345.678, 123456.78, 1234567.8,
         12345678, 0.001234, 0.0001234, 1e-5, 9999.5, 99999, 0.00012345678, 2.5e10,
         -3.14159, 1000.5, NA)
  expect_identical(
    trimws(stata_fmt_9_4g(x)),
    c("0", "1", "-1", ".5", "123.5", "1235", "12346", "123457", "1234568", "1.23e+07",
      ".001234", ".0001234", ".00001", "1.0e+04", "99999", ".0001235", "2.50e+10",
      "-3.142", "1001", ".")
  )
})
