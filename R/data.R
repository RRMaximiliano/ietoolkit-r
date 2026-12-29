#' Synthetic baseline survey from a cluster-randomised trial
#'
#' Simulated household data from a trial with three arms assigned at the
#' village level within districts. The data are used in the examples and in
#' the validation against Stata; the identical CSV file is at
#' `system.file("extdata", "ie_sample.csv", package = "ietoolkit")`.
#' Variables carry `label` attributes and the arm variables carry `labels`
#' attributes, in the format used by the haven package.
#'
#' @format A data frame with 600 rows and 15 variables:
#' \describe{
#'   \item{hhid}{Household ID.}
#'   \item{village}{Village ID, the unit of randomisation (60 villages).}
#'   \item{district}{District, the randomisation stratum (6 districts).}
#'   \item{district_name}{District name (character).}
#'   \item{treatment}{Treatment arm: 0 Control, 1 Treatment A, 2 Treatment B.}
#'   \item{tmt}{Any treatment: 0 Control, 1 Treatment.}
#'   \item{female}{Respondent is female (0/1).}
#'   \item{age}{Respondent age in years (12 missing).}
#'   \item{educ_years}{Years of education.}
#'   \item{hh_size}{Household size.}
#'   \item{income}{Monthly income in USD (18 missing).}
#'   \item{land_ha}{Land owned in hectares (9 missing).}
#'   \item{has_phone}{Owns a mobile phone (0/1).}
#'   \item{consumption}{Monthly consumption in USD.}
#'   \item{sample_wt}{Sampling weight.}
#' }
#' @source Simulated with `data-raw/make_sample.R`.
"ie_sample"

#' Synthetic two-round panel from a cluster-randomised trial
#'
#' The households in [ie_sample] observed at baseline (`round = 0`) and
#' endline (`round = 1`), with a positive treatment effect at endline. The
#' identical CSV file is at
#' `system.file("extdata", "ie_panel.csv", package = "ietoolkit")`.
#'
#' @format A data frame with 1,200 rows and 9 variables: `hhid`, `village`,
#'   `district`, `treatment`, `tmt`, `round` (0 Baseline, 1 Endline),
#'   `income`, `consumption` and `has_phone`.
#' @source Simulated with `data-raw/make_sample.R`.
"ie_panel"
