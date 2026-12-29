# Builds the synthetic example data shipped with the package.
#
# ie_sample: a household survey baseline from a cluster-randomised trial
#            with three arms assigned at the village level within districts.
# ie_panel:  the same households observed at baseline and endline.
#
# The data are simulated; no real survey records are used. The CSV copies in
# inst/extdata are the files the Stata validation do-files read, so both
# languages run on identical inputs.
#
# Run from the package root: Rscript data-raw/make_sample.R

set.seed(20261228)

n_vill <- 60L
hh_per_vill <- 10L
n <- n_vill * hh_per_vill

village <- rep(seq_len(n_vill), each = hh_per_vill)
district <- as.integer(ceiling(village / 10))

# Village-level assignment within district: 4 control, 3 + 3 treated villages
arm_by_village <- unlist(lapply(split(seq_len(n_vill), ceiling(seq_len(n_vill) / 10)),
  function(v) sample(c(0L, 0L, 0L, 0L, 1L, 1L, 1L, 2L, 2L, 2L))))
treatment <- arm_by_village[village]

vill_shock <- rnorm(n_vill, 0, 0.3)[village]
dist_shock <- c(-0.2, -0.1, 0, 0.1, 0.2, 0.3)[district]

female <- rbinom(n, 1, 0.48)
age <- round(pmin(pmax(rnorm(n, 41, 12), 18), 85))
educ_years <- pmin(pmax(round(rnorm(n, 7 + 0.5 * dist_shock * 10, 3.5)), 0), 18)
hh_size <- pmin(pmax(rpois(n, 4.5), 1), 14)
income <- round(exp(7.5 + 0.06 * educ_years + vill_shock + dist_shock + rnorm(n, 0, 0.6)), 1)
land_ha <- round(pmax(rgamma(n, 2, 1.5) + 0.2 * dist_shock, 0), 2)
has_phone <- rbinom(n, 1, plogis(-0.5 + 0.12 * educ_years + 0.1 * (treatment == 1)))
consumption <- round(0.6 * income + rnorm(n, 300, 150), 1)
sample_wt <- round(runif(n, 0.5, 3), 3)

# Item non-response
age[sample(n, 12)] <- NA
income[sample(n, 18)] <- NA
land_ha[sample(n, 9)] <- NA

district_name <- c("Alto", "Bajo", "Centro", "Delta", "Este", "Oeste")[district]

ie_sample <- data.frame(
  hhid = seq_len(n), village = village, district = district,
  district_name = district_name, treatment = treatment,
  tmt = as.integer(treatment > 0), female = female, age = age,
  educ_years = educ_years, hh_size = hh_size, income = income,
  land_ha = land_ha, has_phone = has_phone, consumption = consumption,
  sample_wt = sample_wt
)

# Endline outcomes with a treatment effect for the panel
endline_income <- round(income * exp(0.05 + 0.12 * (treatment > 0) + rnorm(n, 0, 0.3)), 1)
endline_cons <- round(consumption + 40 + 60 * (treatment > 0) + rnorm(n, 0, 120), 1)
endline_phone <- pmax(has_phone, rbinom(n, 1, 0.1 + 0.1 * (treatment > 0)))

ie_panel <- data.frame(
  hhid = rep(seq_len(n), 2L), village = rep(village, 2L),
  district = rep(district, 2L), treatment = rep(treatment, 2L),
  tmt = rep(as.integer(treatment > 0), 2L),
  round = rep(c(0L, 1L), each = n),
  income = c(income, endline_income),
  consumption = c(consumption, endline_cons),
  has_phone = c(has_phone, endline_phone)
)
ie_panel <- ie_panel[order(ie_panel$hhid, ie_panel$round), ]
rownames(ie_panel) <- NULL

dir.create("inst/extdata", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(ie_sample, "inst/extdata/ie_sample.csv", row.names = FALSE, na = "")
utils::write.csv(ie_panel, "inst/extdata/ie_panel.csv", row.names = FALSE, na = "")

# Labels follow the haven convention so they survive conversion to .dta
lab <- function(x, label, labels = NULL) {
  attr(x, "label") <- label
  if (!is.null(labels)) attr(x, "labels") <- labels
  x
}
arms <- c("Control" = 0L, "Treatment A" = 1L, "Treatment B" = 2L)

ie_sample$hhid <- lab(ie_sample$hhid, "Household ID")
ie_sample$village <- lab(ie_sample$village, "Village ID (cluster)")
ie_sample$district <- lab(ie_sample$district, "District (stratum)")
ie_sample$district_name <- lab(ie_sample$district_name, "District name")
ie_sample$treatment <- lab(ie_sample$treatment, "Treatment arm", arms)
ie_sample$tmt <- lab(ie_sample$tmt, "Any treatment", c("Control" = 0L, "Treatment" = 1L))
ie_sample$female <- lab(ie_sample$female, "Respondent is female")
ie_sample$age <- lab(ie_sample$age, "Respondent age (years)")
ie_sample$educ_years <- lab(ie_sample$educ_years, "Years of education")
ie_sample$hh_size <- lab(ie_sample$hh_size, "Household size")
ie_sample$income <- lab(ie_sample$income, "Monthly income (USD)")
ie_sample$land_ha <- lab(ie_sample$land_ha, "Land owned (ha)")
ie_sample$has_phone <- lab(ie_sample$has_phone, "Owns a mobile phone")
ie_sample$consumption <- lab(ie_sample$consumption, "Monthly consumption (USD)")
ie_sample$sample_wt <- lab(ie_sample$sample_wt, "Sampling weight")

ie_panel$hhid <- lab(ie_panel$hhid, "Household ID")
ie_panel$village <- lab(ie_panel$village, "Village ID (cluster)")
ie_panel$district <- lab(ie_panel$district, "District (stratum)")
ie_panel$treatment <- lab(ie_panel$treatment, "Treatment arm", arms)
ie_panel$tmt <- lab(ie_panel$tmt, "Any treatment", c("Control" = 0L, "Treatment" = 1L))
ie_panel$round <- lab(ie_panel$round, "Survey round", c("Baseline" = 0L, "Endline" = 1L))
ie_panel$income <- lab(ie_panel$income, "Monthly income (USD)")
ie_panel$consumption <- lab(ie_panel$consumption, "Monthly consumption (USD)")
ie_panel$has_phone <- lab(ie_panel$has_phone, "Owns a mobile phone")

dir.create("data", showWarnings = FALSE)
save(ie_sample, file = "data/ie_sample.rda", compress = "xz")
save(ie_panel, file = "data/ie_panel.rda", compress = "xz")
