# Each case mirrors one call in inst/validation/do/iematch.do. For every
# household the R result must equal Stata's: the result code (including the
# extended missing codes), the match ID, the difference (to 1e-10) and the
# match count, and the result table must have the same counts.

d <- sample_data()
d$score <- d$consumption / 1000 + d$educ_years / 100 + d$hh_size / 7
d$score_inc <- d$income / 1000 + d$educ_years / 100 + d$hh_size / 7

d_grp <- d
d_grp$grp <- ifelse(d_grp$treatment != 2, d_grp$tmt, NA)

d_str <- d
d_str$hid <- sprintf("H%03d", d_str$hhid)
d_str$`_matchResult` <- 99
d_str$`_matchDiff` <- 99

d_equi <- data.frame(hhid = 1:12,
                     grp = c(1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1),
                     x = c(2, 6, 10, 11, 1, 3, 5, 7, 9, 12, 14, 16))

names_default <- c(result = "_matchResult", id = "_matchID", diff = "_matchDiff")
names_m1 <- c(names_default, count = "_matchCount")

cases <- list(
  one2one = list(args = list(d, "tmt", "score", idvar = "hhid",
                             subset = quote(treatment != 2)), names = names_default),
  default_id = list(args = list(d, "tmt", "score", subset = quote(treatment != 1)),
                    names = names_default),
  maxdiff = list(args = list(d, "tmt", "score", idvar = "hhid", maxdiff = 0.02,
                             matchidname = "pair_id", matchdiffname = "pair_diff",
                             matchresultname = "match_res",
                             subset = quote(treatment != 2)),
                 names = c(result = "match_res", id = "pair_id", diff = "pair_diff")),
  missing = list(args = list(d_grp, "grp", "score_inc", idvar = "hhid",
                             subset = quote(district != 6)),
                 names = names_default, grp = "grp"),
  m1 = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE), names = names_m1),
  m1_maxdiff = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE,
                                maxdiff = 0.01, matchcountname = "n_group"),
                    names = c(names_default, count = "n_group")),
  maxmatch1 = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE,
                               maxmatch = 1), names = names_m1),
  maxmatch2 = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE,
                               maxmatch = 2, maxdiff = 0.05), names = names_m1),
  string_id = list(args = list(d_str, "tmt", "score", idvar = "hid", replace = TRUE,
                               subset = quote(treatment != 1)), names = names_default),
  ties = list(args = list(d, "tmt", "consumption", idvar = "hhid",
                          subset = quote(treatment != 2 & hhid != 301)),
              names = names_default),
  seedok_m1 = list(args = list(d, "tmt", "income", idvar = "hhid", m1 = TRUE,
                               seedok = TRUE), names = names_m1),
  float = list(args = list(d, "tmt", "consumption", idvar = "hhid", maxdiff = 25,
                           type = "float",
                           subset = quote(treatment != 2 & hhid != 301)),
               names = names_default),
  float_m1 = list(args = list(d, "tmt", "consumption", idvar = "hhid", m1 = TRUE,
                              maxmatch = 2, type = "float",
                              subset = quote(treatment != 2 & hhid != 301)),
                  names = names_m1),
  nobase = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE, maxmatch = 2,
                            subset = quote(tmt == 0)), names = names_m1),
  notarget = list(args = list(d, "tmt", "score", idvar = "hhid", m1 = TRUE,
                              subset = quote(tmt == 1)), names = names_m1),
  equi_1to1 = list(args = list(d_equi, "grp", "x", idvar = "hhid"),
                   names = names_default, grp = "grp"),
  equi_m1 = list(args = list(d_equi, "grp", "x", idvar = "hhid", m1 = TRUE),
                 names = names_m1, grp = "grp"),
  equi_maxmatch = list(args = list(d_equi, "grp", "x", idvar = "hhid", m1 = TRUE,
                                   maxmatch = 1, maxdiff = 1),
                       names = names_m1, grp = "grp")
)

