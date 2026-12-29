# iebaltab: balance tables

[`iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/iebaltab.md)
produces balance tables: for each balance variable it reports the mean
of every group and tests the difference in means between groups. It
reproduces the regressions, variance estimators, result matrices and
exported tables of the Stata command `iebaltab` (ietoolkit 7.5).

Each example below shows the Stata call on the left and the equivalent R
call on the right, each with the table it exports. The Stata tables are
the files Stata wrote when the validation do-file ran; the R tables are
computed when this page is built. The green box under each example
reports the comparison of every statistic in the result matrices and
every cell of the exported table. Both languages read the same file,
`inst/extdata/ie_sample.csv`, a simulated baseline survey with three
arms randomised at the village level.

## Argument names

The R arguments keep the Stata option names. Options that are flags in
Stata are logical arguments in R (`total = TRUE`), `if` becomes
`subset`, and weights are given as a column name plus a type.

| Stata | R |
|----|----|
| `iebaltab vars, groupvar(g)` | `iebaltab(data, vars, "g")` |
| `if district <= 4` | `subset = district <= 4` |
| `[aw = w]`, `[pw = w]`, `[fw = w]`, `[iw = w]` | `weights = "w", weight_type = "aw"` (or `"pw"`, `"fw"`, `"iw"`) |
| `vce(cluster village)` | `vce = "cluster", cluster = "village"` or `vce = "cluster village"` |
| `stats(desc(sd) pair(p))` | `stats = "desc(sd) pair(p)"` or `stats = list(desc = "sd", pair = "p")` |
| `grouplabels("0 Control @ 1 Treat")` | the same string, or `grouplabels = c("0" = "Control", "1" = "Treat")` |
| `r(iebtab_rmat)`, `r(iebtab_fmat)` | `res$rmat`, `res$fmat` (missing codes in `res$rmat_codes`) |

## Example 1: all groups tested against each other

Stata

``` ie-code
iebaltab age female educ_years income, ///
  groupvar(treatment) nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean difference | N | Mean difference | N | Mean difference |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 414 | 1.188 | 410 | 1.245 | 352 | 0.057 |
|  |  | (0.759) |  | (0.963) |  | (0.852) |  |  |  |  |  |  |
| female | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 420 | -0.054 | 420 | 0.001 | 360 | 0.056 |
|  |  | (0.032) |  | (0.037) |  | (0.037) |  |  |  |  |  |  |
| educ_years | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 420 | -0.294 | 420 | -0.172 | 360 | 0.122 |
|  |  | (0.225) |  | (0.264) |  | (0.264) |  |  |  |  |  |  |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 411 | -125.059 | 405 | -80.101 | 348 | 44.958 |
|  |  | (203.362) |  | (209.674) |  | (191.147) |  |  |  |  |  |  |

R

``` ie-code
iebaltab(ie_sample,
         c("age", "female", "educ_years", "income"),
         groupvar = "treatment", nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean difference | N | Mean difference | N | Mean difference |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 414 | 1.188 | 410 | 1.245 | 352 | 0.057 |
|  |  | (0.759) |  | (0.963) |  | (0.852) |  |  |  |  |  |  |
| female | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 420 | -0.054 | 420 | 0.001 | 360 | 0.056 |
|  |  | (0.032) |  | (0.037) |  | (0.037) |  |  |  |  |  |  |
| educ_years | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 420 | -0.294 | 420 | -0.172 | 360 | 0.122 |
|  |  | (0.225) |  | (0.264) |  | (0.264) |  |  |  |  |  |  |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 411 | -125.059 | 405 | -80.101 | 348 | 44.958 |
|  |  | (203.362) |  | (209.674) |  | (191.147) |  |  |  |  |  |  |

**✔ Same result as Stata** — 244 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 5.0e-14; exported
table identical cell by cell.

## Example 2: control group, total column and F-tests

Stata

``` ie-code
iebaltab age female educ_years income land_ha, ///
  groupvar(treatment) control(0) total ///
  stats(desc(sd) pair(p) f(p) feq(f)) ///
  ftest feqtest nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | F-test for balance |  | (3)-(2) |  | (4)-(2) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Total |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SD) | N | Mean/(SD) | N | Mean/(SD) | N | Mean/(SD) | N | F-stat/P-value | N | P-value | N | P-value |
| age | 588 | 40.488 | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.738 | 414 | 0.326 | 410 | 0.278 |
|  |  | (11.903) |  | (11.656) |  | (12.843) |  | (11.234) |  | 0.479 |  |  |  |  |
| female | 600 | 0.445 | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.763 | 420 | 0.271 | 420 | 0.977 |
|  |  | (0.497) |  | (0.496) |  | (0.501) |  | (0.496) |  | 0.466 |  |  |  |  |
| educ_years | 600 | 7.173 | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.371 | 420 | 0.395 | 420 | 0.619 |
|  |  | (3.513) |  | (3.487) |  | (3.536) |  | (3.539) |  | 0.690 |  |  |  |  |
| income | 582 | 3739.015 | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.102 | 411 | 0.673 | 405 | 0.782 |
|  |  | (2840.615) |  | (3110.838) |  | (2789.528) |  | (2499.568) |  | 0.903 |  |  |  |  |
| land_ha | 591 | 1.341 | 237 | 1.321 | 178 | 1.373 | 176 | 1.336 | 591 | 0.156 | 415 | 0.582 | 413 | 0.865 |
|  |  | (0.945) |  | (0.878) |  | (1.034) |  | (0.943) |  | 0.856 |  |  |  |  |
| F-test of joint significance (P-value) |  |  |  |  |  |  |  |  |  |  |  | 0.467 |  | 0.747 |
| F-test, number of observations |  |  |  |  |  |  |  |  |  |  |  | 400 |  | 389 |

