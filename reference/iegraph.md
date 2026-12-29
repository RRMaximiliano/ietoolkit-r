# Bar graph of treatment effects from a regression

`iegraph()` is the R port of the Stata command `iegraph`. It takes a
regression of an outcome on treatment dummies and draws one bar for the
control group and one bar for each treatment dummy, with confidence
intervals and the number of observations in each group.

## Usage

``` r
iegraph(
  model,
  varlist,
  vcov = NULL,
  df = NULL,
  cluster = NULL,
  data = NULL,
  noconfbars = FALSE,
  confbarsnone = NULL,
  confintval = 0.95,
  barlabel = FALSE,
  barcolors = NULL,
  mlabcolor = NULL,
  mlabposition = NULL,
  mlabsize = NULL,
  baroptions = NULL,
  barlabelformat = NULL,
  greyscale = FALSE,
  grayscale = FALSE,
  yzero = FALSE,
  basictitle = "",
  varlabels = FALSE,
  ignoredummytest = FALSE,
  save = NULL,
  width = 800,
  height = 480,
  ...
)
```

## Arguments

- model:

  A fitted [`stats::lm()`](https://rdrr.io/r/stats/lm.html) model with
  an intercept.

- varlist:

  Character vector with the names of the treatment dummies, as they
  appear among the coefficients of `model`.

- vcov:

  Variance matrix of the coefficients, or one of `"robust"`, `"cluster"`
  or `"cluster varname"` to compute Stata's robust or clustered
  variance. Default: the OLS variance of `model`.

- df:

  Residual degrees of freedom used for the confidence intervals and
  tests. Default: those of `model`, or `G - 1` when `vcov` is
  `"cluster"`.

- cluster:

  Cluster variable for `vcov = "cluster"`: a column name in `data` or a
  vector with one value per observation used in `model`.

- data:

  The data frame used to fit `model`. Needed for `cluster` given as a
  column name and for `varlabels`; by default it is taken from the
  `data` argument of the [`lm()`](https://rdrr.io/r/stats/lm.html) call.

- noconfbars:

  Do not draw confidence intervals.

- confbarsnone:

  Dummies in `varlist` whose confidence intervals are not drawn.

- confintval:

  Confidence level of the intervals, between 0 and 1. Default `0.95`.

- barlabel:

  Write the value of each bar above it.

- barcolors:

  Colors of the bars, recycled over the bars. Stata color names
  (`"navy"`), `"R G B"` strings and R colors are accepted.

- mlabcolor, mlabposition, mlabsize:

  Color, clock position (`12` above, `6` below, `3` right, `9` left, `0`
  centred) and size (a Stata text size such as `"medium"` or a number
  used as `cex`) of the bar labels. Require `barlabel = TRUE`.

- baroptions:

  A named list of arguments passed to
  [`graphics::rect()`](https://rdrr.io/r/graphics/rect.html) when
  drawing the bars, such as `list(border = NA)`.

- barlabelformat:

  Stata format of the bar labels, `%#.#f` or `%#.#e`. Default `"%9.1f"`.

- greyscale, grayscale:

  Use shades of gray instead of colors.

- yzero:

  Start the y-axis at zero. Ignored, with a warning, when the graph has
  both positive and negative values.

- basictitle:

  Title of the graph.

- varlabels:

  Use the variable labels of the dummies (the `label` attribute of the
  columns in `data`) in the legend instead of their names.

- ignoredummytest:

  Skip the checks that the dummies fit one of the two models described
  above.

- save:

  Path of a file to save the graph to. The format follows the extension:
  `png`, `tiff`, `jpeg`, `pdf`, `svg`, `ps` or `eps`. When `save` is
  given the graph is only written to the file.

- width, height:

  Size of the saved graph in pixels (inches times 100 for `pdf`, `svg`,
  `ps` and `eps`).

- ...:

  Graphical arguments passed to
  [`graphics::plot.default()`](https://rdrr.io/r/graphics/plot.default.html).

## Value

Invisibly, a list with

- `data`: the data set Stata prepares to draw the graph (what
  `norestore` leaves in memory), one row per bar, with `position`,
  `xlabeled`, `mean`, `coeff`, `conf_int_min`, `conf_int_max`, `obs`,
  `star` and, with `barlabel`, `label`. Values are rounded as in Stata.

- `estimates`: one row per dummy with the coefficient, standard error,
  p-value, stars, treatment mean and confidence bounds at full
  precision.

- `ctl_mean`, `ctl_sd`, `ctl_N`: mean, standard deviation and number of
  observations of the outcome in the control group.

- `df`, `tstat`, `confintval`: degrees of freedom, critical value and
  confidence level of the intervals.

- `depvar`, `yzero_ticks` (the y-axis labels used by `yzero`, or `NULL`)
  and `file` (the saved file, or `NULL`).

## Computation

The control bar is the unweighted mean of the outcome among observations
in the estimation sample for which all dummies in `varlist` are zero. It
is not the regression constant, so the two differ when the model has
covariates or fixed effects. The bar of each treatment dummy is the
control mean plus the dummy's coefficient. The confidence interval of a
treatment bar is the control mean plus `coefficient +/- t * se`, where
`t` is the `(1 + confintval) / 2` quantile of a t distribution with the
residual degrees of freedom of the regression. Stars below a bar come
from the test that the coefficient is zero (`* p < 0.10`, `** p < 0.05`,
`*** p < 0.01`). The number below each treatment bar counts the
observations in the estimation sample for which the dummy is one.

Stata writes these values to a text file with the format `%9.3f` and
reads them back to draw the graph, so the graph shows the values rounded
to three decimals. `iegraph()` does the same: `$data` holds the rounded
values that are drawn, and `$estimates` holds the values at full
precision.

## Variance and degrees of freedom

By default the variance matrix and the residual degrees of freedom are
those of the `lm` fit, which equal Stata's `regress` without a `vce()`
option. To use robust or clustered standard errors, either set `vcov` to
`"robust"`, `"cluster"` (with `cluster`) or `"cluster varname"`, in
which case the variance is computed exactly as Stata's `regress, vce()`
computes it (HC1 for robust errors, and `G - 1` degrees of freedom for
clustered errors), or pass your own variance matrix in `vcov` together
with the matching degrees of freedom in `df` (Stata uses `G - 1` with
`G` clusters).

## Model types

The dummies must fit one of two models, which the command checks unless
`ignoredummytest = TRUE`. In the first model the dummies are mutually
exclusive treatment arms and the omitted category is the control group.
In the second model, a difference-in-differences, there are exactly
three dummies (time, treatment and their interaction) and the control
bar is the control group in the first period.

## Differences from Stata

The graph is drawn with base R graphics and imitates the layout of
Stata's `stcolor` scheme; it is not pixel-identical. Stata's
`baroptions()` and twoway options are replaced by `baroptions`, a list
of arguments for
[`graphics::rect()`](https://rdrr.io/r/graphics/rect.html), and `...`,
arguments for
[`graphics::plot.default()`](https://rdrr.io/r/graphics/plot.default.html)
such as `ylim`, `ylab`, `main` or `las`, which take precedence over the
defaults as Stata's twoway options do. `norestore` has no equivalent
because the prepared data are always returned. Stata's own `.gph` format
is not available: a `save` path without an extension gets `.png`.

## Examples

``` r
d <- ie_sample
d$tmt_a <- as.numeric(d$treatment == 1)
d$tmt_b <- as.numeric(d$treatment == 2)
fit <- lm(income ~ tmt_a + tmt_b + age + educ_years, data = d)
res <- iegraph(fit, c("tmt_a", "tmt_b"), vcov = "cluster village",
               basictitle = "Treatment effect on income",
               save = file.path(tempdir(), "iegraph.png"))
res$data
#>   position xlabeled     mean   coeff conf_int_min conf_int_max obs star
#> 1        1  Control 3707.654      NA           NA           NA 230     
#> 2        2    tmt_a 3690.798 -16.857     2868.678     4512.918 175     
#> 3        3    tmt_b 3693.421 -14.234     2814.722     4572.119 165     
```