run_iematch <- function(case) {
  set.seed(1)
  suppressMessages(do.call(iematch, cases[[case]]$args))
}

# The R result in the layout of the Stata export
iematch_as_stata <- function(res, nm) {
  out <- data.frame(hhid = as.vector(res$hhid),
                    result_code = attr(res, "iematch")$result_codes,
                    match_id = as.vector(res[[nm[["id"]]]]),
                    match_diff = as.vector(res[[nm[["diff"]]]]),
                    stringsAsFactors = FALSE)
  if ("count" %in% names(nm)) out$match_count <- as.vector(res[[nm[["count"]]]])
  out
}

read_iematch_ref <- function(case) {
  utils::read.csv(stata_ref(paste0("iematch_", case, ".csv")),
                  colClasses = "character", na.strings = "")
}

expect_iematch_equal <- function(r, s) {
  expect_identical(r$hhid, as.integer(s$hhid))
  expect_identical(r$result_code, s$result_code)
  if (is.character(r$match_id)) {
    expect_identical(r$match_id, s$match_id)
  } else {
    expect_identical(as.numeric(r$match_id), as.numeric(s$match_id))
  }
  expect_identical(is.na(r$match_diff), is.na(as.numeric(s$match_diff)))
  expect_equal(r$match_diff, as.numeric(s$match_diff), tolerance = 1e-10)
  if (!is.null(s$match_count)) {
    expect_identical(as.numeric(r$match_count), as.numeric(s$match_count))
  }
}

for (case in names(cases)) {
  test_that(paste("iematch matches Stata:", case), {
    res <- run_iematch(case)
    nm <- cases[[case]]$names
    expect_iematch_equal(iematch_as_stata(res, nm), read_iematch_ref(case))

    # The result table: counts per result code and group (2 = missing group)
    tab <- utils::read.csv(stata_ref(paste0("iematch_", case, "_table.csv")),
                           colClasses = c("character", "integer", "integer"))
    grp <- res[[cases[[case]]$grp %||% "tmt"]]
    grp <- ifelse(is.na(grp), 2L, as.integer(grp))
    r_tab <- as.data.frame(table(result_code = attr(res, "iematch")$result_codes,
                                 group = grp), stringsAsFactors = FALSE)
    r_tab <- r_tab[r_tab$Freq > 0, ]
    key <- function(a, b, n) sort(paste(a, b, n))
    expect_identical(key(r_tab$result_code, r_tab$group, r_tab$Freq),
                     key(tab$result_code, tab$group, tab$n))
  })
}

test_that("iematch with seedok ties gives Stata's matches up to tied observations", {
  # Two base households share an income. Stata and R break the tie with
  # different random draws, so the tied households may swap partners, but the
  # matched values, differences and partners' values are the same.
  set.seed(1)
  res <- suppressMessages(iematch(d, "tmt", "income", idvar = "hhid", seedok = TRUE,
                                  subset = treatment != 2))
  r <- iematch_as_stata(res, names_default)
  s <- read_iematch_ref("seedok_1to1")
  inc <- stats::setNames(d$income, d$hhid)
  profile <- function(x) {
    sort(paste(d$tmt[match(as.integer(x$hhid), d$hhid)], inc[as.character(x$hhid)],
               x$result_code, inc[as.character(x$match_id)],
               signif(as.numeric(x$match_diff), 12)))
  }
  expect_identical(profile(r), profile(s))
  base_a <- d[d$tmt == 1 & d$treatment != 2 & !is.na(d$income), ]
  tied <- base_a$hhid[duplicated(base_a$income) | duplicated(base_a$income, fromLast = TRUE)]
  expect_identical(sort(tied), c(15L, 330L))
  same <- !as.integer(s$hhid) %in% c(tied, as.integer(s$match_id[s$hhid %in% tied]))
  expect_identical(r$match_id[same], as.integer(s$match_id[same]))
})