R

``` ie-code
iebaltab(ie_sample,
         c("age", "female", "educ_years", "income", "land_ha"),
         groupvar = "treatment", control = 0, total = TRUE,
         stats = "desc(sd) pair(p) f(p) feq(f)",
         ftest = TRUE, feqtest = TRUE, nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | F-test for balance |  | (3)-(2) |  | (4)-(2) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Total |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SD) | N | Mean/(SD) | N | Mean/(SD) | N | Mean/(SD) | N | F-stat/P-value | N | P-value | N | P-value |
| age | 588 | 40.488 | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.738 | 414 | 0.326 | 410 | 0.278 |
|  |  | (11.903) |  | (11.656) |  | (12.843) |  | (11.234) |  | 0.479 |  |  |  |  |
| female | 600 | 0.445 | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.763 | 420 | 0.271 | 420 | 0.977 |
|  |  | (0.497) |  | (0.496) |  | (0.501) |  | (0.496) |  | 0.466 |  |  |  |  |
| educ_years | 600 | 7.173 | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.371 | 420 | 0.395 | 420 | 0.619 |
|  |  | (3.513) |  | (3.487) |  | (3.536) |  | (3.539) |  | 0.690 |  |  |  |  |
| income | 582 | 3739.015 | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.102 | 411 | 0.673 | 405 | 0.782 |
|  |  | (2840.615) |  | (3110.838) |  | (2789.528) |  | (2499.568) |  | 0.903 |  |  |  |  |
| land_ha | 591 | 1.341 | 237 | 1.321 | 178 | 1.373 | 176 | 1.336 | 591 | 0.156 | 415 | 0.582 | 413 | 0.865 |
|  |  | (0.945) |  | (0.878) |  | (1.034) |  | (0.943) |  | 0.856 |  |  |  |  |
| F-test of joint significance (P-value) |  |  |  |  |  |  |  |  |  |  |  | 0.467 |  | 0.747 |
| F-test, number of observations |  |  |  |  |  |  |  |  |  |  |  | 400 |  | 389 |

**✔ Same result as Stata** — 248 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 1.5e-11; exported
table identical cell by cell.

## Example 3: clustered errors, fixed effects and covariates

Clustered standard errors use the same small-sample correction as
Stata’s `regress`, `(N-1)/(N-k) * G/(G-1)`, and tests use `G-1` degrees
of freedom.

Stata

``` ie-code
iebaltab age female educ_years income, ///
  groupvar(treatment) control(0) ///
  vce(cluster village) fixedeffect(district) ///
  covariates(hh_size) ftest feqtest nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Mean difference | N/Clusters | Mean difference |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.710 | 414 | -1.188 | 410 | -1.245 |
|  | 24 | (0.780) | 18 | (0.853) | 18 | (1.083) | 60 | 0.496 | 42 |  | 42 |  |
| female | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.643 | 420 | 0.054 | 420 | -0.001 |
|  | 24 | (0.035) | 18 | (0.044) | 18 | (0.039) | 60 | 0.530 | 42 |  | 42 |  |
| educ_years | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.345 | 420 | 0.294 | 420 | 0.172 |
|  | 24 | (0.331) | 18 | (0.381) | 18 | (0.286) | 60 | 0.710 | 42 |  | 42 |  |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.049 | 411 | 125.059 | 405 | 80.101 |
|  | 24 | (360.410) | 18 | (311.603) | 18 | (317.726) | 60 | 0.952 | 42 |  | 42 |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  |  |  | 0.937 |  | 0.503 |
| F-test, number of observations |  |  |  |  |  |  |  |  |  | 405 |  | 395 |
| F-test, number of clusters |  |  |  |  |  |  |  |  |  | 42 |  | 42 |

R

``` ie-code
iebaltab(ie_sample,
         c("age", "female", "educ_years", "income"),
         groupvar = "treatment", control = 0,
         vce = "cluster village", fixedeffect = "district",
         covariates = "hh_size", ftest = TRUE, feqtest = TRUE,
         nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Mean difference | N/Clusters | Mean difference |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.710 | 414 | -1.188 | 410 | -1.245 |
|  | 24 | (0.780) | 18 | (0.853) | 18 | (1.083) | 60 | 0.496 | 42 |  | 42 |  |
| female | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.643 | 420 | 0.054 | 420 | -0.001 |
|  | 24 | (0.035) | 18 | (0.044) | 18 | (0.039) | 60 | 0.530 | 42 |  | 42 |  |
| educ_years | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.345 | 420 | 0.294 | 420 | 0.172 |
|  | 24 | (0.331) | 18 | (0.381) | 18 | (0.286) | 60 | 0.710 | 42 |  | 42 |  |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.049 | 411 | 125.059 | 405 | 80.101 |
|  | 24 | (360.410) | 18 | (311.603) | 18 | (317.726) | 60 | 0.952 | 42 |  | 42 |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  |  |  | 0.937 |  | 0.503 |
| F-test, number of observations |  |  |  |  |  |  |  |  |  | 405 |  | 395 |
| F-test, number of clusters |  |  |  |  |  |  |  |  |  | 42 |  | 42 |

**✔ Same result as Stata** — 200 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 2.9e-13; exported
table identical cell by cell.

## Example 4: one row of observations, custom order and labels

Stata

``` ie-code
iebaltab female educ_years hh_size has_phone, ///
  groupvar(treatment) order(2 0) onerow ///
  vce(cluster village) total ftest feqtest ///
  rowvarlabels totallabel(All households) ///
  grouplabels("0 Comparison @ 2 Arm B") nonote
