# Each case mirrors one call in inst/validation/do/iebaltab.do. The R result
# matrices must equal Stata's r(iebtab_rmat) and r(iebtab_fmat), including
# extended missing codes, and the exported CSV and LaTeX tables must be
# identical (LaTeX comment lines name the software and are skipped).

d <- sample_data()
d_edge <- d
d_edge$constant <- 1
d_edge$arm_copy <- as.numeric(d_edge$treatment)
d_edge$pop_neg <- ifelse(d_edge$treatment %in% c(0, 1), -d_edge$income, 0)
d_omit <- d
d_omit$land0 <- ifelse(d_omit$treatment %in% c(0, 1), 0, d_omit$land_ha)

cases <- list(
  basic = list(d, c("age", "female", "educ_years", "income"), "treatment", nonote = TRUE),
  control = list(d, c("age", "female", "educ_years", "income", "land_ha"), "treatment",
                 control = 0, total = TRUE, stats = "desc(sd) pair(p) f(p) feq(f)",
                 ftest = TRUE, feqtest = TRUE, nonote = TRUE),
  cluster_fe = list(d, c("age", "female", "educ_years", "income"), "treatment",
                    control = 0, vce = "cluster village", fixedeffect = "district",
                    covariates = "hh_size", ftest = TRUE, feqtest = TRUE, nonote = TRUE),
  onerow = list(d, c("female", "educ_years", "hh_size", "has_phone"), "treatment",
                order = c(2, 0), onerow = TRUE, vce = "cluster", cluster = "village",
                total = TRUE, ftest = TRUE, feqtest = TRUE, rowvarlabels = TRUE,
                grouplabels = "0 Comparison @ 2 Arm B", totallabel = "All households",
                nonote = TRUE),
  robust_aw = list(d, c("age", "female", "income", "consumption"), "treatment",
                   weights = "sample_wt", weight_type = "aw", vce = "robust",
                   stats = "desc(var) pair(nrmd)", ftest = TRUE, nonote = TRUE),
  pweight = list(d, c("age", "female", "income"), "tmt", weights = "sample_wt",
                 weight_type = "pw", vce = "cluster village", stats = "pair(beta)",
                 feqtest = TRUE, ftest = TRUE, nonote = TRUE),
  fweight = list(d, c("age", "female", "income"), "treatment", weights = "hh_size",
                 weight_type = "fw", control = 0, stats = "pair(t)", feqtest = TRUE,
                 nonote = TRUE),
  iweight = list(d, c("age", "female", "income"), "treatment", weights = "sample_wt",
                 weight_type = "iw", stats = list(pair = "se", desc = "var"), nonote = TRUE),
  string_group = list(d, c("age", "educ_years"), "district_name", stats = "pair(sd)",
                      nonote = TRUE),
  format_note = list(d, c("age", "female", "educ_years", "income"), "tmt",
                     covariates = "hh_size", stats = "pair(nrmb)", format = "%12.4fc",
                     starlevels = c(.05, .01, .001),
                     rowlabels = c(age = "Age", income = "Income (USD)"), groupcodes = TRUE),
  pairnone = list(d, c("age", "female"), "treatment", stats = "pair(none)",
                  feqtest = TRUE, total = TRUE, nonote = TRUE),
  edge = list(d_edge, c("income", "age", "constant", "arm_copy"), "treatment",
              covariates = "pop_neg", feqtest = TRUE, nonote = TRUE),
  omitted = list(d_omit, c("age", "land0"), "treatment", ftest = TRUE, nonote = TRUE)
)

strip_user_input <- function(x) sub("Full user input as written by user: \\[.*$", "", x)

for (case in names(cases)) {
  test_that(paste("iebaltab matches Stata:", case), {
    td <- withr_tempdir()
    csv <- file.path(td, "t.csv")
    tex <- file.path(td, "t.tex")
    args <- c(cases[[case]], list(savecsv = csv, savetex = tex, replace = TRUE))
    res <- suppressWarnings(suppressMessages(do.call(iebaltab, args)))

    expect_stata_matrix(res$rmat, res$rmat_codes, paste0("iebaltab_", case, "_rmat.csv"))
    expect_stata_matrix(res$fmat, res$fmat_codes, paste0("iebaltab_", case, "_fmat.csv"))

    r_csv <- read_stata_csv_file(csv)
    s_csv <- read_stata_csv(paste0("iebaltab_", case, ".csv"))
    r_tex <- read_tex_body(tex)
    s_tex <- read_tex_body(stata_ref(paste0("iebaltab_", case, ".tex")))
    if (case == "format_note") {
      # The note ends with the command as typed, which differs by language
      r_csv <- strip_user_input(r_csv)
      s_csv <- strip_user_input(s_csv)
      r_tex <- strip_user_input(r_tex)
      s_tex <- strip_user_input(s_tex)
    }
    expect_identical(r_csv, s_csv)
    expect_identical(r_tex, s_tex)
  })
}

