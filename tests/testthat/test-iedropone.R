# Each case mirrors one call in inst/validation/do/iedropone.do. The rows R
# keeps must be the rows Stata keeps (compared on hhid, in order), and R must
# fail exactly where Stata fails, with Stata's return code and nothing dropped.

kept_ids <- function(case) {
  utils::read.csv(stata_ref(paste0("iedropone_", case, ".csv")))$hhid
}

drop_quietly <- function(...) suppressMessages(iedropone(...))

test_that("iedropone keeps the same rows as Stata", {
  d <- sample_data()
  cases <- list(
    single = drop_quietly(d, hhid == 17),
    numobs = drop_quietly(d, village == 3, numobs = 10),
    mval_num = drop_quietly(d, district == 2, mvar = "hhid", mval = c(101, 105, 110)),
    mval_str = drop_quietly(d, mvar = "district_name", mval = c("Alto", "Bajo"),
                            numobs = 100),
    zerook = drop_quietly(d, hhid == 9999, zerook = TRUE),
    # Stata counts missing ages as larger than 75; R needs is.na() for that
    missing = drop_quietly(d, age > 75 | is.na(age), numobs = 13)
  )
  for (case in names(cases)) {
    expect_identical(as.integer(cases[[case]]$hhid), as.integer(kept_ids(case)),
                     label = case)
  }
})

test_that("iedropone reports the number of rows dropped as Stata does", {
  d <- sample_data()
  expect_message(iedropone(d, hhid == 17), "^1 observation was dropped")
  expect_message(iedropone(d, village == 3, numobs = 10), "^10 observations were dropped")
  expect_message(iedropone(d, hhid == 9999, zerook = TRUE), "^0 observations were dropped")
})

test_that("iedropone keeps labels and other column attributes", {
  res <- drop_quietly(sample_data(), hhid == 17)
  expect_identical(attr(res$treatment, "labels"), attr(sample_data()$treatment, "labels"))
  expect_identical(attr(res$income, "label"), "Monthly income (USD)")
})

test_that("iedropone fails exactly where Stata fails, with the same return code", {
  ref <- utils::read.csv(stata_ref("iedropone_errors.csv"),
                         colClasses = c("character", "integer", "integer"))
  d <- sample_data()
  rc_of <- function(expr) {
    tryCatch({
      suppressMessages(expr)
      0L
    }, ietoolkit_error = function(e) e$rc)
  }
  r_rc <- c(
    zero_match = rc_of(iedropone(d, hhid == 9999)),
    too_many = rc_of(iedropone(d, village == 3)),
    too_few = rc_of(iedropone(d, village == 3, numobs = 11)),
    zerook_too_many = rc_of(iedropone(d, village == 3, zerook = TRUE)),
    mval_one_zero = rc_of(iedropone(d, district == 2, mvar = "hhid",
                                    mval = c(101, 9999, 110))),
    mval_one_too_many = rc_of(iedropone(d, mvar = "district_name",
                                        mval = c("Alto", "Bajo"))),
    mvar_without_mval = rc_of(iedropone(d, hhid == 1, mvar = "hhid")),
    mval_without_mvar = rc_of(iedropone(d, hhid == 1, mval = 1)),
    no_condition = rc_of(iedropone(d)),
    numobs_zero = rc_of(iedropone(d, hhid == 1, numobs = 0)),
    numobs_fraction = rc_of(iedropone(d, hhid == 1, numobs = 1.5)),
    mvar_not_found = rc_of(iedropone(d, mvar = "nosuchvar", mval = 1)),
    mval_not_numeric = rc_of(iedropone(d, mvar = "hhid", mval = "abc")),
    # Stata's `if age > 75` includes missing ages; the R equivalent adds is.na()
    missing_r_semantics = rc_of(iedropone(d, age > 75 | is.na(age)))
  )
  expect_identical(r_rc[ref$case], stats::setNames(ref$rc, ref$case))
  # Stata keeps all 600 observations after every error; R returns no data
  expect_true(all(ref$N == 600L))
})

test_that("iedropone does not drop rows where the condition is NA", {
  # Without is.na(), R matches only the one household aged over 75
  res <- drop_quietly(sample_data(), age > 75)
  expect_identical(nrow(res), 599L)
  expect_true(anyNA(res$age))
})

test_that("iedropone error messages describe the drop condition", {
  d <- sample_data()
  expect_error(iedropone(d, hhid == 9999), "No observation matches the drop condition \"hhid == 9999\"")
  expect_error(iedropone(d, village == 3), "more than exactly 1 observation that match")
  expect_error(iedropone(d, village == 3, numobs = 11), "less than exactly 11 observations")
  expect_error(iedropone(d, district == 2, mvar = "hhid", mval = c(101, 9999)),
               "\"district == 2 & hhid == 9999\"")
  expect_error(iedropone(d, mvar = "district_name", mval = "Nowhere"),
               "district_name == \"Nowhere\"", fixed = TRUE)
})
