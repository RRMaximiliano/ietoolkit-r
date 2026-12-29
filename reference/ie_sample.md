# Synthetic baseline survey from a cluster-randomised trial

Simulated household data from a trial with three arms assigned at the
village level within districts. The data are used in the examples and in
the validation against Stata; the identical CSV file is at
`system.file("extdata", "ie_sample.csv", package = "ietoolkit")`.
Variables carry `label` attributes and the arm variables carry `labels`
attributes, in the format used by the haven package.

## Usage

``` r
ie_sample
```

## Format

A data frame with 600 rows and 15 variables:

- hhid:

  Household ID.

- village:

  Village ID, the unit of randomisation (60 villages).

- district:

  District, the randomisation stratum (6 districts).

- district_name:

  District name (character).

- treatment:

  Treatment arm: 0 Control, 1 Treatment A, 2 Treatment B.

- tmt:

  Any treatment: 0 Control, 1 Treatment.

- female:

  Respondent is female (0/1).

- age:

  Respondent age in years (12 missing).

- educ_years:

  Years of education.

- hh_size:

  Household size.

- income:

  Monthly income in USD (18 missing).

- land_ha:

  Land owned in hectares (9 missing).

- has_phone:

  Owns a mobile phone (0/1).

- consumption:

  Monthly consumption in USD.

- sample_wt:

  Sampling weight.

## Source

Simulated with `data-raw/make_sample.R`.
