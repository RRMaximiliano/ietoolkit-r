# Balance tables with multiple groups or treatment arms

`iebaltab()` is the R port of the Stata command `iebaltab`. It tests for
differences in the means of a set of balance variables across the groups
defined by `groupvar`, using the same regressions, variance estimators
and missing-value conventions as the Stata command, and exports the
table to CSV, Excel or LaTeX in the same layout.

## Usage

``` r
iebaltab(
  data,
  balancevars,
  groupvar,
  control = NULL,
  order = NULL,
  total = FALSE,
  onerow = FALSE,
  vce = NULL,
  cluster = NULL,
  fixedeffect = NULL,
  covariates = NULL,
  ftest = FALSE,
  feqtest = FALSE,
  weights = NULL,
  weight_type = "aweight",
  stats = NULL,
  starlevels = c(0.1, 0.05, 0.01),
  nostars = FALSE,
  format = "%9.3f",
  groupcodes = FALSE,
  grouplabels = NULL,
  totallabel = NULL,
  rowvarlabels = FALSE,
  rowlabels = NULL,
  nonote = FALSE,
  addnote = NULL,
  savexlsx = NULL,
  savecsv = NULL,
  savetex = NULL,
  texnotefile = NULL,
  replace = FALSE,
  texnotewidth = NULL,
  texcaption = NULL,
  texlabel = NULL,
  texdocument = FALSE,
  texcolwidth = NULL,
  browse = FALSE,
  subset = NULL,
  reps = 50L,
  seed = NULL
)
```

## Arguments

- data:

  A data frame.

- balancevars:

  Character vector of continuous or binary balance variables.

- groupvar:

  Name of the variable defining the groups. Numeric variables must hold
  integers; character and factor variables are converted to integer
  codes as Stata's `encode` does.

- control:

  Group code tested against all other groups. By default all groups are
  tested against each other.

- order:

  Group codes in the order the columns should appear.

- total:

  Add a column with descriptive statistics for the full sample.

- onerow:

  Report the number of observations (and clusters) in one row at the
  bottom of the table.

- vce:

  Variance estimator: `NULL` (OLS), `"robust"`, `"cluster"` (with
  `cluster`), `"cluster varname"` as in Stata, or `"bootstrap"`.

- cluster:

  Name of the cluster variable when `vce = "cluster"`.

- fixedeffect:

  Name of a single fixed-effect variable.

- covariates:

  Character vector of covariates. Factor or character covariates enter
  as indicator sets, like Stata's `i.var`.

- ftest:

  Add a row with the F-test across all balance variables for each test
  pair.

- feqtest:

  Add a column with the F-test across all groups for each balance
  variable.

- weights:

  Name of a weight variable, or a numeric vector.

- weight_type:

  One of `"aweight"`, `"fweight"`, `"pweight"` or `"iweight"` (Stata
  abbreviations are accepted).

- stats:

  Statistics to display, either as a Stata string such as
  `"desc(sd) pair(p) f(p) feq(p)"` or as a list such as
  `list(desc = "sd", pair = "p")`. Allowed values: `desc` = `se`, `var`,
  `sd`; `pair` = `diff`, `beta`, `t`, `p`, `nrmd`, `nrmb`, `se`, `sd`,
  `none`; `f` and `feq` = `f`, `p`.

- starlevels:

  Three significance levels in descending order.

- nostars:

  Do not add significance stars.

- format:

  Stata display format for non-integer values, such as `"%9.3f"`
  (default) or `"%12.2fc"`.

- groupcodes:

  Use group codes instead of value labels as column titles.

- grouplabels:

  Column titles, as a named vector (`c("0" = "Control")`) or a Stata
  string (`"0 Control @ 1 Treatment"`).

- totallabel:

  Title of the total column. Default `"Total"`.

- rowvarlabels:

  Use variable labels (the `label` attribute) as row titles.

- rowlabels:

  Row titles, as a named vector or a Stata string
  (`"age Age in years @ income Income"`).

- nonote:

  Suppress the default technical note.

- addnote:

  Text added to the note.

- savexlsx, savecsv, savetex:

  Paths to export the table to.

- texnotefile:

  Path to save the note as a separate LaTeX file.

