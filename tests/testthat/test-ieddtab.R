# Each case mirrors one call in inst/validation/do/ieddtab.do. The R result
# matrix must equal Stata's r(ieddtabResults), the table printed in the
# Results window must equal the one in Stata's log, and the LaTeX file must
# be identical (LaTeX comment lines name the software and are skipped).

d <- panel_data()
d$wt <- 1 + d$hhid %% 4
d$iwt <- 0.5 + (d$hhid %% 5) / 4
d$hhsize <- 2 + (d$hhid * 7) %% 9
d$hhsize[d$hhid %% 37 == 0] <- NA
d$cons_k <- as.vector(d$consumption) / 1000   # no variable label
d$village_m <- d$village
d$village_m[d$village == 3] <- NA

v3 <- c("income", "consumption", "has_phone")
v2 <- c("income", "consumption")
cases <- list(
  basic = list(d, v3, "round", "tmt"),
  robust_cov = list(d, v2, "round", "tmt", covariates = c("hhsize", "i.district"),
                    vce = "robust", errortype = "sd", rowlabtype = "varlab",
                    starlevels = c(.05, .01, .001)),
  cluster_onerow = list(d, c("consumption", "has_phone"), "round", "tmt",
                        vce = "cluster village", onerow = TRUE,
                        rowlabtext = "consumption Consumption (USD) @@ has_phone Has a phone & more"),
  cluster = list(d, v2, "round", "tmt", vce = "cluster", cluster = "village_m",
                 covariates = "hhsize"),
  aweight = list(d, v2, "round", "tmt", weights = "wt", weight_type = "aw",
                 vce = "robust", format = "%12.3fc"),
  pweight = list(d, v3, "round", "tmt", weights = "wt", weight_type = "pw",
                 vce = "cluster village", errortype = "sd"),
  fweight = list(d, v2, "round", "tmt", weights = "wt", weight_type = "fw"),
  iweight = list(d, v2, "round", "tmt", weights = "iwt", weight_type = "iw",
                 covariates = "hhsize"),
  errhide = list(d, v2, "round", "tmt", errortype = "ERRHIDE", vce = "cluster village"),
  varlab_nolab = list(d, c("income", "cons_k", "has_phone"), "round", "tmt",
                      rowlabtype = "varlab", format = "%9.3e", nonotes = TRUE,
                      addnotes = "Only a manual note."),
  rowlabtext = list(d, c("income", "cons_k", "has_phone"), "round", "tmt",
                    rowlabtext = "has_phone Phone_owner @@ income Income 100%",
                    format = "%9.4f", starlevels = c(.2, .1, .05), vce = "robust",
                    errortype = "sd")
)

stata_window <- function(case) {
  x <- readLines(stata_ref(paste0("ieddtab_", case, "_window.txt")), warn = FALSE)
  x[grepl("^[+|]", x)]
}
na_codes <- function(m) {
  codes <- matrix("", nrow(m), ncol(m), dimnames = dimnames(m))
  codes[is.na(m)] <- "."
  codes
}
expect_ieddtab_case <- function(res, case, tex = NULL) {
  expect_stata_matrix(res$ieddtabResults, na_codes(res$ieddtabResults),
                      paste0("ieddtab_", case, "_mat.csv"))
  expect_identical(res$window, stata_window(case))
  if (!is.null(tex)) {
    expect_identical(read_tex_body(tex),
                     read_tex_body(stata_ref(paste0("ieddtab_", case, ".tex"))))
  }
}

for (case in names(cases)) {
  test_that(paste("ieddtab matches Stata:", case), {
    tex <- file.path(withr_tempdir(), "t.tex")
    args <- c(cases[[case]], list(savetex = tex, replace = TRUE))
    res <- suppressMessages(do.call(ieddtab, args))
    expect_ieddtab_case(res, case, tex)
  })
}

test_that("ieddtab matches Stata with a subset and a stand-alone LaTeX document", {
  tex <- file.path(withr_tempdir(), "t.tex")
  res <- suppressMessages(ieddtab(
    d, c("consumption", "has_phone"), "round", "tmt", subset = district <= 4,
    errortype = "errhide", onerow = TRUE, stardrop = TRUE, nonumbers = TRUE,
    texdocument = TRUE, texcaption = "DiD 50% sample_A", texlabel = "tab:did",
    texnotewidth = 1.2, texvspace = "2ex", addnotes = "Districts 1 to 4 only.",
    savetex = tex))
  expect_ieddtab_case(res, "errhide_doc", tex)
})

