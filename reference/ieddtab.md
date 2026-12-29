# Difference-in-differences tables

`ieddtab()` is the R port of the Stata command `ieddtab`. For each
outcome variable it runs the difference-in-differences regression and
reports the baseline means of the control and treatment groups, the
first difference (the change between the two periods) in each group and
the second difference (the difference-in-differences coefficient). It
reproduces the regressions, variance estimators, the result matrix
`r(ieddtabResults)`, the table shown in the Stata Results window and the
LaTeX file written by `savetex()` of the Stata command (ietoolkit 7.5).

## Usage

``` r
ieddtab(
  data,
  varlist,
  time,
  treatment,
  covariates = NULL,
  vce = NULL,
  cluster = NULL,
  weights = NULL,
  weight_type = "aweight",
  starlevels = c(0.1, 0.05, 0.01),
  stardrop = FALSE,
  rowlabtype = NULL,
  rowlabtext = NULL,
  errortype = NULL,
  format = NULL,
  onerow = FALSE,
  addnotes = NULL,
  nonotes = FALSE,
  savetex = NULL,
  replace = FALSE,
  texdocument = FALSE,
  texcaption = NULL,
  texlabel = NULL,
  texnotewidth = NULL,
  texvspace = NULL,
  nonumbers = FALSE,
  subset = NULL,
  reps = 50L,
  seed = NULL
)
```

## Arguments

- data:

  A data frame.

- varlist:

  Character vector of numeric outcome variables.

- time:

  Name of the time dummy (0 baseline, 1 follow-up).

- treatment:

  Name of the treatment dummy (0 control, 1 treatment).

- covariates:

  Character vector of covariates included in the first and second
  difference regressions. Use `"i.var"` (or a factor or character
  column) for indicator sets with the lowest level as base, like Stata's
  `i.var`.

- vce:

  Variance estimator: `NULL` (OLS), `"robust"`, `"cluster"` (with
  `cluster`), `"cluster varname"` as in Stata, or `"bootstrap"`.

- cluster:

  Name of the cluster variable when `vce = "cluster"`.

- weights:

  Name of a weight variable, or a numeric vector.

- weight_type:

  One of `"aweight"`, `"fweight"`, `"pweight"` or `"iweight"` (Stata
  abbreviations are accepted).

- starlevels:

  Three significance levels in strictly descending order.

- stardrop:

  Do not add significance stars and drop the note on them.

- rowlabtype:

  `"varname"` (default) or `"varlab"` to use variable labels (the
  `label` attribute) as row titles.

- rowlabtext:

  Row titles, as a Stata label string
  (`"income Income @ consumption Consumption"`) or a named vector
  (`c(income = "Income")`).

- errortype:

  `"se"` (default) for standard errors, `"sd"` for standard deviations
  or `"errhide"` to show no errors.

- format:

  Stata display format for all statistics other than the numbers of
  observations and clusters, such as `"%9.2f"` (default) or `"%12.3fc"`.
  Only `f`, `fc`, `g`, `gc` and `e` formats are allowed.

- onerow:

  Show the numbers of observations (and clusters) in one row at the
  bottom of the LaTeX table. They must be the same for all outcomes.

- addnotes:

  Text added before the automatic note.

- nonotes:

  Suppress the automatic note.

- savetex:

  Path of a LaTeX file to write the table to. Without an extension
  `.tex` is added; only `.tex` and `.txt` are allowed.

- replace:

  Overwrite an existing file.

- texdocument:

  Write a stand-alone LaTeX document.

- texcaption, texlabel:

  LaTeX caption and label (used with `texdocument = TRUE`).

- texnotewidth:

  Width of the LaTeX note as a multiple of `\textwidth`.

- texvspace:

  Space between rows in the LaTeX table, a number followed by one of
  `cm`, `mm`, `pt`, `in`, `ex` or `em`. Default `"3ex"`.

- nonumbers:

  Omit the column numbers from the LaTeX table header.

- subset:

  Optional logical expression evaluated in `data`, the equivalent of
  Stata's `if`.

- reps, seed:

  Replications and seed for `vce = "bootstrap"`.

## Value

An object of class `ieddtab`: a list with the result matrix
`ieddtabResults` (one row per outcome and the 31 columns of Stata's
`r(ieddtabResults)`; statistics that do not apply, such as the number of
clusters without clustering, are `NA`), the `note`, the table as shown
in the Stata Results window (`window`), the lines of the LaTeX file
(`tex`, when `savetex` is used) and the call. The object prints as the
Results-window table followed by the note.

## Estimation

For each outcome `y` the second difference comes from
`reg y treatment time treatment*time covariates [weights], vce()`; the
reported coefficient is the one on the interaction. The observations
used in that regression define the sample of every other statistic in
the row. The first differences are the coefficients on `time` in
`reg y time covariates if treatment == 0` (control) and
`if treatment == 1` (treatment). The four group means come from
`mean y if treatment == a & time == b`. The means use clustered or
bootstrapped errors when `vce` asks for them, but never robust errors,
as in Stata. Robust errors use the HC1 correction and clustered errors
use Stata's `(N-1)/(N-k) * G/(G-1)` correction with `G - 1` degrees of
freedom. With `errortype = "sd"` the error shown is the standard error
times the square root of the number of observations of that estimation.

## Differences from the Stata command

`in` is not supported; use `subset`. With `nonotes = TRUE` and no
`addnotes`, Stata 7.5 stops with `option note() required` when
`savetex()` is used; `ieddtab()` stops with an explanatory error in the
same case. With `vce = "bootstrap"` the results depend on random draws
and cannot reproduce Stata's. General (`g`) display formats are
approximated.

## Examples

``` r
dd <- ieddtab(ie_panel, c("income", "consumption"), time = "round",
              treatment = "tmt", vce = "cluster village")
dd
#> +-------------------------------------------------------------------------------------------+
#> |             |           Control           |          Treatment          |  Difference-in  |
#> |             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
#> |             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
#> |             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
#> |             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
#> | Variable    |    N       |     N          |    N       |     N          |     N           |
#> |-------------+------------+----------------+------------+----------------+-----------------|
#> | income      |   3677.45  |      312.52*   |   3780.41  |      814.86*** |       502.34**  |
#> |             |   (360.41) |     (180.88)   |   (219.32) |      (96.10)   |      (202.59)   |
#> |             |        24  |          24    |        36  |          36    |           60    |
#> |             |       234  |         468    |       348  |         696    |         1164    |
#> | consumption |   2548.15  |       44.71*** |   2565.97  |       99.78*** |        55.06*** |
#> |             |   (218.46) |       (9.33)   |   (132.95) |       (7.48)   |       (11.84)   |
#> |             |        24  |          24    |        36  |          36    |           60    |
#> |             |       240  |         480    |       360  |         720    |         1200    |
#> +-------------------------------------------------------------------------------------------+
#> The baseline means only include observations not omitted in the 1st and 2nd
#> differences. The number of observations in the 1st and 2nd differences includes
#> both baseline and follow-up observations. ***, **, and * indicate significance
#> at the .01, .05, and .1 percent critical level. All columns display standard
#> errors clustered at variable village.
dd$ieddtabResults["income", c("2D", "2D_err", "2D_N", "2D_clus")]
#>        2D    2D_err      2D_N   2D_clus 
#>  502.3400  202.5852 1164.0000   60.0000 
```
