# Convert iebaltab results to a data frame

Returns the statistics that
[`iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/iebaltab.md)
estimated, unrounded, as a data frame. For the formatted table as it is
exported, use `iebaltab(..., browse = TRUE)` instead.

## Usage

``` r
# S3 method for class 'iebaltab'
as.data.frame(
  x,
  row.names = NULL,
  optional = FALSE,
  ...,
  shape = c("wide", "long")
)
```

## Arguments

- x:

  An object returned by
  [`iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/iebaltab.md).

- row.names, optional:

  Not used; part of the generic.

- ...:

  Not used.

- shape:

  `"wide"` (default) returns one row per balance variable with one
  numeric column per statistic, named as the columns of Stata's
  `r(iebtab_rmat)` (for example `mean_0`, `se_0`, `diff_1_0`, `p_1_0`,
  `feqf`). `"long"` returns one row per statistic, which is convenient
  for filtering and plotting, and also includes the F-tests across all
  balance variables (Stata's `r(iebtab_fmat)`).

## Value

A data frame.

In the wide shape, the columns `variable` and `label` (the row title
used in the table) are followed by every statistic. Statistics that were
not computed are `NA`; the reason is in `x$rmat_codes`.

In the long shape, the columns are `variable`, `label`, `section`
(`"desc"` for group descriptive statistics, `"pair"` for pairwise tests,
`"feq"` for the F-test across groups and `"ftest"` for the F-test across
balance variables), `group` (the group code, `"t"` for the total column,
or the test pair such as `"1_0"`), `group_label` (the column title, or
`"(1)-(2)"`-style pair titles for pairs), `stat` (for example `"mean"`,
`"se"`, `"diff"`, `"p"`, `"f"`), `value`, and `missing`, the Stata
extended missing code explaining an `NA` value (`".c"`, `".n"`, ... ;
empty when the value is present). Rows for the F-test across balance
variables have `variable` and `label` set to `NA`.

## Examples

``` r
bt <- iebaltab(ie_sample, c("age", "female", "income"),
               groupvar = "treatment", control = 0, ftest = TRUE)
as.data.frame(bt)
#>   variable  label n_0 cl_0       mean_0        var_0         se_0         sd_0
#> 1      age    age 236   NA   41.2161017 1.358637e+02   0.75874489   11.6560602
#> 2   female female 240   NA    0.4291667 2.460077e-01   0.03201612    0.4959916
#> 3   income income 234   NA 3677.4461538 9.677314e+06 203.36184875 3110.8381053
#>   n_1 cl_1       mean_1        var_1         se_1         sd_1 n_2 cl_2
#> 1 178   NA   40.0280899 1.649540e+02   0.96265670   12.8434422 174   NA
#> 2 180   NA    0.4833333 2.511173e-01   0.03735099    0.5011161 180   NA
#> 3 177   NA 3802.5056497 7.781465e+06 209.67374734 2789.5277767 171   NA
#>         mean_2        var_2         se_2         sd_2 n_t cl_t mean_t var_t
#> 1   39.9712644 1.262015e+02   0.85164304   11.2339433  NA   NA     NA    NA
#> 2    0.4277778 2.461515e-01   0.03697983    0.4961365  NA   NA     NA    NA
#> 3 3757.5473684 6.247842e+06 191.14677617 2499.5684421  NA   NA     NA    NA
#>   se_t sd_t     diff_1_0 n_1_0 cl_1_0     beta_1_0      t_1_0     p_1_0
#> 1   NA   NA  -1.18801181   414     NA  -1.18801181 -0.9824859 0.3264371
#> 2   NA   NA   0.05416667   420     NA   0.05416667  1.1026867 0.2707977
#> 3   NA   NA 125.05949587   411     NA 125.05949587  0.4217322 0.6734420
#>         se_1_0      sd_1_0    nrmd_1_0    nrmb_1_0     diff_2_0 n_2_0 cl_2_0
#> 1   1.20918965   24.603370 -0.09686882 -0.09686882 -1.244837327   410     NA
#> 2   0.04912244    1.006711  0.10864614  0.10864614 -0.001388889   420     NA
#> 3 296.53767527 6011.748303  0.04232771  0.04232771 80.101214575   405     NA
#>       beta_2_0       t_2_0     p_2_0       se_2_0      sd_2_0     nrmd_2_0
#> 1 -1.244837327 -1.08529644 0.2784312   1.14700213   23.225023 -0.108748407
#> 2 -0.001388889 -0.02839593 0.9773599   0.04891155    1.002389 -0.002799818
#> 3 80.101214575  0.27752417 0.7815200 288.62788741 5808.524188  0.028386526
#>       nrmb_2_0 feqn feqcl feqf feqp
#> 1 -0.108748407   NA    NA   NA   NA
#> 2 -0.002799818   NA    NA   NA   NA
#> 3  0.028386526   NA    NA   NA   NA
long <- as.data.frame(bt, shape = "long")
long[long$stat == "p", ]
#>     variable  label section group           group_label stat     value missing
#> 30       age    age    pair   1_0 Treatment A - Control    p 0.3264371        
#> 40       age    age    pair   2_0 Treatment B - Control    p 0.2784312        
#> 48       age    age     feq  <NA>                  <NA>    p        NA      .f
#> 78    female female    pair   1_0 Treatment A - Control    p 0.2707977        
#> 88    female female    pair   2_0 Treatment B - Control    p 0.9773599        
#> 96    female female     feq  <NA>                  <NA>    p        NA      .f
#> 126   income income    pair   1_0 Treatment A - Control    p 0.6734420        
#> 136   income income    pair   2_0 Treatment B - Control    p 0.7815200        
#> 144   income income     feq  <NA>                  <NA>    p        NA      .f
#> 148     <NA>   <NA>   ftest   1_0 Treatment A - Control    p 0.4350494        
#> 152     <NA>   <NA>   ftest   2_0 Treatment B - Control    p 0.6217340        
```