test_that("ieddtab matches Stata without notes", {
  res <- ieddtab(d, "consumption", "round", "tmt", nonotes = TRUE)
  expect_ieddtab_case(res, "nonotes")
  expect_identical(res$note, "")
  # Stata 7.5 stops when nonotes is combined with savetex and no addnotes
  tex <- file.path(withr_tempdir(), "t.tex")
  expect_error(ieddtab(d, "consumption", "round", "tmt", nonotes = TRUE, savetex = tex),
               "note\\(\\) required")
  expect_false(file.exists(tex))
})

test_that("ieddtab accepts row titles as a named vector", {
  a <- suppressMessages(ieddtab(d, c("consumption", "has_phone"), "round", "tmt",
                                vce = "cluster village", onerow = TRUE,
                                rowlabtext = c(consumption = "Consumption (USD)",
                                               has_phone = "Has a phone & more")))
  expect_identical(a$window, stata_window("cluster_onerow"))
})

test_that("ieddtab stops in the cases where Stata stops", {
  # Each call corresponds to an expect_rc line in inst/validation/do/ieddtab.do
  expect_error(ieddtab(d, "income", "round", "treatment"), "only values 1 and 0")
  expect_error(ieddtab(d, "income", "round", "tmt", subset = hhid <= 1),
               "not enough observations")
  expect_error(ieddtab(d, v2, "round", "tmt", onerow = TRUE), "onerow")
  expect_error(ieddtab(d, c("income", "round"), "round", "tmt"), "also listed")
  expect_error(ieddtab(d, "income", "round", "tmt", vce = "r"), "not allowed")
  expect_error(ieddtab(d, "income", "round", "tmt", vce = "cluster nosuchvar"),
               "does not exist")
  expect_error(ieddtab(d, "income", "round", "tmt", errortype = "var"), "errhide")
  expect_error(ieddtab(d, "income", "round", "tmt", rowlabtype = "label"),
               "not a valid row label type")
  expect_error(ieddtab(d, "income", "round", "tmt", rowlabtext = "consumption Cons"),
               "not found among the outcome variables")
  expect_error(ieddtab(d, "income", "round", "tmt", starlevels = c(.1, .1, .01)),
               "descending")
  expect_error(ieddtab(d, "income", "round", "tmt", format = "%9.2s"), "not allowed")
  expect_error(ieddtab(d, "income", "round", "tmt", format = "%td"), "not allowed")
  td <- withr_tempdir()
  expect_error(ieddtab(d, "income", "round", "tmt", savetex = file.path(td, "t.pdf")),
               "other than .tex")
  expect_error(ieddtab(d, "income", "round", "tmt", savetex = file.path(td, "t.tex"),
                       texvspace = "3xx"), "unit")
  expect_error(ieddtab(d, "income", "round", "tmt", savetex = file.path(td, "t.tex"),
                       texvspace = "aex"), "numeric")
  expect_error(ieddtab(d, "income", "round", "tmt", savetex = file.path(td, "t.tex"),
                       texnotewidth = -1), "positive")
  expect_false(file.exists(file.path(td, "t.tex")))
  writeLines("x", file.path(td, "old.tex"))
  expect_error(ieddtab(d, "income", "round", "tmt", savetex = file.path(td, "old.tex")),
               "already exists")
  # Errors specific to the R interface
  expect_error(ieddtab(d, "nope", "round", "tmt"), "not found")
  expect_error(ieddtab(d, "income", "round", "tmt", subset = 1), "logical")
  expect_error(ieddtab(d, "income", "round", "tmt", rowlabtext = "income"),
               "not specified any label")
})

test_that("ieddtab adds .tex to a path without extension", {
  base <- file.path(withr_tempdir(), "table")
  suppressMessages(ieddtab(d, "consumption", "round", "tmt", savetex = base))
  expect_true(file.exists(paste0(base, ".tex")))
})

test_that("ieddtab prints the Results-window table and the note", {
  res <- ieddtab(d, v2, "round", "tmt", vce = "cluster village")
  # Called directly: the S3 registration appears in NAMESPACE only after
  # the documentation is regenerated
  out <- capture.output(print.ieddtab(res))
  expect_identical(out[seq_along(res$window)], res$window)
  expect_true(any(grepl("clustered at variable village", out)))
})