- replace:

  Overwrite existing files.

- texnotewidth:

  Width of the LaTeX note as a multiple of `\textwidth`.

- texcaption, texlabel:

  LaTeX caption and label (require `texdocument = TRUE`).

- texdocument:

  Write a stand-alone LaTeX document.

- texcolwidth:

  Width of the first LaTeX column, such as `"5cm"`.

- browse:

  Return the table as a data frame instead of an `iebaltab` object, the
  counterpart of Stata's `browse` option, which replaces the data in
  memory with the table. The data frame has one character column per
  table column, named `v1`, `v2`, ... as in Stata, and the full
  `iebaltab` object is kept in its `"iebaltab"` attribute. Files
  requested with `savecsv` and the other export arguments are still
  written.

- subset:

  Optional logical expression evaluated in `data`, the equivalent of
  Stata's `if`.

- reps, seed:

  Replications and seed for `vce = "bootstrap"`.

## Value

An object of class `iebaltab`: a list with the result matrices `rmat`
and `fmat` (named exactly as Stata's `r(iebtab_rmat)` and
`r(iebtab_fmat)`), the missing-value codes `rmat_codes` and
`fmat_codes`, the exported `table` as a character matrix, and the
`note`. The object prints as a formatted table, and
[as.data.frame()](https://www.rrmaximiliano.com/ietoolkit-r/reference/as.data.frame.iebaltab.md)
converts the statistics to a data frame. With `browse = TRUE`, the
formatted table as a data frame.

## Estimation

For each balance variable and group, the descriptive statistics come
from `reg balancevar if groupvar == code [weights], vce()`: the mean is
the constant, the variance is `rss / df_r`, and the standard deviation
is the standard error of the mean times `sqrt(N)`. For each test pair
the statistics come from regressing the balance variable on a dummy that
is 1 for the first group and 0 for the second, plus `covariates` and
`fixedeffect` indicators. The F-test across balance variables (`ftest`)
regresses the pair dummy on all balance variables and tests them
jointly; the F-test across groups (`feqtest`) regresses each balance
variable on group indicators and tests them jointly. Robust errors use
the HC1 correction and clustered errors use Stata's
`(N-1)/(N-k) * G/(G-1)` correction with `G - 1` degrees of freedom,
exactly as Stata's `regress`.

## Missing value codes

Statistics that cannot be computed are `NA` in `rmat`/`fmat`, and the
matching cell of `rmat_codes`/`fmat_codes` holds the Stata extended
missing code that explains why: `.b` bootstrap (no variance), `.c` no
clusters, `.f` F-test not requested, `.m` section skipped with
`stats = "pair(none)"`, `.n` R-squared undefined, `.o` a balance
variable was omitted from the F-test, `.t` no total column, `.v`
R-squared of one.

## See also

[`as.data.frame.iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/as.data.frame.iebaltab.md)
for the statistics as a data frame.

## Examples

``` r
bt <- iebaltab(ie_sample, c("age", "female", "educ_years", "income"),
               groupvar = "treatment", control = 0, total = TRUE,
               vce = "cluster", cluster = "village", feqtest = TRUE)
bt
#>                              (1)                    (2)                      (3)                      (4)               F-test for balance                      (3)-(2)                      (4)-(2)
#>                             Total                Control              Treatment A              Treatment B               across all groups              Pairwise t-test              Pairwise t-test
#> Variable    N/Clusters  Mean/(SE)  N/Clusters  Mean/(SE)  N/Clusters    Mean/(SE)  N/Clusters    Mean/(SE)  N/Clusters      F-stat/P-value  N/Clusters  Mean difference  N/Clusters  Mean difference
#> ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
#> age                588     40.488         236     41.216         178       40.028         174       39.971         588               0.713         414           -1.188         410           -1.245
#>                     60    (0.515)          24    (0.780)          18      (0.853)          18      (1.083)          60               0.494          42                           42                 
#> female             600      0.445         240      0.429         180        0.483         180        0.428         600               0.600         420            0.054         420           -0.001
#>                     60    (0.022)          24    (0.035)          18      (0.044)          18      (0.039)          60               0.552          42                           42                 
#> educ_years         600      7.173         240      7.033         180        7.328         180        7.206         600               0.183         420            0.294         420            0.172
#>                     60    (0.192)          24    (0.331)          18      (0.381)          18      (0.286)          60               0.833          42                           42                 
#> income             582   3739.015         234   3677.446         177     3802.506         171     3757.547         582               0.036         411          125.059         405           80.101
#>                     60  (193.738)          24  (360.410)          18    (311.603)          18    (317.726)          60               0.965          42                           42                 
#> 
#> 
#> If the table includes missing values (.n, .o, .v etc.) see the Missing values
#> section in the help file for the Stata command iebaltab for definitions of
#> these values. Significance: ***=.01, **=.05, *=.1. Errors are clustered at
#> variable: [village]. Full user input as written by user: [iebaltab(data =
#> ie_sample, balancevars = c("age", "female", "educ_years", "income"), groupvar =
#> "treatment", control = 0, total = TRUE, vce = "cluster", cluster = "village",
#> feqtest = TRUE)]
bt$rmat["income", "p_1_0"]
#> [1] 0.7920126

# The statistics as a data frame, one row per balance variable ...
head(as.data.frame(bt)[, c("variable", "mean_0", "mean_1", "diff_1_0", "p_1_0")])
#>     variable       mean_0       mean_1     diff_1_0     p_1_0
#> 1        age   41.2161017   40.0280899  -1.18801181 0.3042875
#> 2     female    0.4291667    0.4833333   0.05416667 0.3350399
#> 3 educ_years    7.0333333    7.3277778   0.29444444 0.5578109
#> 4     income 3677.4461538 3802.5056497 125.05949587 0.7920126
# ... or one row per statistic
head(as.data.frame(bt, shape = "long"))
#>   variable label section group group_label stat        value missing
#> 1      age   age    desc     0     Control    n  236.0000000        
#> 2      age   age    desc     0     Control   cl   24.0000000        
#> 3      age   age    desc     0     Control mean   41.2161017        
#> 4      age   age    desc     0     Control  var 1388.1729919        
#> 5      age   age    desc     0     Control   se    0.7795351        
#> 6      age   age    desc     0     Control   sd   11.9754452        

# The formatted table as a data frame, as Stata's browse option shows it
tab <- iebaltab(ie_sample, c("age", "female"), groupvar = "treatment",
                control = 0, browse = TRUE)
tab
#>                                                                                                                                                                                                                                                                                                                                                                    v1
#> 1                                                                                                                                                                                                                                                                                                                                                                    
#> 2                                                                                                                                                                                                                                                                                                                                                                    
#> 3                                                                                                                                                                                                                                                                                                                                                            Variable
#> 4                                                                                                                                                                                                                                                                                                                                                                 age
#> 5                                                                                                                                                                                                                                                                                                                                                                    
#> 6                                                                                                                                                                                                                                                                                                                                                              female
#> 7                                                                                                                                                                                                                                                                                                                                                                    
#> 8 If the table includes missing values (.n, .o, .v etc.) see the Missing values section in the help file for the Stata command iebaltab for definitions of these values. Significance: ***=.01, **=.05, *=.1. Full user input as written by user: [iebaltab(data = ie_sample, balancevars = c("age", "female"), groupvar = "treatment", control = 0, browse = TRUE)] 
#>    v2        v3  v4          v5  v6          v7  v8              v9 v10
#> 1          (1)             (2)             (3)              (2)-(1)    
#> 2       Control     Treatment A     Treatment B     Pairwise t-test    
#> 3   N Mean/(SE)   N   Mean/(SE)   N   Mean/(SE)   N Mean difference   N
#> 4 236    41.216 178      40.028 174      39.971 414          -1.188 410
#> 5       (0.759)         (0.963)         (0.852)                        
#> 6 240     0.429 180       0.483 180       0.428 420           0.054 420
#> 7       (0.032)         (0.037)         (0.037)                        
#> 8                                                                      
#>               v11
#> 1         (3)-(1)
#> 2 Pairwise t-test
#> 3 Mean difference
#> 4          -1.245
#> 5                
#> 6          -0.001
#> 7                
#> 8                
```