test_that("iebaltab matches Stata with a subset and a stand-alone LaTeX document", {
  td <- withr_tempdir()
  csv <- file.path(td, "t.csv")
  tex <- file.path(td, "t.tex")
  res <- suppressMessages(iebaltab(
    d, c("age", "female", "income"), "treatment", subset = district <= 4,
    control = 0, nonote = TRUE, addnote = "Sample: districts 1 to 4.",
    texdocument = TRUE, texcaption = "Balance 50% sample", texlabel = "tab:balance",
    texcolwidth = "4cm", texnotewidth = 1.2, savecsv = csv, savetex = tex))
  expect_stata_matrix(res$rmat, res$rmat_codes, "iebaltab_ifdoc_rmat.csv")
  expect_identical(read_stata_csv_file(csv), read_stata_csv("iebaltab_ifdoc.csv"))
  expect_identical(read_tex_body(tex), read_tex_body(stata_ref("iebaltab_ifdoc.tex")))
})

test_that("iebaltab Excel export has the same cells as Stata's", {
  skip_if_not_installed("openxlsx")
  skip_if_not_installed("readxl")
  xl <- file.path(withr_tempdir(), "t.xlsx")
  suppressMessages(iebaltab(d, c("age", "female", "income"), "treatment", control = 0,
                            total = TRUE, nonote = TRUE, savexlsx = xl))
  read <- function(p) {
    x <- as.matrix(readxl::read_excel(p, col_names = FALSE, col_types = "text",
                                      .name_repair = "minimal"))
    x[is.na(x)] <- ""
    dimnames(x) <- NULL
    x
  }
  expect_identical(read(xl), read(stata_ref("iebaltab_excel.xlsx")))
})

test_that("iebaltab input errors are informative", {
  expect_error(iebaltab(d, "age", "nope"), "not found")
  expect_error(iebaltab(d, "age", "treatment", control = 7), "not used in groupvar")
  expect_error(iebaltab(d, "age", "treatment", stats = "pair(foo)"), "not an allowed")
  expect_error(iebaltab(d, "treatment", "treatment"), "may not be in both")
  expect_error(iebaltab(d, "age", "treatment", vce = "hc3"), "not allowed")
  expect_error(iebaltab(d, "age", "treatment", texdocument = TRUE), "savetex")
  expect_error(iebaltab(d, c("age", "income"), "treatment", onerow = TRUE), "onerow")
})

test_that("iebaltab prints a readable table", {
  res <- iebaltab(d, c("age", "female"), "treatment", control = 0)
  out <- capture.output(print(res))
  expect_true(any(grepl("Mean/\\(SE\\)", out)))
  expect_true(any(grepl("Treatment A", out)))
})

test_that("browse = TRUE returns the table Stata's browse option leaves in memory", {
  tab <- suppressMessages(iebaltab(d, c("age", "female", "educ_years", "income"),
                                   "treatment", control = 0, total = TRUE,
                                   vce = "cluster village", feqtest = TRUE,
                                   browse = TRUE))
  s <- utils::read.csv(stata_ref("iebaltab_browse.csv"), colClasses = "character",
                       na.strings = character(0), check.names = FALSE)
  s_vars <- utils::read.csv(stata_ref("iebaltab_browse_vars.csv"), colClasses = "character")
  expect_s3_class(tab, "data.frame")
  expect_identical(names(tab), s_vars$name)
  expect_true(all(vapply(tab, is.character, logical(1))))
  # The last row is the note, which ends with the command as typed
  r_m <- strip_user_input(as.matrix(tab))
  s_m <- strip_user_input(as.matrix(s))
  dimnames(r_m) <- dimnames(s_m) <- NULL
  expect_identical(r_m, s_m)
  expect_s3_class(attr(tab, "iebaltab"), "iebaltab")
})

test_that("as.data.frame() returns the statistics in wide and long shape", {
  bt <- iebaltab(d, c("age", "female", "income"), "treatment", control = 0,
                 total = TRUE, ftest = TRUE, rowvarlabels = TRUE)
  w <- as.data.frame(bt)
  expect_identical(w$variable, c("age", "female", "income"))
  expect_identical(w$label, c("Respondent age (years)", "Respondent is female",
                              "Monthly income (USD)"))
  expect_identical(names(w), c("variable", "label", colnames(bt$rmat)))
  expect_equal(unname(as.matrix(w[, -(1:2)])), unname(bt$rmat))

  l <- as.data.frame(bt, shape = "long")
  expect_identical(nrow(l), length(bt$rmat) + length(bt$fmat))
  expect_named(l, c("variable", "label", "section", "group", "group_label",
                    "stat", "value", "missing"))
  # Every value can be found again in the result matrices
  pick <- function(v, s, g) l$value[l$variable %in% v & l$stat == s & l$group %in% g]
  expect_equal(pick("income", "p", "1_0"), unname(bt$rmat["income", "p_1_0"]))
  expect_equal(pick("age", "mean", "t"), unname(bt$rmat["age", "mean_t"]))
  expect_identical(unique(l$group_label[l$group %in% "1_0"]), "Treatment A - Control")
  expect_identical(unique(l$group_label[l$group %in% "t"]), "Total")
  f <- l[l$section == "ftest", ]
  expect_equal(f$value[f$stat == "f" & f$group == "2_0"], unname(bt$fmat[1, "ff_2_0"]))
  expect_true(all(is.na(f$variable)))
  # Missing statistics keep Stata's code
  expect_true(all(l$missing[l$stat == "cl" & l$section != "feq"] == ".c"))
  expect_true(all(l$missing[l$section == "feq"] == ".f"))
  expect_true(all(is.na(l$value[l$missing != ""])))
})