test_that("iematch output variables carry Stata's labels and tagged missing codes", {
  res <- run_iematch("missing")
  rv <- res$`_matchResult`
  codes <- attr(res, "iematch")$result_codes
  expect_identical(iematch_na_tag(rv[codes == ".m"]), rep("m", sum(codes == ".m")))
  expect_identical(iematch_na_tag(rv[codes == ".g"]), rep("g", sum(codes == ".g")))
  expect_identical(iematch_na_tag(rv[codes == ".i"]), rep("i", sum(codes == ".i")))
  expect_identical(rv[codes %in% c("0", "1")], as.numeric(codes[codes %in% c("0", "1")]))
  labs <- attr(rv, "labels")
  expect_identical(names(labs)[1:2], c("Not Matched", "Matched"))
  expect_true("Missing value in score_inc" %in% names(labs))
  expect_identical(attr(res$`_matchID`, "label"),
                   "The ID of the target var in each matched pair")
  expect_identical(names(res)[(ncol(res) - 2):ncol(res)],
                   c("_matchResult", "_matchID", "_matchDiff"))
  expect_identical(attr(res, "iematch")$table["N per group", "missing"], 180)
  if (requireNamespace("haven", quietly = TRUE)) {
    expect_identical(haven::na_tag(rv[codes == ".m"])[1], "m")
  }
})

test_that("iematch does not touch the random-number stream without ties", {
  set.seed(42)
  before <- .Random.seed
  suppressMessages(iematch(d, "tmt", "score_inc", idvar = "hhid", m1 = TRUE))
  expect_identical(.Random.seed, before)
})

test_that("iematch input errors", {
  q <- function(...) suppressMessages(iematch(...))
  expect_error(q(d, "tmt", "income", idvar = "hhid", subset = treatment != 2),
               "duplicate values in matchvar")
  expect_error(q(d, "tmt", "score", idvar = "hhid"),
               "more base observations than target observations")
  expect_error(q(d, "treatment", "score", idvar = "hhid"), "not a dummy variable")
  expect_error(q(d, "district_name", "score", idvar = "hhid"), "not a dummy variable")
  expect_error(q(d, "tmt", "district_name", idvar = "hhid", m1 = TRUE),
               "not a numeric variable")
  expect_error(q(d, "tmt", "score", idvar = "village", m1 = TRUE),
               "does not fully and uniquely identify")
  expect_error(q(d, "tmt", "score", idvar = "hhid", maxdiff = 0, m1 = TRUE),
               "`maxdiff` must be a single number greater than 0")
  expect_error(q(d, "tmt", "score", idvar = "hhid", maxmatch = 1.5, m1 = TRUE),
               "`maxmatch` must be a single integer")
  expect_error(q(d, "tmt", "score", idvar = "hhid", maxmatch = 2,
                 subset = treatment != 2), "can only be used when `m1 = TRUE`")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchcountname = "n",
                 subset = treatment != 2), "only be used together with `m1 = TRUE`")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchidname = "x",
                 matchdiffname = "x", subset = treatment != 2),
               "used twice or more")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchidname = "_matchDiff",
                 subset = treatment != 2), "is not allowed to be _ID")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchresultname = "_ID",
                 subset = treatment != 2), "is not allowed to be _ID")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchidname = "1bad",
                 subset = treatment != 2), "not a valid Stata variable name")
  expect_error(q(d, "tmt", "score", idvar = "hhid", matchidname = "age",
                 subset = treatment != 2), "already defined in the data set")
  expect_error(q(d_str, "tmt", "score", idvar = "hid", subset = treatment != 1),
               "A variable with name _matchResult is already defined")
  d_id <- d
  d_id$`_ID` <- 1
  expect_error(q(d_id, "tmt", "score", subset = treatment != 2),
               "A variable with name _ID is already defined")
  expect_error(q(d, "tmt", "nope"), "not found")
  expect_error(q(d, "tmt", "score", subset = 1), "`subset` must evaluate")
})
