# Each case mirrors one iekdensity call in inst/validation/do/iekdensity.do.
# The densities and bandwidths must equal those of Stata's twoway kdensity
# (iekdensity_<case>_dens.csv), the statistic of each arm must equal
# summarize, detail (iekdensity_<case>_stats.csv), and the treatment effect
# and graph note must equal Stata's (iekdensity_<case>_effect.csv, _note.txt).

d <- sample_data()

iekdensity_cases <- list(
  binary = list(by = "tmt", args = list(d, "consumption", by = "tmt")),
  multi_mean = list(by = "treatment",
                    args = list(d, "consumption", by = "treatment", stat = "mean")),
  binary_effect = list(by = "tmt",
                       args = list(d, "consumption", by = "tmt", stat = "median",
                                   effect = TRUE, absorb = "district",
                                   regressionoptions = "vce(cluster village)")),
  multi_effect = list(by = "treatment",
                      args = list(d, "consumption", by = "treatment", stat = "p50",
                                  effect = TRUE, control = 0, absorb = "district",
                                  regressionoptions = "cluster(village)")),
  weights = list(by = "tmt",
                 args = list(d, "income", by = "tmt", subset = quote(district <= 4),
                             weights = "sample_wt", weight_type = "aw", stat = "mean",
                             statstyle = "lpattern(solid) lwidth(thick)",
                             color = c("eltblue", "edkblue"), effect = TRUE,
                             effectformat = "%9.2f", regressionoptions = "robust",
                             kdensityoptions = "kernel(gaussian) n(100)"))
)

rel_diff <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

for (case in names(iekdensity_cases)) {
  test_that(paste("iekdensity matches Stata:", case), {
    f <- file.path(withr_tempdir(), "k.png")
    res <- do.call(iekdensity, c(iekdensity_cases[[case]]$args, list(save = f)))
    expect_true(file.exists(f))

    s <- utils::read.csv(stata_ref(paste0("iekdensity_", case, "_dens.csv")))
    expect_identical(as.numeric(res$densities$group), as.numeric(s$group))
    expect_lt(rel_diff(res$densities$x, s$x), 1e-8)
    expect_lt(rel_diff(res$densities$density, s$density), 1e-8)
    bw <- unique(s[c("group", "bwidth")])
    expect_equal(res$bandwidths$bwidth, bw$bwidth, tolerance = 1e-8)

    st <- utils::read.csv(stata_ref(paste0("iekdensity_", case, "_stats.csv")))
    if (!is.null(res$stats)) {
      expect_equal(res$stats$value, st[[res$stats$stat[1]]], tolerance = 1e-8)
    }

    if (!is.null(res$effect)) {
      e <- utils::read.csv(stata_ref(paste0("iekdensity_", case, "_effect.csv")),
                           na.strings = ".")
      e <- e[!grepl("^0b[.]|^_cons$", e$term), ]
      expect_equal(res$effect$beta, e$b, tolerance = 1e-8)
      expect_equal(res$effect$se, e$se, tolerance = 1e-8)
      expect_equal(res$effect$pvalue, e$p, tolerance = 1e-8)
      expect_equal(res$N, e$N[1])
      expect_equal(res$fit$df_r, e$df_r[1])
      expect_identical(res$note,
                       readLines(stata_ref(paste0("iekdensity_", case, "_note.txt"))))
    }
  })
}

test_that("every statistic of summarize, detail matches Stata", {
  st <- utils::read.csv(stata_ref("iekdensity_multi_mean_stats.csv"))
  stats <- c("mean", "min", "max", "p1", "p5", "p10", "p25", "p50", "p75", "p90",
             "p95", "p99")
  for (i in seq_len(nrow(st))) {
    x <- d$consumption[d$treatment == st$group[i] & !is.na(d$consumption)]
    r <- vapply(stats, function(k) iekdensity_stat(x, k), numeric(1))
    expect_equal(unname(r), unname(unlist(st[i, stats])), tolerance = 1e-12)
  }
})

test_that("kdensityoptions are parsed as in Stata", {
  k <- iekdensity_parse_kopts("epan2 bw(250) n(50)")
  expect_identical(k, list(kernel = "epan2", bwidth = 250, n = 50L))
  expect_identical(iekdensity_parse_kopts(list(kernel = "gau"))$kernel, "gaussian")
  expect_identical(iekdensity_kernel_name("ep"), "epanechnikov")
  expect_identical(iekdensity_kernel_name("epan"), "epanechnikov")
  expect_error(iekdensity_kernel_name("e"), "Invalid kernel")
  expect_warning(iekdensity_parse_kopts("lwidth(thick)"), "not supported")
  res <- iekdensity(d, "age", by = "tmt", kdensityoptions = "epan2 bw(3) n(40)",
                    save = file.path(withr_tempdir(), "k.png"))
  expect_equal(nrow(res$densities), 80L)
  expect_equal(unique(res$bandwidths$bwidth), 3)
})

test_that("iekdensity draws on the open device and saves PDF files", {
  td <- withr_tempdir()
  pdf_file <- file.path(td, "device.pdf")
  grDevices::pdf(pdf_file)
  res <- iekdensity(d, "consumption", by = "treatment", stat = "p75")
  grDevices::dev.off()
  expect_gt(file.size(pdf_file), 0)
  expect_equal(nrow(res$stats), 3L)
  f <- file.path(td, "k.pdf")
  iekdensity(d, "consumption", by = "tmt", effect = TRUE, save = f)
  expect_true(file.exists(f))
})

test_that("iekdensity input errors", {
  f <- file.path(withr_tempdir(), "k.png")
  expect_error(iekdensity(d, "consumption"), "by")
  expect_error(iekdensity(d, "district_name", by = "tmt", save = f), "numeric")
  expect_error(iekdensity(d, "consumption", by = "district_name", save = f),
               "not a numeric variable")
  d2 <- d
  d2$half <- d2$tmt / 2
  expect_error(iekdensity(d2, "consumption", by = "half", save = f),
               "not a categorical variable")
  expect_error(iekdensity(d, "consumption", by = "tmt", color = "navy", save = f),
               "smaller than the number")
  expect_error(iekdensity(d, "consumption", by = "tmt", color = c("navy", "red", "blue"),
                          save = f), "higher than the number")
  expect_error(iekdensity(d, "consumption", by = "tmt", control = 5, save = f),
               "is not used in by")
  expect_error(iekdensity(d, "consumption", by = "tmt", absorb = "district", save = f),
               "requires the option effect")
  expect_error(iekdensity(d, "consumption", by = "tmt", regressionoptions = "robust",
                          save = f), "requires the option effect")
  expect_error(iekdensity(d, "consumption", by = "treatment", effect = TRUE, save = f),
               "control")
  d2$arm12 <- d2$tmt + 1
  expect_error(iekdensity(d2, "consumption", by = "arm12", effect = TRUE, save = f),
               "not a 0/1 dummy")
  expect_error(iekdensity(d, "consumption", by = "tmt", stat = "p33", save = f),
               "cannot be shown")
  expect_error(iekdensity(d, "consumption", by = "tmt", statstyle = "lpattern(dash)",
                          save = f), "requires the option stat")
  expect_error(iekdensity(d, "consumption", by = "tmt", effect = TRUE,
                          effectformat = "%9.3t", save = f), "not allowed")
  expect_error(iekdensity(d, "consumption", by = "tmt", effect = TRUE,
                          regressionoptions = "noconstant", save = f), "not supported")
  expect_error(iekdensity(d, "consumption", by = "tmt", weights = "sample_wt",
                          weight_type = "iw", save = f), "twoway kdensity")
})
