# Each case mirrors one regression and iegraph call in
# inst/validation/do/iegraph.do. The values iegraph computes must equal the
# full-precision values written by Stata (iegraph_<case>_est.csv), and the
# data set prepared for the graph must equal the one Stata leaves in memory
# with norestore (iegraph_<case>_data.csv).

d <- sample_data()
d$tmt_a <- as.numeric(d$treatment == 1)
d$tmt_b <- as.numeric(d$treatment == 2)
d_lab <- d
attr(d_lab$tmt_a, "label") <- "Treatment A"
attr(d_lab$tmt_b, "label") <- "Treatment B"
p <- panel_data()
p$post <- as.numeric(p$round)
p$treat <- as.numeric(p$tmt)
p$post_treat <- p$post * p$treat

iegraph_cases <- list(
  model1 = function(f) iegraph(lm(income ~ tmt_a + tmt_b + age + educ_years, data = d),
                               c("tmt_a", "tmt_b"), vcov = "cluster village",
                               basictitle = "Treatment effect on income", save = f),
  confint = function(f) iegraph(lm(consumption ~ tmt_a + tmt_b + hh_size, data = d_lab),
                                c("tmt_a", "tmt_b"), confintval = 0.9, barlabel = TRUE,
                                varlabels = TRUE, yzero = TRUE,
                                basictitle = "Consumption, 90% confidence intervals",
                                save = f),
  did = function(f) iegraph(lm(income ~ post + treat + post_treat, data = p),
                            c("post", "treat", "post_treat"), vcov = "cluster",
                            cluster = "village", grayscale = TRUE,
                            basictitle = "Treatment effect on income (diff-in-diff)",
                            save = f),
  options = function(f) iegraph(lm(has_phone ~ tmt_a + tmt_b + factor(district), data = d),
                                c("tmt_a", "tmt_b"), vcov = "robust",
                                confbarsnone = "tmt_b", barlabel = TRUE,
                                barlabelformat = "%9.3f", mlabposition = 6,
                                mlabcolor = "white", barcolors = "navy maroon eltblue",
                                save = f)
)

read_iegraph_data <- function(case) {
  utils::read.csv(stata_ref(paste0("iegraph_", case, "_data.csv")), na.strings = ".",
                  colClasses = c(xlabeled = "character", star = "character"))
}

for (case in names(iegraph_cases)) {
  test_that(paste("iegraph matches Stata:", case), {
    f <- file.path(withr_tempdir(), "g.png")
    res <- iegraph_cases[[case]](f)
    expect_true(file.exists(f))

    est <- utils::read.csv(stata_ref(paste0("iegraph_", case, "_est.csv")))
    num <- c("coeff", "se", "pvalue", "mean", "conf_int_min", "conf_int_max", "obs")
    expect_identical(res$estimates$var, est$var)
    expect_equal(as.matrix(res$estimates[num]), as.matrix(est[num]),
                 tolerance = 1e-8, ignore_attr = TRUE)
    expect_equal(c(res$ctl_mean, res$ctl_sd, res$ctl_N, res$df, res$tstat),
                 unname(unlist(est[1, c("ctl_mean", "ctl_sd", "ctl_N", "df", "tstat")])),
                 tolerance = 1e-8)

    s <- read_iegraph_data(case)
    keep <- intersect(names(s), names(res$data))
    expect_identical(names(res$data), keep)
    expect_identical(res$data$xlabeled, s$xlabeled)
    expect_identical(res$data$star, s$star)
    numc <- setdiff(keep, c("xlabeled", "star"))
    expect_equal(as.matrix(res$data[numc]), as.matrix(s[numc]), tolerance = 1e-8,
                 ignore_attr = TRUE)
  })
}

test_that("iegraph yzero uses Stata's axis labels", {
  res <- iegraph_cases$confint(file.path(withr_tempdir(), "g.png"))
  expect_equal(res$yzero_ticks, c(0, 2500, 5000, 7500, 10000))
})

