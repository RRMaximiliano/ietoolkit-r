# ieddtab: difference-in-differences tables

[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
estimates a difference-in-differences regression for each outcome
variable and reports it in one table row together with its components:
the baseline means of the control and treatment groups, the first
difference (the change from baseline to follow-up) within each group,
and the second difference, which is the coefficient on the interaction
of the time and treatment dummies. It reproduces the regressions,
variance estimators, the result matrix `r(ieddtabResults)`, the table
that Stata prints in the Results window and the LaTeX file of the Stata
command `ieddtab` (ietoolkit 7.5).

All statistics in a row use the observations of that row’s
difference-in-differences regression, so an observation with a missing
outcome, covariate, weight or cluster identifier is excluded from the
baseline means and the first differences as well. The baseline means use
clustered errors when `vce` asks for them, but never robust errors. This
is how the Stata command works, and
[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
does the same.

Each example below shows the Stata call on the left and the equivalent R
call on the right, each with the table it prints. The Stata tables are
taken from the logs Stata wrote when the validation do-file ran; the R
tables are computed when this page is built. The green box under each
example reports the comparison of every value in the result matrix,
every line of the printed table and every line of the LaTeX file, apart
from the comment lines at the top of the file, which name the program
that wrote it. Both languages read the same file,
`inst/extdata/ie_panel.csv`, a simulated two-round panel of the
households in a cluster-randomised trial.

## Argument names

The R arguments keep the Stata option names. Options that are flags in
Stata are logical arguments in R (`onerow = TRUE`), `if` becomes
`subset`, and weights are given as a column name plus a type.

| Stata | R |
|----|----|
| `ieddtab y1 y2, time(t) treatment(d)` | `ieddtab(data, c("y1", "y2"), time = "t", treatment = "d")` |
| `if district <= 4` | `subset = district <= 4` |
| `[aw = w]`, `[pw = w]`, `[fw = w]`, `[iw = w]` | `weights = "w", weight_type = "aw"` (or `"pw"`, `"fw"`, `"iw"`) |
| `vce(cluster village)` | `vce = "cluster", cluster = "village"` or `vce = "cluster village"` |
| `covariates(x i.district)` | `covariates = c("x", "i.district")` |
| `rowlabtext("y1 Label 1 @@ y2 Label 2")` | the same string, or `rowlabtext = c(y1 = "Label 1", y2 = "Label 2")` |
| `r(ieddtabResults)` | `res$ieddtabResults` |

## Data

The examples use a few variables that the validation do-file adds to the
panel: integer weights, non-integer importance weights, a covariate with
missing values, an outcome without a variable label and a cluster
identifier with missing values.

Stata

``` ie-code
ie_load panel
gen double wt  = 1 + mod(hhid, 4)
gen double iwt = 0.5 + mod(hhid, 5) / 4
gen double hhsize = 2 + mod(hhid * 7, 9)
replace hhsize = . if mod(hhid, 37) == 0
gen double cons_k = consumption / 1000
gen double village_m = village
replace village_m = . if village == 3
```

R

``` ie-code
d <- ie_panel
d$wt <- 1 + d$hhid %% 4
d$iwt <- 0.5 + (d$hhid %% 5) / 4
d$hhsize <- 2 + (d$hhid * 7) %% 9
d$hhsize[d$hhid %% 37 == 0] <- NA
d$cons_k <- as.vector(d$consumption) / 1000
d$village_m <- d$village
d$village_m[d$village == 3] <- NA
```

## Example 1: default table

The automatic note below the table describes the sample and the
significance levels. Income has missing values, so its row has fewer
observations than the other two.

Stata

``` ie-code
ieddtab income consumption has_phone, ///
  time(round) treatment(tmt) savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3677.45  |      312.52    |   3780.41  |      814.86*** |       502.34    |
|             |   (203.36) |     (327.87)   |   (141.91) |     (240.15)   |      (397.55)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2548.15  |       44.71    |   2565.97  |       99.78    |        55.06    |
|             |   (121.06) |     (170.81)   |    (83.84) |     (119.18)   |      (201.87)   |
|             |       240  |         480    |       360  |         720    |         1200    |
| has_phone   |      0.59  |        0.04    |      0.60  |        0.09**  |         0.05    |
|             |     (0.03) |       (0.04)   |     (0.03) |       (0.04)   |        (0.06)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption", "has_phone"),
        time = "round", treatment = "tmt",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3677.45  |      312.52    |   3780.41  |      814.86*** |       502.34    |
|             |   (203.36) |     (327.87)   |   (141.91) |     (240.15)   |      (397.55)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2548.15  |       44.71    |   2565.97  |       99.78    |        55.06    |
|             |   (121.06) |     (170.81)   |    (83.84) |     (119.18)   |      (201.87)   |
|             |       240  |         480    |       360  |         720    |         1200    |
| has_phone   |      0.59  |        0.04    |      0.60  |        0.09**  |         0.05    |
|             |     (0.03) |       (0.04)   |     (0.03) |       (0.04)   |        (0.06)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 93 values in r(ieddtabResults) compared;
largest relative difference 1.1e-13; printed table identical line by
line; LaTeX file identical line by line.

## Example 2: covariates, robust errors and standard deviations

With `errortype = "sd"` each error is the standard error multiplied by
the square root of the number of observations in that estimation. The
covariate `hhsize` has missing values, which removes those households
from every statistic in the row.

Stata

``` ie-code
ieddtab income consumption, time(round) ///
  treatment(tmt) covariates(hhsize i.district) ///
  vce(robust) errortype(sd) rowlabtype(varlab) ///
  starlevels(.05 .01 .001) savetex("did.tex")
```

``` ie-out
+---------------------------------------------------------------------------------------------------------+
|                           |           Control           |          Treatment          |  Difference-in  |
|                           |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                           |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                           |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
| Variable                  |    N       |     N          |    N       |     N          |     N           |
|---------------------------+------------+----------------+------------+----------------+-----------------|
| Monthly income (USD)      |   3721.42  |      306.33    |   3796.86  |      812.20*** |       505.86    |
|                           |  (3145.57) |    (6831.75)   |  (2671.04) |    (6240.65)   |    (13538.13)   |
|                           |       227  |         454    |       339  |         678    |         1132    |
| Monthly consumption (USD) |   2575.68  |       45.23    |   2573.68  |       98.93    |        53.70    |
|                           |  (1894.46) |    (3493.06)   |  (1604.71) |    (3149.17)   |     (6953.75)   |
|                           |       233  |         466    |       351  |         702    |         1168    |
+---------------------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        covariates = c("hhsize", "i.district"),
        vce = "robust", errortype = "sd",
        rowlabtype = "varlab",
        starlevels = c(.05, .01, .001),
        savetex = "did.tex")
```

``` ie-out
+---------------------------------------------------------------------------------------------------------+
|                           |           Control           |          Treatment          |  Difference-in  |
|                           |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                           |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                           |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
| Variable                  |    N       |     N          |    N       |     N          |     N           |
|---------------------------+------------+----------------+------------+----------------+-----------------|
| Monthly income (USD)      |   3721.42  |      306.33    |   3796.86  |      812.20*** |       505.86    |
|                           |  (3145.57) |    (6831.75)   |  (2671.04) |    (6240.65)   |    (13538.13)   |
|                           |       227  |         454    |       339  |         678    |         1132    |
| Monthly consumption (USD) |   2575.68  |       45.23    |   2573.68  |       98.93    |        53.70    |
|                           |  (1894.46) |    (3493.06)   |  (1604.71) |    (3149.17)   |     (6953.75)   |
|                           |       233  |         466    |       351  |         702    |         1168    |
+---------------------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 1.6e-13; printed table identical line by
line; LaTeX file identical line by line.

## Example 3: clustered errors with one row of observations

With `onerow = TRUE` the LaTeX table shows the numbers of observations
and clusters once, below the last outcome. This requires the same
numbers for every outcome.

Stata

``` ie-code
ieddtab consumption has_phone, time(round) ///
  treatment(tmt) vce(cluster village) onerow ///
  rowlabtext("consumption Consumption (USD) @@ has_phone Has a phone & more") ///
  savetex("did.tex")
```

``` ie-out
+--------------------------------------------------------------------------------------------------+
|                    |           Control           |          Treatment          |  Difference-in  |
|                    |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                    |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                    |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
|                    |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable           |    N       |     N          |    N       |     N          |     N           |
|--------------------+------------+----------------+------------+----------------+-----------------|
| Consumption (USD)  |   2548.15  |       44.71*** |   2565.97  |       99.78*** |        55.06*** |
|                    |   (218.46) |       (9.33)   |   (132.95) |       (7.48)   |       (11.84)   |
|                    |        24  |          24    |        36  |          36    |           60    |
|                    |       240  |         480    |       360  |         720    |         1200    |
| Has a phone & more |      0.59  |        0.04*** |      0.60  |        0.09*** |         0.05*** |
|                    |     (0.03) |       (0.01)   |     (0.03) |       (0.01)   |        (0.02)   |
|                    |        24  |          24    |        36  |          36    |           60    |
|                    |       240  |         480    |       360  |         720    |         1200    |
+--------------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("consumption", "has_phone"),
        time = "round", treatment = "tmt",
        vce = "cluster village", onerow = TRUE,
        rowlabtext = c(
          consumption = "Consumption (USD)",
          has_phone = "Has a phone & more"),
        savetex = "did.tex")
```

``` ie-out
+--------------------------------------------------------------------------------------------------+
|                    |           Control           |          Treatment          |  Difference-in  |
|                    |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                    |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                    |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
|                    |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable           |    N       |     N          |    N       |     N          |     N           |
|--------------------+------------+----------------+------------+----------------+-----------------|
| Consumption (USD)  |   2548.15  |       44.71*** |   2565.97  |       99.78*** |        55.06*** |
|                    |   (218.46) |       (9.33)   |   (132.95) |       (7.48)   |       (11.84)   |
|                    |        24  |          24    |        36  |          36    |           60    |
|                    |       240  |         480    |       360  |         720    |         1200    |
| Has a phone & more |      0.59  |        0.04*** |      0.60  |        0.09*** |         0.05*** |
|                    |     (0.03) |       (0.01)   |     (0.03) |       (0.01)   |        (0.02)   |
|                    |        24  |          24    |        36  |          36    |           60    |
|                    |       240  |         480    |       360  |         720    |         1200    |
+--------------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 2.6e-12; printed table identical line by
line; LaTeX file identical line by line.

## Example 4: missing cluster identifiers

Observations without a cluster identifier are dropped from the
regression and therefore from every statistic in the row.

Stata

``` ie-code
ieddtab income consumption, time(round) ///
  treatment(tmt) vce(cluster village_m) ///
  covariates(hhsize) savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3721.42  |      306.33    |   3809.12  |      805.68*** |       499.34**  |
|             |   (368.93) |     (187.29)   |   (226.77) |      (98.80)   |      (209.33)   |
|             |        24  |          24    |        35  |          35    |           59    |
|             |       227  |         454    |       329  |         658    |         1112    |
| consumption |   2575.68  |       45.23*** |   2578.64  |      100.44*** |        55.21*** |
|             |   (223.16) |       (9.23)   |   (136.98) |       (7.41)   |       (11.72)   |
|             |        24  |          24    |        35  |          35    |           59    |
|             |       233  |         466    |       341  |         682    |         1148    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        vce = "cluster", cluster = "village_m",
        covariates = "hhsize",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3721.42  |      306.33    |   3809.12  |      805.68*** |       499.34**  |
|             |   (368.93) |     (187.29)   |   (226.77) |      (98.80)   |      (209.33)   |
|             |        24  |          24    |        35  |          35    |           59    |
|             |       227  |         454    |       329  |         658    |         1112    |
| consumption |   2575.68  |       45.23*** |   2578.64  |      100.44*** |        55.21*** |
|             |   (223.16) |       (9.23)   |   (136.98) |       (7.41)   |       (11.72)   |
|             |        24  |          24    |        35  |          35    |           59    |
|             |       233  |         466    |       341  |         682    |         1148    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 9.8e-13; printed table identical line by
line; LaTeX file identical line by line.

## Example 5: analytic and probability weights

Stata

``` ie-code
ieddtab income consumption [aw = wt], ///
  time(round) treatment(tmt) vce(robust) ///
  format(%12.3fc) savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      | 3,666.650  |     347.958    | 3,807.568  |     806.392*** |      458.434    |
|             |  (195.685) |    (360.582)   |  (144.459) |    (267.343)   |     (448.802)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption | 2,560.456  |      42.031    | 2,586.055  |     101.338    |       59.307    |
|             |  (116.913) |    (177.743)   |   (85.167) |    (134.923)   |     (223.115)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        weights = "wt", weight_type = "aw",
        vce = "robust", format = "%12.3fc",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      | 3,666.650  |     347.958    | 3,807.568  |     806.392*** |      458.434    |
|             |  (195.685) |    (360.582)   |  (144.459) |    (267.343)   |     (448.802)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption | 2,560.456  |      42.031    | 2,586.055  |     101.338    |       59.307    |
|             |  (116.913) |    (177.743)   |   (85.167) |    (134.923)   |     (223.115)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 9.0e-14; printed table identical line by
line; LaTeX file identical line by line.

Stata

``` ie-code
ieddtab income consumption has_phone ///
  [pw = wt], time(round) treatment(tmt) ///
  vce(cluster village) errortype(sd) ///
  savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3666.65  |      347.96*   |   3807.57  |      806.39*** |       458.43**  |
|             |  (5464.01) |    (4239.63)   |  (4128.39) |    (2494.94)   |     (7341.17)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2560.46  |       42.03*** |   2586.05  |      101.34*** |        59.31*** |
|             |  (3370.45) |     (197.90)   |  (2548.21) |     (194.20)   |      (397.09)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
| has_phone   |      0.58  |        0.04**  |      0.59  |        0.09*** |         0.05**  |
|             |     (0.57) |       (0.35)   |     (0.57) |       (0.41)   |        (0.76)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption", "has_phone"),
        time = "round", treatment = "tmt",
        weights = "wt", weight_type = "pw",
        vce = "cluster village", errortype = "sd",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3666.65  |      347.96*   |   3807.57  |      806.39*** |       458.43**  |
|             |  (5464.01) |    (4239.63)   |  (4128.39) |    (2494.94)   |     (7341.17)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2560.46  |       42.03*** |   2586.05  |      101.34*** |        59.31*** |
|             |  (3370.45) |     (197.90)   |  (2548.21) |     (194.20)   |      (397.09)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
| has_phone   |      0.58  |        0.04**  |      0.59  |        0.09*** |         0.05**  |
|             |     (0.57) |       (0.35)   |     (0.57) |       (0.41)   |        (0.76)   |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 93 values in r(ieddtabResults) compared;
largest relative difference 7.3e-13; printed table identical line by
line; LaTeX file identical line by line.

## Example 6: frequency and importance weights

With frequency weights the numbers of observations are sums of weights.
With importance weights, Stata’s `mean` reports the sum of the weights
without rounding as the number of observations of a group mean, and the
table shows it rounded to an integer;
[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
stores the same values.

Stata

``` ie-code
ieddtab income consumption [fw = wt], ///
  time(round) treatment(tmt) savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3666.65  |      347.96*   |   3807.57  |      806.39*** |       458.43*   |
|             |   (124.03) |     (208.86)   |    (91.34) |     (152.60)   |      (252.97)   |
|             |       581  |        1162    |       869  |        1738    |         2900    |
| consumption |   2560.46  |       42.03    |   2586.05  |      101.34    |        59.31    |
|             |    (73.85) |     (104.12)   |    (53.82) |      (76.48)   |      (126.49)   |
|             |       600  |        1200    |       900  |        1800    |         3000    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        weights = "wt", weight_type = "fw",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3666.65  |      347.96*   |   3807.57  |      806.39*** |       458.43*   |
|             |   (124.03) |     (208.86)   |    (91.34) |     (152.60)   |      (252.97)   |
|             |       581  |        1162    |       869  |        1738    |         2900    |
| consumption |   2560.46  |       42.03    |   2586.05  |      101.34    |        59.31    |
|             |    (73.85) |     (104.12)   |    (53.82) |      (76.48)   |      (126.49)   |
|             |       600  |        1200    |       900  |        1800    |         3000    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 3.7e-14; printed table identical line by
line; LaTeX file identical line by line.

Stata

``` ie-code
ieddtab income consumption [iw = iwt], ///
  time(round) treatment(tmt) covariates(hhsize) ///
  savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3788.63  |      279.16    |   3754.11  |      771.96*** |       492.80    |
|             |   (214.15) |     (336.12)   |   (140.06) |     (232.39)   |      (395.25)   |
|             |       225  |         450    |       340  |         679    |         1130    |
| consumption |   2612.93  |       44.19    |   2548.45  |       95.62    |        51.43    |
|             |   (127.23) |     (179.61)   |    (82.75) |     (117.68)   |      (205.49)   |
|             |       232  |         463    |       352  |         704    |         1168    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        weights = "iwt", weight_type = "iw",
        covariates = "hhsize",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3788.63  |      279.16    |   3754.11  |      771.96*** |       492.80    |
|             |   (214.15) |     (336.12)   |   (140.06) |     (232.39)   |      (395.25)   |
|             |       225  |         450    |       340  |         679    |         1130    |
| consumption |   2612.93  |       44.19    |   2548.45  |       95.62    |        51.43    |
|             |   (127.23) |     (179.61)   |    (82.75) |     (117.68)   |      (205.49)   |
|             |       232  |         463    |       352  |         704    |         1168    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 2.3e-13; printed table identical line by
line; LaTeX file identical line by line.

## Example 7: hidden errors, a sample restriction and a LaTeX document

Stata

``` ie-code
ieddtab consumption has_phone if district <= 4, ///
  time(round) treatment(tmt) errortype(errhide) ///
  onerow stardrop nonumbers texdocument ///
  texcaption("DiD 50% sample_A") texlabel(tab:did) ///
  texnotewidth(1.2) texvspace(2ex) ///
  addnotes("Districts 1 to 4 only.") ///
  savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| consumption |   2082.33  |       36.11    |   2422.84  |      106.34    |        70.23    |
|             |       160  |         320    |       240  |         480    |          800    |
| has_phone   |      0.61  |        0.04    |      0.59  |        0.09    |         0.05    |
|             |       160  |         320    |       240  |         480    |          800    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("consumption", "has_phone"),
        time = "round", treatment = "tmt",
        subset = district <= 4,
        errortype = "errhide", onerow = TRUE,
        stardrop = TRUE, nonumbers = TRUE,
        texdocument = TRUE,
        texcaption = "DiD 50% sample_A",
        texlabel = "tab:did", texnotewidth = 1.2,
        texvspace = "2ex",
        addnotes = "Districts 1 to 4 only.",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| consumption |   2082.33  |       36.11    |   2422.84  |      106.34    |        70.23    |
|             |       160  |         320    |       240  |         480    |          800    |
| has_phone   |      0.61  |        0.04    |      0.59  |        0.09    |         0.05    |
|             |       160  |         320    |       240  |         480    |          800    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 1.1e-13; printed table identical line by
line; LaTeX file identical line by line.

The LaTeX file of this example, as written by each program:

Stata

``` ie-out
%%% Table created in Stata by ieddtable (https://github.com/worldbank/ietoolkit)

\documentclass{article}

% ----- Preamble 
\usepackage[utf8]{inputenc}
\usepackage{adjustbox}
% ----- End of preamble 

 \begin{document}

\begin{table}[!htbp]
\centering
\caption{DiD 50\% sample\_A}
\label{tab:did}
\begin{adjustbox}{max width=\textwidth}
\begin{tabular}{@{\extracolsep{5pt}}lccccc}
\hline \hline \\[-1.8ex]
& \multicolumn{2}{c}{Control} & \multicolumn{2}{c}{Treatment}  & \multicolumn{1}{c}{Difference-in-differences} \\
& \multicolumn{1}{c}{Baseline} & \multicolumn{1}{c}{Difference} & \multicolumn{1}{c}{Baseline} & \multicolumn{1}{c}{Difference} & \multicolumn{1}{c}{} \\
Variable  & Mean  & Coef  & Mean  & Coef  & Coef \\
 \hline
      consumption   & 2082.33   & 36.11   & 2422.84   & 106.34   & 70.23    \rule{0pt}{2ex}\\
      has\_phone  & 0.61   & 0.04   & 0.59   & 0.09   & 0.05    \rule{0pt}{2ex}\\
N & 160 & 320 & 240 & 480 & 800 \\
\hline \hline \\[-1.8ex]
%%% This is the note. If it does not have the correct margins, use texnotewidth() option or change the number before '\textwidth' in line below to fit it to table size.
\multicolumn{6}{@{} p{1.2\textwidth}}
{\textit{Notes}: Districts 1 to 4 only. The baseline means only include observations not omitted in the 1st and 2nd differences. The number of observations in the 1st and 2nd differences includes both baseline and follow-up observations.}
\end{tabular}
\end{adjustbox}
\end{table}

\end{document}
```

R

``` ie-out
%%% Table created in R by ieddtab() of the ietoolkit package
%%% (port of the Stata command ieddtab, https://github.com/worldbank/ietoolkit)

\documentclass{article}

% ----- Preamble 
\usepackage[utf8]{inputenc}
\usepackage{adjustbox}
% ----- End of preamble 

 \begin{document}

\begin{table}[!htbp]
\centering
\caption{DiD 50\% sample\_A}
\label{tab:did}
\begin{adjustbox}{max width=\textwidth}
\begin{tabular}{@{\extracolsep{5pt}}lccccc}
\hline \hline \\[-1.8ex]
& \multicolumn{2}{c}{Control} & \multicolumn{2}{c}{Treatment}  & \multicolumn{1}{c}{Difference-in-differences} \\
& \multicolumn{1}{c}{Baseline} & \multicolumn{1}{c}{Difference} & \multicolumn{1}{c}{Baseline} & \multicolumn{1}{c}{Difference} & \multicolumn{1}{c}{} \\
Variable  & Mean  & Coef  & Mean  & Coef  & Coef \\
 \hline
      consumption   & 2082.33   & 36.11   & 2422.84   & 106.34   & 70.23    \rule{0pt}{2ex}\\
      has\_phone  & 0.61   & 0.04   & 0.59   & 0.09   & 0.05    \rule{0pt}{2ex}\\
N & 160 & 320 & 240 & 480 & 800 \\
\hline \hline \\[-1.8ex]
%%% This is the note. If it does not have the correct margins, use texnotewidth() option or change the number before '\textwidth' in line below to fit it to table size.
\multicolumn{6}{@{} p{1.2\textwidth}}
{\textit{Notes}: Districts 1 to 4 only. The baseline means only include observations not omitted in the 1st and 2nd differences. The number of observations in the 1st and 2nd differences includes both baseline and follow-up observations.}
\end{tabular}
\end{adjustbox}
\end{table}

\end{document}
```

## Example 8: hidden errors with all rows of observations

With `errortype = "errhide"` and without `onerow`, Stata declares six
columns in the LaTeX `tabular` environment but writes eleven cells per
row, so the file does not compile as intended.
[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
writes the same file.

Stata

``` ie-code
ieddtab income consumption, time(round) ///
  treatment(tmt) errortype(ERRHIDE) ///
  vce(cluster village) savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3677.45  |      312.52*   |   3780.41  |      814.86*** |       502.34**  |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2548.15  |       44.71*** |   2565.97  |       99.78*** |        55.06*** |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "consumption"),
        time = "round", treatment = "tmt",
        errortype = "ERRHIDE",
        vce = "cluster village",
        savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   Clusters |    Clusters    |   Clusters |    Clusters    |    Clusters     |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| income      |   3677.45  |      312.52*   |   3780.41  |      814.86*** |       502.34**  |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       234  |         468    |       348  |         696    |         1164    |
| consumption |   2548.15  |       44.71*** |   2565.97  |       99.78*** |        55.06*** |
|             |        24  |          24    |        36  |          36    |           60    |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 62 values in r(ieddtabResults) compared;
largest relative difference 2.6e-12; printed table identical line by
line; LaTeX file identical line by line.

## Example 9: no notes

The Stata command stops with the error `option note() required` when
`nonotes` is combined with `savetex()` and no `addnotes()`, because it
passes an empty note to an option of its LaTeX writer that must not be
empty.
[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
stops with an error in the same case. Without `savetex` the table is
shown without a note.

Stata

``` ie-code
ieddtab consumption, time(round) ///
  treatment(tmt) nonotes
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| consumption |   2548.15  |       44.71    |   2565.97  |       99.78    |        55.06    |
|             |   (121.06) |     (170.81)   |    (83.84) |     (119.18)   |      (201.87)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, "consumption",
        time = "round", treatment = "tmt",
        nonotes = TRUE)
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| consumption |   2548.15  |       44.71    |   2565.97  |       99.78    |        55.06    |
|             |   (121.06) |     (170.81)   |    (83.84) |     (119.18)   |      (201.87)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 31 values in r(ieddtabResults) compared;
largest relative difference 1.1e-13; printed table identical line by
line.

## Example 10: row titles and number formats

With `rowlabtype = "varlab"` Stata uses the variable label as the row
title and an empty title for a variable without a label. Stata stores
the titles in one string separated by `@@` and splits it again when it
writes the table. An empty title puts the split out of step, so that the
following rows get wrong titles: in the table below both `cons_k` and
`has_phone` are titled `@`.
[`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md)
reproduces this. Giving every row a title with `rowlabtext` avoids it.

Stata

``` ie-code
ieddtab income cons_k has_phone, time(round) ///
  treatment(tmt) rowlabtype(varlab) format(%9.3e) ///
  nonotes addnotes("Only a manual note.") ///
  savetex("did.tex")
```

``` ie-out
+----------------------------------------------------------------------------------------------------+
|                      |           Control           |          Treatment          |  Difference-in  |
|                      |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                      |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                      |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable             |    N       |     N          |    N       |     N          |     N           |
|----------------------+------------+----------------+------------+----------------+-----------------|
| Monthly income (USD) |  3.68e+03  |    3.13e+02    |  3.78e+03  |    8.15e+02*** |     5.02e+02    |
|                      | (2.03e+02) |   (3.28e+02)   | (1.42e+02) |   (2.40e+02)   |    (3.98e+02)   |
|                      |       234  |         468    |       348  |         696    |         1164    |
| @                    |  2.55e+00  |    4.47e-02    |  2.57e+00  |    9.98e-02    |     5.51e-02    |
|                      | (1.21e-01) |   (1.71e-01)   | (8.38e-02) |   (1.19e-01)   |    (2.02e-01)   |
|                      |       240  |         480    |       360  |         720    |         1200    |
| @                    |  5.88e-01  |    3.75e-02    |  5.97e-01  |    8.89e-02**  |     5.14e-02    |
|                      | (3.18e-02) |   (4.47e-02)   | (2.59e-02) |   (3.56e-02)   |    (5.69e-02)   |
|                      |       240  |         480    |       360  |         720    |         1200    |
+----------------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "cons_k", "has_phone"),
        time = "round", treatment = "tmt",
        rowlabtype = "varlab", format = "%9.3e",
        nonotes = TRUE,
        addnotes = "Only a manual note.",
        savetex = "did.tex")
```

``` ie-out
+----------------------------------------------------------------------------------------------------+
|                      |           Control           |          Treatment          |  Difference-in  |
|                      |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|                      |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|                      |   (SE)     |    (SE)        |   (SE)     |    (SE)        |    (SE)         |
| Variable             |    N       |     N          |    N       |     N          |     N           |
|----------------------+------------+----------------+------------+----------------+-----------------|
| Monthly income (USD) |  3.68e+03  |    3.13e+02    |  3.78e+03  |    8.15e+02*** |     5.02e+02    |
|                      | (2.03e+02) |   (3.28e+02)   | (1.42e+02) |   (2.40e+02)   |    (3.98e+02)   |
|                      |       234  |         468    |       348  |         696    |         1164    |
| @                    |  2.55e+00  |    4.47e-02    |  2.57e+00  |    9.98e-02    |     5.51e-02    |
|                      | (1.21e-01) |   (1.71e-01)   | (8.38e-02) |   (1.19e-01)   |    (2.02e-01)   |
|                      |       240  |         480    |       360  |         720    |         1200    |
| @                    |  5.88e-01  |    3.75e-02    |  5.97e-01  |    8.89e-02**  |     5.14e-02    |
|                      | (3.18e-02) |   (4.47e-02)   | (2.59e-02) |   (3.56e-02)   |    (5.69e-02)   |
|                      |       240  |         480    |       360  |         720    |         1200    |
+----------------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 93 values in r(ieddtabResults) compared;
largest relative difference 1.6e-14; printed table identical line by
line; LaTeX file identical line by line.

Numbers that do not fit the width of a fixed format are shown in
exponential notation, as Stata does; the standard deviation of the
second difference for income below is an example.

Stata

``` ie-code
ieddtab income cons_k has_phone, time(round) ///
  treatment(tmt) format(%9.4f) ///
  rowlabtext("has_phone Phone_owner @@ income Income 100%") ///
  starlevels(.2 .1 .05) vce(robust) errortype(sd) ///
  savetex("did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| Income 100% | 3677.4462  |    312.5244    | 3780.4141  |    814.8644*** |     502.3400    |
|             |(3110.8381) |  (7092.9688)   |(2647.3013) |  (6335.6941)   |    (1.39e+04)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| cons_k      |    2.5481  |      0.0447    |    2.5660  |      0.0998    |       0.0551    |
|             |   (1.8754) |     (3.7422)   |   (1.5908) |     (3.1978)   |      (7.2135)   |
|             |       240  |         480    |       360  |         720    |         1200    |
| Phone_owner |    0.5875  |      0.0375    |    0.5972  |      0.0889*** |       0.0514    |
|             |   (0.4933) |     (0.9785)   |   (0.4911) |     (0.9562)   |      (1.9790)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

R

``` ie-code
ieddtab(d, c("income", "cons_k", "has_phone"),
        time = "round", treatment = "tmt",
        format = "%9.4f",
        rowlabtext = "has_phone Phone_owner @@ income Income 100%",
        starlevels = c(.2, .1, .05), vce = "robust",
        errortype = "sd", savetex = "did.tex")
```

``` ie-out
+-------------------------------------------------------------------------------------------+
|             |           Control           |          Treatment          |  Difference-in  |
|             |  Baseline  |   Difference   |  Baseline  |   Difference   |   -difference   |
|             |    Mean    |     Coef.      |    Mean    |     Coef.      |     Coef.       |
|             |   (SD)     |    (SD)        |   (SD)     |    (SD)        |    (SD)         |
| Variable    |    N       |     N          |    N       |     N          |     N           |
|-------------+------------+----------------+------------+----------------+-----------------|
| Income 100% | 3677.4462  |    312.5244    | 3780.4141  |    814.8644*** |     502.3400    |
|             |(3110.8381) |  (7092.9688)   |(2647.3013) |  (6335.6941)   |    (1.39e+04)   |
|             |       234  |         468    |       348  |         696    |         1164    |
| cons_k      |    2.5481  |      0.0447    |    2.5660  |      0.0998    |       0.0551    |
|             |   (1.8754) |     (3.7422)   |   (1.5908) |     (3.1978)   |      (7.2135)   |
|             |       240  |         480    |       360  |         720    |         1200    |
| Phone_owner |    0.5875  |      0.0375    |    0.5972  |      0.0889*** |       0.0514    |
|             |   (0.4933) |     (0.9785)   |   (0.4911) |     (0.9562)   |      (1.9790)   |
|             |       240  |         480    |       360  |         720    |         1200    |
+-------------------------------------------------------------------------------------------+
```

**✔ Same result as Stata** — 93 values in r(ieddtabResults) compared;
largest relative difference 2.0e-14; printed table identical line by
line; LaTeX file identical line by line.

## Result matrix

Every statistic is also returned in a matrix with one row per outcome
and the columns of Stata’s `r(ieddtabResults)`. Statistics that do not
apply, such as the number of clusters when errors are not clustered, are
`NA`. The second difference for income from Example 4, with its standard
error, significance stars, number of observations and number of
clusters, is:

``` r

res <- ieddtab(d, c("income", "consumption"), time = "round", treatment = "tmt",
               vce = "cluster", cluster = "village_m", covariates = "hhsize")
res$ieddtabResults["income", c("2D", "2D_err", "2D_stars", "2D_N", "2D_clus")]
```

    ##        2D    2D_err  2D_stars      2D_N   2D_clus 
    ##  499.3445  209.3339    2.0000 1112.0000   59.0000

The Stata equivalent is `matrix list r(ieddtabResults)`, which lists the
same 31 columns for each outcome.