```

|  | \(1\) | \(2\) | \(3\) | \(4\) | F-test for balance | (2)-(3) | (2)-(4) | (3)-(4) |
|----|----|----|----|----|----|----|----|----|
|  | All households | Arm B | Comparison | Treatment A | across all groups | Pairwise t-test | Pairwise t-test | Pairwise t-test |
| Variable | Mean/(SE) | Mean/(SE) | Mean/(SE) | Mean/(SE) | F-stat/P-value | Mean difference | Mean difference | Mean difference |
| Respondent is female | 0.445 | 0.428 | 0.429 | 0.483 | 0.600 | -0.001 | -0.056 | -0.054 |
|  | (0.022) | (0.039) | (0.035) | (0.044) | 0.552 |  |  |  |
| Years of education | 7.173 | 7.206 | 7.033 | 7.328 | 0.183 | 0.172 | -0.122 | -0.294 |
|  | (0.192) | (0.286) | (0.331) | (0.381) | 0.833 |  |  |  |
| Household size | 4.588 | 4.506 | 4.483 | 4.811 | 1.700 | 0.022 | -0.306 | -0.328 |
|  | (0.080) | (0.127) | (0.131) | (0.149) | 0.192 |  |  |  |
| Owns a mobile phone | 0.593 | 0.572 | 0.588 | 0.622 | 0.442 | -0.015 | -0.050 | -0.035 |
|  | (0.022) | (0.043) | (0.033) | (0.038) | 0.645 |  |  |  |
| F-test of joint significance (F-stat) |  |  |  |  |  | 0.059 | 1.849 | 1.432 |
| Number of observations | 600 | 180 | 240 | 180 | 600 | 420 | 360 | 420 |
| Number of clusters | 60 | 18 | 24 | 18 | 60 | 42 | 36 | 42 |

R

``` ie-code
iebaltab(ie_sample,
         c("female", "educ_years", "hh_size", "has_phone"),
         groupvar = "treatment", order = c(2, 0), onerow = TRUE,
         vce = "cluster", cluster = "village", total = TRUE,
         ftest = TRUE, feqtest = TRUE, rowvarlabels = TRUE,
         totallabel = "All households",
         grouplabels = "0 Comparison @ 2 Arm B", nonote = TRUE)
```

|  | \(1\) | \(2\) | \(3\) | \(4\) | F-test for balance | (2)-(3) | (2)-(4) | (3)-(4) |
|----|----|----|----|----|----|----|----|----|
|  | All households | Arm B | Comparison | Treatment A | across all groups | Pairwise t-test | Pairwise t-test | Pairwise t-test |
| Variable | Mean/(SE) | Mean/(SE) | Mean/(SE) | Mean/(SE) | F-stat/P-value | Mean difference | Mean difference | Mean difference |
| Respondent is female | 0.445 | 0.428 | 0.429 | 0.483 | 0.600 | -0.001 | -0.056 | -0.054 |
|  | (0.022) | (0.039) | (0.035) | (0.044) | 0.552 |  |  |  |
| Years of education | 7.173 | 7.206 | 7.033 | 7.328 | 0.183 | 0.172 | -0.122 | -0.294 |
|  | (0.192) | (0.286) | (0.331) | (0.381) | 0.833 |  |  |  |
| Household size | 4.588 | 4.506 | 4.483 | 4.811 | 1.700 | 0.022 | -0.306 | -0.328 |
|  | (0.080) | (0.127) | (0.131) | (0.149) | 0.192 |  |  |  |
| Owns a mobile phone | 0.593 | 0.572 | 0.588 | 0.622 | 0.442 | -0.015 | -0.050 | -0.035 |
|  | (0.022) | (0.043) | (0.033) | (0.038) | 0.645 |  |  |  |
| F-test of joint significance (F-stat) |  |  |  |  |  | 0.059 | 1.849 | 1.432 |
| Number of observations | 600 | 180 | 240 | 180 | 600 | 420 | 360 | 420 |
| Number of clusters | 60 | 18 | 24 | 18 | 60 | 42 | 36 | 42 |

**✔ Same result as Stata** — 244 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 1.8e-14; exported
table identical cell by cell.

## Example 5: analytic weights, robust errors and normalized differences

Large variances overflow the default `%9.3f` format. Stata then prints
them in exponential notation, and
[`iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/iebaltab.md)
follows the same rule.

Stata