test_that("a user-supplied variance matrix gives the same result as vcov = 'cluster'", {
  fit <- lm(income ~ tmt_a + tmt_b + age + educ_years, data = d)
  mf <- model.frame(fit)
  X <- model.matrix(fit)[, -1]
  cl <- d$village[as.integer(rownames(mf))]
  r <- ie_reg(model.response(mf), X, vce = "cluster", cluster = cl)
  V <- r$V[c("_cons", colnames(X)), c("_cons", colnames(X))]
  dimnames(V) <- list(names(coef(fit)), names(coef(fit)))
  td <- withr_tempdir()
  a <- iegraph(fit, c("tmt_a", "tmt_b"), vcov = V, df = r$df_r,
               save = file.path(td, "a.png"))
  b <- iegraph(fit, c("tmt_a", "tmt_b"), vcov = "cluster", cluster = "village",
               save = file.path(td, "b.png"))
  expect_equal(a$estimates, b$estimates, tolerance = 1e-10)
})

test_that("iegraph saves to several formats and draws on the open device", {
  fit <- lm(consumption ~ tmt, data = d)
  td <- withr_tempdir()
  for (ext in c("png", "pdf", "eps")) {
    f <- file.path(td, paste0("g.", ext))
    res <- iegraph(fit, "tmt", save = f)
    expect_true(file.exists(f))
    expect_identical(res$file, f)
  }
  res <- iegraph(fit, "tmt", save = file.path(td, "noext"))
  expect_true(file.exists(file.path(td, "noext.png")))
  pdf_file <- file.path(td, "device.pdf")
  grDevices::pdf(pdf_file)
  iegraph(fit, "tmt", noconfbars = TRUE, greyscale = TRUE, barlabel = TRUE)
  grDevices::dev.off()
  expect_gt(file.size(pdf_file), 0)
})

test_that("iegraph input errors and warnings", {
  td <- withr_tempdir()
  f <- file.path(td, "g.png")
  fit <- lm(income ~ tmt_a + tmt_b, data = d)
  expect_error(iegraph(glm(tmt ~ age, data = d, family = binomial), "age"), "lm")
  expect_error(iegraph(fit, "age", save = f), "was not included in the regression")
  d$both <- d$tmt_a
  expect_error(iegraph(lm(income ~ tmt_a + both, data = d), c("tmt_a", "both"), save = f),
               "was not included|omitted")
  expect_error(iegraph(lm(income ~ educ_years, data = d), "educ_years", save = f),
               "is not a dummy")
  expect_error(iegraph(lm(income ~ tmt_a + tmt, data = d), c("tmt_a", "tmt"), save = f),
               "overlap")
  d$ones <- 1 - d$tmt_a
  expect_error(iegraph(lm(income ~ tmt_a + ones + 0, data = d), c("tmt_a", "ones"),
                       save = f), "no control observations")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), confbarsnone = "age", save = f),
               "confbarsnone")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), mlabsize = "large", save = f),
               "barlabel")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), barlabel = TRUE,
                       barlabelformat = "%9.2g", save = f), "barlabelformat")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), confintval = 95, save = f),
               "between 0 and 1")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), save = file.path(td, "a.b.png")),
               "more than one dot")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), save = file.path(td, "a.gph")),
               "allowed file format")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), barcolors = "notacolor", save = f),
               "incorrectly specified")
  expect_error(iegraph(fit, c("tmt_a", "tmt_b"), vcov = "cluster", save = f),
               "requires a cluster variable")
  expect_warning(iegraph(fit, c("tmt_a", "tmt_b"), barlabel = TRUE,
                         mlabposition = 15, save = f), "mlabposition")
  d$z <- d$income - 3700
  expect_warning(iegraph(lm(z ~ tmt_a + tmt_b, data = d), c("tmt_a", "tmt_b"),
                         yzero = TRUE, save = f), "yzero will be ignored")
})