``` ie-code
iebaltab age female income consumption ///
  [aw = sample_wt], groupvar(treatment) ///
  vce(robust) stats(desc(var) pair(nrmd)) ///
  ftest nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(Var) | N | Mean/(Var) | N | Mean/(Var) | N | Normalized difference | N | Normalized difference | N | Normalized difference |
| age | 236 | 41.145 | 178 | 39.802 | 174 | 40.402 | 414 | 0.110 | 410 | 0.065 | 352 | -0.050 |
|  |  | (138.954) |  | (159.619) |  | (125.071) |  |  |  |  |  |  |
| female | 240 | 0.405 | 180 | 0.470 | 180 | 0.429 | 420 | -0.133 | 420 | -0.050 | 360 | 0.083 |
|  |  | (0.242) |  | (0.251) |  | (0.246) |  |  |  |  |  |  |
| income | 234 | 3619.332 | 177 | 3945.613 | 171 | 3682.860 | 411 | -0.113 | 405 | -0.024 | 348 | 0.098 |
|  |  | (8.33e+06) |  | (8.25e+06) |  | (6.14e+06) |  |  |  |  |  |  |
| consumption | 240 | 2503.129 | 180 | 2660.594 | 180 | 2529.159 | 420 | -0.090 | 420 | -0.016 | 360 | 0.081 |
|  |  | (3.06e+06) |  | (3.02e+06) |  | (2.19e+06) |  |  |  |  |  |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  | 0.966 |  | 0.620 |  | 0.800 |
| F-test, number of observations |  |  |  |  |  |  |  | 405 |  | 395 |  | 340 |

R

``` ie-code
iebaltab(ie_sample,
         c("age", "female", "income", "consumption"),
         groupvar = "treatment",
         weights = "sample_wt", weight_type = "aw",
         vce = "robust", stats = "desc(var) pair(nrmd)",
         ftest = TRUE, nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(Var) | N | Mean/(Var) | N | Mean/(Var) | N | Normalized difference | N | Normalized difference | N | Normalized difference |
| age | 236 | 41.145 | 178 | 39.802 | 174 | 40.402 | 414 | 0.110 | 410 | 0.065 | 352 | -0.050 |
|  |  | (138.954) |  | (159.619) |  | (125.071) |  |  |  |  |  |  |
| female | 240 | 0.405 | 180 | 0.470 | 180 | 0.429 | 420 | -0.133 | 420 | -0.050 | 360 | 0.083 |
|  |  | (0.242) |  | (0.251) |  | (0.246) |  |  |  |  |  |  |
| income | 234 | 3619.332 | 177 | 3945.613 | 171 | 3682.860 | 411 | -0.113 | 405 | -0.024 | 348 | 0.098 |
|  |  | (8.33e+06) |  | (8.25e+06) |  | (6.14e+06) |  |  |  |  |  |  |
| consumption | 240 | 2503.129 | 180 | 2660.594 | 180 | 2529.159 | 420 | -0.090 | 420 | -0.016 | 360 | 0.081 |
|  |  | (3.06e+06) |  | (3.02e+06) |  | (2.19e+06) |  |  |  |  |  |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  | 0.966 |  | 0.620 |  | 0.800 |
| F-test, number of observations |  |  |  |  |  |  |  | 405 |  | 395 |  | 340 |

**✔ Same result as Stata** — 244 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 4.0e-12; exported
table identical cell by cell.

## Example 6: probability weights with clustered errors

Stata

``` ie-code
iebaltab age female income [pw = sample_wt], ///
  groupvar(tmt) vce(cluster village) ///
  stats(pair(beta)) feqtest ftest nonote
```

|  |  | \(1\) |  | \(2\) |  | F-test for balance |  | (1)-(2) |
|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment |  | across all groups |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Beta coefficient |
| age | 236 | 41.145 | 352 | 40.105 | 588 | 0.872 | 588 | 1.040 |
|  | 24 | (0.887) | 36 | (0.691) | 60 | 0.354 | 60 |  |
| female | 240 | 0.405 | 360 | 0.449 | 600 | 0.794 | 600 | -0.045 |
|  | 24 | (0.040) | 36 | (0.031) | 60 | 0.376 | 60 |  |
| income | 234 | 3619.332 | 348 | 3812.153 | 582 | 0.236 | 582 | -192.822 |
|  | 24 | (335.255) | 36 | (219.375) | 60 | 0.629 | 60 |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  | 0.574 |
| F-test, number of observations |  |  |  |  |  |  |  | 570 |
| F-test, number of clusters |  |  |  |  |  |  |  | 60 |

R

``` ie-code
iebaltab(ie_sample, c("age", "female", "income"),
         groupvar = "tmt",
         weights = "sample_wt", weight_type = "pw",
         vce = "cluster village", stats = "pair(beta)",
         feqtest = TRUE, ftest = TRUE, nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | F-test for balance |  | (1)-(2) |
|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment |  | across all groups |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Beta coefficient |
| age | 236 | 41.145 | 352 | 40.105 | 588 | 0.872 | 588 | 1.040 |
|  | 24 | (0.887) | 36 | (0.691) | 60 | 0.354 | 60 |  |
| female | 240 | 0.405 | 360 | 0.449 | 600 | 0.794 | 600 | -0.045 |
|  | 24 | (0.040) | 36 | (0.031) | 60 | 0.376 | 60 |  |
| income | 234 | 3619.332 | 348 | 3812.153 | 582 | 0.236 | 582 | -192.822 |
|  | 24 | (335.255) | 36 | (219.375) | 60 | 0.629 | 60 |  |
| F-test of joint significance (F-stat) |  |  |  |  |  |  |  | 0.574 |
| F-test, number of observations |  |  |  |  |  |  |  | 570 |
| F-test, number of clusters |  |  |  |  |  |  |  | 60 |

**✔ Same result as Stata** — 100 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 1.6e-13; exported
table identical cell by cell.

## Example 7: frequency and importance weights

Stata

``` ie-code
iebaltab age female income [fw = hh_size], ///
  groupvar(treatment) control(0) ///
  stats(pair(t)) feqtest nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | F-stat/P-value | N | t-statistics | N | t-statistics |
| age | 1058 | 40.913 | 854 | 40.393 | 784 | 40.138 | 2696 | 1.050 | 1912 | -0.932 | 1842 | -1.472 |
|  |  | (0.349) |  | (0.445) |  | (0.390) |  | 0.350 |  |  |  |  |
| female | 1076 | 0.414 | 866 | 0.477 | 811 | 0.443 | 2753 | 3.910\*\* | 1942 | 2.798\*\*\* | 1887 | 1.265 |
|  |  | (0.015) |  | (0.017) |  | (0.017) |  | 0.020 |  |  |  |  |
| income | 1047 | 3663.583 | 851 | 3713.533 | 768 | 3788.760 | 2666 | 0.420 | 1898 | 0.361 | 1815 | 0.890 |
|  |  | (99.754) |  | (91.985) |  | (92.103) |  | 0.657 |  |  |  |  |

R

``` ie-code
iebaltab(ie_sample, c("age", "female", "income"),
         groupvar = "treatment",
         weights = "hh_size", weight_type = "fw",
         control = 0, stats = "pair(t)",
         feqtest = TRUE, nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | F-stat/P-value | N | t-statistics | N | t-statistics |
| age | 1058 | 40.913 | 854 | 40.393 | 784 | 40.138 | 2696 | 1.050 | 1912 | -0.932 | 1842 | -1.472 |
|  |  | (0.349) |  | (0.445) |  | (0.390) |  | 0.350 |  |  |  |  |
| female | 1076 | 0.414 | 866 | 0.477 | 811 | 0.443 | 2753 | 3.910\*\* | 1942 | 2.798\*\*\* | 1887 | 1.265 |
|  |  | (0.015) |  | (0.017) |  | (0.017) |  | 0.020 |  |  |  |  |
| income | 1047 | 3663.583 | 851 | 3713.533 | 768 | 3788.760 | 2666 | 0.420 | 1898 | 0.361 | 1815 | 0.890 |
|  |  | (99.754) |  | (91.985) |  | (92.103) |  | 0.657 |  |  |  |  |

**✔ Same result as Stata** — 152 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 3.8e-14; exported
table identical cell by cell.

Stata

``` ie-code
iebaltab age female income [iw = sample_wt], ///
  groupvar(treatment) ///
  stats(pair(se) desc(var)) nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(Var) | N | Mean/(Var) | N | Mean/(Var) | N | Standard error | N | Standard error | N | Standard error |
| age | 436 | 41.145 | 298 | 39.802 | 305 | 40.402 | 734 | 0.911 | 742 | 0.860 | 604 | 0.969 |
|  |  | (138.753) |  | (159.616) |  | (125.093) |  |  |  |  |  |  |
| female | 442 | 0.405 | 302 | 0.470 | 320 | 0.429 | 745 | 0.037\* | 763 | 0.036 | 623 | 0.040 |
|  |  | (0.242) |  | (0.250) |  | (0.246) |  |  |  |  |  |  |
| income | 435 | 3619.332 | 298 | 3945.613 | 308 | 3682.860 | 733 | 216.184 | 743 | 202.558 | 606 | 217.299 |
|  |  | (8.32e+06) |  | (8.25e+06) |  | (6.13e+06) |  |  |  |  |  |  |

R

``` ie-code
iebaltab(ie_sample, c("age", "female", "income"),
         groupvar = "treatment",
         weights = "sample_wt", weight_type = "iw",
         stats = "pair(se) desc(var)", nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(Var) | N | Mean/(Var) | N | Mean/(Var) | N | Standard error | N | Standard error | N | Standard error |
| age | 436 | 41.145 | 298 | 39.802 | 305 | 40.402 | 734 | 0.911 | 742 | 0.860 | 604 | 0.969 |
|  |  | (138.753) |  | (159.616) |  | (125.093) |  |  |  |  |  |  |
| female | 442 | 0.405 | 302 | 0.470 | 320 | 0.429 | 745 | 0.037\* | 763 | 0.036 | 623 | 0.040 |
|  |  | (0.242) |  | (0.250) |  | (0.246) |  |  |  |  |  |  |
| income | 435 | 3619.332 | 298 | 3945.613 | 308 | 3682.860 | 733 | 216.184 | 743 | 202.558 | 606 | 217.299 |
|  |  | (8.32e+06) |  | (8.25e+06) |  | (6.13e+06) |  |  |  |  |  |  |

**✔ Same result as Stata** — 186 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 5.9e-14; exported
table identical cell by cell.

## Example 8: a string group variable

A character group variable is coded alphabetically, as Stata’s `encode`
does.

Stata

``` ie-code
iebaltab age educ_years, ///
  groupvar(district_name) stats(pair(sd)) nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | \(5\) |  | \(6\) |  | (1)-(2) |  | (1)-(3) |  | (1)-(4) |  | (1)-(5) |  | (1)-(6) |  | (2)-(3) |  | (2)-(4) |  | (2)-(5) |  | (2)-(6) |  | (3)-(4) |  | (3)-(5) |  | (3)-(6) |  | (4)-(5) |  | (4)-(6) |  | (5)-(6) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Alto |  | Bajo |  | Centro |  | Delta |  | Este |  | Oeste |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation |
| age | 97 | 40.990 | 97 | 41.361 | 99 | 39.747 | 98 | 39.796 | 98 | 40.224 | 99 | 40.828 | 194 | 24.586 | 196 | 23.623 | 195 | 23.183 | 195 | 23.850 | 196 | 23.758 | 196 | 24.513 | 195 | 24.094 | 195 | 24.736 | 196 | 24.643 | 197 | 23.119 | 197 | 23.780 | 198 | 23.689 | 196 | 23.347 | 197 | 23.256 | 197 | 23.914 |
|  |  | (1.203) |  | (1.292) |  | (1.184) |  | (1.145) |  | (1.212) |  | (1.197) |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| educ_years | 100 | 5.890 | 100 | 5.910 | 100 | 7.150 | 100 | 7.110 | 100 | 8.210 | 100 | 8.770 | 200 | 6.382 | 200 | 6.634\*\*\* | 200 | 5.996\*\*\* | 200 | 6.766\*\*\* | 200 | 6.741\*\*\* | 200 | 6.821\*\* | 200 | 6.202\*\*\* | 200 | 6.950\*\*\* | 200 | 6.925\*\*\* | 200 | 6.461 | 200 | 7.182\*\* | 200 | 7.158\*\*\* | 200 | 6.597\*\* | 200 | 6.571\*\*\* | 200 | 7.281 |
|  |  | (0.309) |  | (0.329) |  | (0.353) |  | (0.290) |  | (0.365) |  | (0.363) |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |

R

``` ie-code
iebaltab(ie_sample, c("age", "educ_years"),
         groupvar = "district_name",
         stats = "pair(sd)", nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | \(5\) |  | \(6\) |  | (1)-(2) |  | (1)-(3) |  | (1)-(4) |  | (1)-(5) |  | (1)-(6) |  | (2)-(3) |  | (2)-(4) |  | (2)-(5) |  | (2)-(6) |  | (3)-(4) |  | (3)-(5) |  | (3)-(6) |  | (4)-(5) |  | (4)-(6) |  | (5)-(6) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Alto |  | Bajo |  | Centro |  | Delta |  | Este |  | Oeste |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation | N | Standard deviation |
| age | 97 | 40.990 | 97 | 41.361 | 99 | 39.747 | 98 | 39.796 | 98 | 40.224 | 99 | 40.828 | 194 | 24.586 | 196 | 23.623 | 195 | 23.183 | 195 | 23.850 | 196 | 23.758 | 196 | 24.513 | 195 | 24.094 | 195 | 24.736 | 196 | 24.643 | 197 | 23.119 | 197 | 23.780 | 198 | 23.689 | 196 | 23.347 | 197 | 23.256 | 197 | 23.914 |
|  |  | (1.203) |  | (1.292) |  | (1.184) |  | (1.145) |  | (1.212) |  | (1.197) |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |
| educ_years | 100 | 5.890 | 100 | 5.910 | 100 | 7.150 | 100 | 7.110 | 100 | 8.210 | 100 | 8.770 | 200 | 6.382 | 200 | 6.634\*\*\* | 200 | 5.996\*\*\* | 200 | 6.766\*\*\* | 200 | 6.741\*\*\* | 200 | 6.821\*\* | 200 | 6.202\*\*\* | 200 | 6.950\*\*\* | 200 | 6.925\*\*\* | 200 | 6.461 | 200 | 7.182\*\* | 200 | 7.158\*\*\* | 200 | 6.597\*\* | 200 | 6.571\*\*\* | 200 | 7.281 |
|  |  | (0.309) |  | (0.329) |  | (0.353) |  | (0.290) |  | (0.365) |  | (0.363) |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |

**✔ Same result as Stata** — 452 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 1.1e-14; exported
table identical cell by cell.

## Example 9: missing-value codes

A constant balance variable has no pairwise R-squared (`.n`), and a
variable fully explained by the regressors has an R-squared of one
(`.v`). R stores these cells as `NA` in `res$rmat` and keeps the code in
`res$rmat_codes`.

Stata

``` ie-code
gen double constant = 1
gen double arm_copy = treatment
gen double pop_neg = 0
replace pop_neg = -income if inlist(treatment, 0, 1)
iebaltab income age constant arm_copy, ///
  groupvar(treatment) covariates(pop_neg) ///
  feqtest nonote
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | F-stat/P-value | N | Mean difference | N | Mean difference | N | Mean difference |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 316.955\*\*\* | .v | .v | 405 | -80.101\*\*\* | 348 | 44.958\*\*\* |
|  |  | (203.362) |  | (209.674) |  | (191.147) |  | 0.000 |  |  |  |  |  |  |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 579 | 1.673 | 405 | 1.188 | 404 | 1.245\* | 349 | 0.057 |
|  |  | (0.759) |  | (0.963) |  | (0.852) |  | 0.189 |  |  |  |  |  |  |
| constant | 240 | 1.000 | 180 | 1.000 | 180 | 1.000 | .n | .n | .n | .n | .n | .n | .n | .n |
|  |  | (0.000) |  | (0.000) |  | (0.000) |  | .n |  |  |  |  |  |  |
| arm_copy | 240 | 0.000 | 180 | 1.000 | 180 | 2.000 | .v | .v | .v | .v | .v | .v | .v | .v |
|  |  | (0.000) |  | (0.000) |  | (0.000) |  | .v |  |  |  |  |  |  |

R

``` ie-code
d <- ie_sample
d$constant <- 1
d$arm_copy <- as.numeric(d$treatment)
d$pop_neg <- ifelse(d$treatment %in% c(0, 1), -d$income, 0)
iebaltab(d, c("income", "age", "constant", "arm_copy"),
         groupvar = "treatment", covariates = "pop_neg",
         feqtest = TRUE, nonote = TRUE)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | F-test for balance |  | (1)-(2) |  | (1)-(3) |  | (2)-(3) |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | F-stat/P-value | N | Mean difference | N | Mean difference | N | Mean difference |
| income | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 316.955\*\*\* | .v | .v | 405 | -80.101\*\*\* | 348 | 44.958\*\*\* |
|  |  | (203.362) |  | (209.674) |  | (191.147) |  | 0.000 |  |  |  |  |  |  |
| age | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 579 | 1.673 | 405 | 1.188 | 404 | 1.245\* | 349 | 0.057 |
|  |  | (0.759) |  | (0.963) |  | (0.852) |  | 0.189 |  |  |  |  |  |  |
| constant | 240 | 1.000 | 180 | 1.000 | 180 | 1.000 | .n | .n | .n | .n | .n | .n | .n | .n |
|  |  | (0.000) |  | (0.000) |  | (0.000) |  | .n |  |  |  |  |  |  |
| arm_copy | 240 | 0.000 | 180 | 1.000 | 180 | 2.000 | .v | .v | .v | .v | .v | .v | .v | .v |
|  |  | (0.000) |  | (0.000) |  | (0.000) |  | .v |  |  |  |  |  |  |

**✔ Same result as Stata** — 244 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 4.0e-14; exported
table identical cell by cell.

## Example 10: sample restriction and LaTeX export

Stata

``` ie-code
iebaltab age female income if district <= 4, ///
  groupvar(treatment) control(0) nonote ///
  addnote("Sample: districts 1 to 4.") ///
  savetex("balance.tex") texdocument ///
  texcaption("Balance 50% sample") ///
  texlabel(tab:balance) texcolwidth(4cm)
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean difference | N | Mean difference |
| age | 156 | 40.878 | 119 | 39.908 | 116 | 40.491 | 275 | -0.971 | 272 | -0.387 |
|  |  | (0.983) |  | (1.154) |  | (0.993) |  |  |  |  |
| female | 160 | 0.444 | 120 | 0.467 | 120 | 0.450 | 280 | 0.023 | 280 | 0.006 |
|  |  | (0.039) |  | (0.046) |  | (0.046) |  |  |  |  |
| income | 157 | 2928.564 | 118 | 3529.001 | 114 | 3541.705 | 275 | 600.437\*\* | 271 | 613.141\*\* |
|  |  | (150.812) |  | (255.798) |  | (194.575) |  |  |  |  |
| Sample: districts 1 to 4. |  |  |  |  |  |  |  |  |  |  |

R

``` ie-code
iebaltab(ie_sample, c("age", "female", "income"),
         groupvar = "treatment", subset = district <= 4,
         control = 0, nonote = TRUE,
         addnote = "Sample: districts 1 to 4.",
         savetex = tempfile(fileext = ".tex"), texdocument = TRUE,
         texcaption = "Balance 50% sample",
         texlabel = "tab:balance", texcolwidth = "4cm")
```

|  |  | \(1\) |  | \(2\) |  | \(3\) |  | (2)-(1) |  | (3)-(1) |
|----|----|----|----|----|----|----|----|----|----|----|
|  |  | Control |  | Treatment A |  | Treatment B |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N | Mean/(SE) | N | Mean/(SE) | N | Mean/(SE) | N | Mean difference | N | Mean difference |
| age | 156 | 40.878 | 119 | 39.908 | 116 | 40.491 | 275 | -0.971 | 272 | -0.387 |
|  |  | (0.983) |  | (1.154) |  | (0.993) |  |  |  |  |
| female | 160 | 0.444 | 120 | 0.467 | 120 | 0.450 | 280 | 0.023 | 280 | 0.006 |
|  |  | (0.039) |  | (0.046) |  | (0.046) |  |  |  |  |
| income | 157 | 2928.564 | 118 | 3529.001 | 114 | 3541.705 | 275 | 600.437\*\* | 271 | 613.141\*\* |
|  |  | (150.812) |  | (255.798) |  | (194.575) |  |  |  |  |
| Sample: districts 1 to 4. |  |  |  |  |  |  |  |  |  |  |

**✔ Same result as Stata** — 152 statistics in r(iebtab_rmat) and
r(iebtab_fmat) compared; largest relative difference 9.9e-15; exported
table identical cell by cell.

The LaTeX files that Stata and R write are identical apart from the
comment lines at the top, which name the program that wrote them. The
test suite compares the LaTeX output of every example above.

## The table as a data frame

Stata’s `browse` option replaces the data in memory with the table, as
string variables `v1`, `v2`, and so on. `browse = TRUE` returns the same
table as a data frame of strings with the same column names.

Stata

``` ie-code
iebaltab age female educ_years income, ///
  groupvar(treatment) control(0) total ///
  vce(cluster village) feqtest browse
browse
```

| v1 | v2 | v3 | v4 | v5 | v6 | v7 | v8 | v9 | v10 | v11 | v12 | v13 | v14 | v15 |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | F-test for balance |  | (3)-(2) |  | (4)-(2) |
|  |  | Total |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Mean difference | N/Clusters | Mean difference |
| age | 588 | 40.488 | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.713 | 414 | -1.188 | 410 | -1.245 |
|  | 60 | (0.515) | 24 | (0.780) | 18 | (0.853) | 18 | (1.083) | 60 | 0.494 | 42 |  | 42 |  |
| female | 600 | 0.445 | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.600 | 420 | 0.054 | 420 | -0.001 |
|  | 60 | (0.022) | 24 | (0.035) | 18 | (0.044) | 18 | (0.039) | 60 | 0.552 | 42 |  | 42 |  |
| educ_years | 600 | 7.173 | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.183 | 420 | 0.294 | 420 | 0.172 |
|  | 60 | (0.192) | 24 | (0.331) | 18 | (0.381) | 18 | (0.286) | 60 | 0.833 | 42 |  | 42 |  |
| income | 582 | 3739.015 | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.036 | 411 | 125.059 | 405 | 80.101 |
|  | 60 | (193.738) | 24 | (360.410) | 18 | (311.603) | 18 | (317.726) | 60 | 0.965 | 42 |  | 42 |  |
| If the table includes missing values (.n, .o, .v etc.) see the Missing values section in the help file for the Stata command iebaltab for definitions of these values. Significance: \*\*\*=.01, \*\*=.05, \*=.1. Errors are clustered at variable: \[village\]. Full user input as written by user: \[iebaltab age female educ_years income, groupvar(treatment) control(0) total vce(cluster village) feqtest browse\] |  |  |  |  |  |  |  |  |  |  |  |  |  |  |

R

``` ie-code
tab <- iebaltab(ie_sample,
  c("age", "female", "educ_years", "income"),
  groupvar = "treatment", control = 0, total = TRUE,
  vce = "cluster village", feqtest = TRUE,
  browse = TRUE)
View(tab)
```

| v1 | v2 | v3 | v4 | v5 | v6 | v7 | v8 | v9 | v10 | v11 | v12 | v13 | v14 | v15 |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
|  |  | \(1\) |  | \(2\) |  | \(3\) |  | \(4\) |  | F-test for balance |  | (3)-(2) |  | (4)-(2) |
|  |  | Total |  | Control |  | Treatment A |  | Treatment B |  | across all groups |  | Pairwise t-test |  | Pairwise t-test |
| Variable | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | Mean/(SE) | N/Clusters | F-stat/P-value | N/Clusters | Mean difference | N/Clusters | Mean difference |
| age | 588 | 40.488 | 236 | 41.216 | 178 | 40.028 | 174 | 39.971 | 588 | 0.713 | 414 | -1.188 | 410 | -1.245 |
|  | 60 | (0.515) | 24 | (0.780) | 18 | (0.853) | 18 | (1.083) | 60 | 0.494 | 42 |  | 42 |  |
| female | 600 | 0.445 | 240 | 0.429 | 180 | 0.483 | 180 | 0.428 | 600 | 0.600 | 420 | 0.054 | 420 | -0.001 |
|  | 60 | (0.022) | 24 | (0.035) | 18 | (0.044) | 18 | (0.039) | 60 | 0.552 | 42 |  | 42 |  |
| educ_years | 600 | 7.173 | 240 | 7.033 | 180 | 7.328 | 180 | 7.206 | 600 | 0.183 | 420 | 0.294 | 420 | 0.172 |
|  | 60 | (0.192) | 24 | (0.331) | 18 | (0.381) | 18 | (0.286) | 60 | 0.833 | 42 |  | 42 |  |
| income | 582 | 3739.015 | 234 | 3677.446 | 177 | 3802.506 | 171 | 3757.547 | 582 | 0.036 | 411 | 125.059 | 405 | 80.101 |
|  | 60 | (193.738) | 24 | (360.410) | 18 | (311.603) | 18 | (317.726) | 60 | 0.965 | 42 |  | 42 |  |
| If the table includes missing values (.n, .o, .v etc.) see the Missing values section in the help file for the Stata command iebaltab for definitions of these values. Significance: \*\*\*=.01, \*\*=.05, \*=.1. Errors are clustered at variable: \[village\]. Full user input as written by user: \[iebaltab(data = ie_sample, balancevars = c("age", "female", "educ_years", "income"), groupvar = "treatment", control = 0, total = TRUE, vce = "cluster village", feqtest = TRUE, browse = TRUE)\] |  |  |  |  |  |  |  |  |  |  |  |  |  |  |

**✔ Same result as Stata** — variable names and all 180 cells identical,
apart from the echo of the command in the note.

For further analysis,
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the unrounded statistics: one row per balance variable with one column
per statistic in the default wide shape, or one row per statistic with
`shape = "long"`.

``` r

bt <- iebaltab(ie_sample, c("age", "female", "income"),
               groupvar = "treatment", control = 0, ftest = TRUE)
as.data.frame(bt)[, c("variable", "mean_0", "mean_1", "diff_1_0", "p_1_0")]
```

    ##   variable       mean_0       mean_1     diff_1_0     p_1_0
    ## 1      age   41.2161017   40.0280899  -1.18801181 0.3264371
    ## 2   female    0.4291667    0.4833333   0.05416667 0.2707977
    ## 3   income 3677.4461538 3802.5056497 125.05949587 0.6734420

``` r

long <- as.data.frame(bt, shape = "long")
long[long$stat == "p" & long$section == "pair", ]
```

    ##     variable  label section group           group_label stat     value missing
    ## 30       age    age    pair   1_0 Treatment A - Control    p 0.3264371        
    ## 40       age    age    pair   2_0 Treatment B - Control    p 0.2784312        
    ## 78    female female    pair   1_0 Treatment A - Control    p 0.2707977        
    ## 88    female female    pair   2_0 Treatment B - Control    p 0.9773599        
    ## 126   income income    pair   1_0 Treatment A - Control    p 0.6734420        
    ## 136   income income    pair   2_0 Treatment B - Control    p 0.7815200

## Result matrices

Every statistic is also returned in matrices named as in Stata. The
p-value of the test of equal mean income between Treatment A and Control
from Example 2 is:

``` r

res <- iebaltab(ie_sample, c("age", "female", "educ_years", "income", "land_ha"),
                groupvar = "treatment", control = 0, total = TRUE,
                ftest = TRUE, feqtest = TRUE)
res$rmat["income", "p_1_0"]
```

    ## [1] 0.673442

The Stata equivalent is
`el(r(iebtab_rmat), rownumb(r(iebtab_rmat), "income"), colnumb(r(iebtab_rmat), "p_1_0"))`.
