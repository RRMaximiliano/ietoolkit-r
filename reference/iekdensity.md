# Kernel densities of an outcome by treatment arm

`iekdensity()` is the R port of the Stata command `iekdensity`. It draws
the kernel density of a variable for each treatment arm, and can add
vertical lines at a statistic of each arm and a note with the treatment
effect estimated by regression.

## Usage

``` r
iekdensity(
  data,
  var,
  by,
  subset = NULL,
  weights = NULL,
  weight_type = "aweight",
  color = NULL,
  stat = NULL,
  statstyle = NULL,
  effect = FALSE,
  control = NULL,
  effectformat = NULL,
  absorb = NULL,
  regressionoptions = NULL,
  kdensityoptions = NULL,
  save = NULL,
  width = 800,
  height = 581,
  ...
)
```

## Arguments

- data:

  A data frame.

- var:

  Name of the numeric outcome whose distribution is drawn.

- by:

  Name of the numeric treatment variable (a dummy or a variable with one
  integer code per arm). Value labels (the `labels` attribute) are used
  in the legend.

- subset:

  Optional logical expression evaluated in `data`, the equivalent of
  Stata's `if`.

- weights:

  Name of a weight variable, or a numeric vector.

- weight_type:

  `"aweight"` or `"fweight"` (Stata abbreviations are accepted).

- color:

  Colors of the arms, one per arm in the order of the codes of `by`.
  Stata color names, `"R G B"` strings and R colors are accepted.
  Default: Stata's navy, maroon, forest green, dark orange, teal and
  cranberry.

- stat:

  Statistic drawn as a vertical line for each arm: `"mean"`, `"min"`,
  `"max"`, `"p1"`, `"p5"`, `"p10"`, `"p25"`, `"p50"` (or `"median"`),
  `"p75"`, `"p90"`, `"p95"` or `"p99"`.

- statstyle:

  Style of the statistic lines: a list of arguments for
  [`graphics::abline()`](https://rdrr.io/r/graphics/abline.html) such as
  `list(lty = 1, lwd = 2)`, or a Stata string such as
  `"lpattern(solid) lwidth(thick)"`. Requires `stat`.

- effect:

  Add a note with the treatment effect.

- control:

  Code of `by` for the control arm. Required for the treatment effect
  when `by` is not a 0/1 dummy.

- effectformat:

  Stata format of the coefficients and standard errors in the note (`f`,
  `fc`, `g`, `gc` or `e`). Default `"%9.3f"`.

- absorb:

  Name of a fixed-effects variable for the treatment-effect regression
  (Stata's `areg, absorb()`). Requires `effect`.

- regressionoptions:

  Variance options of the treatment-effect regression as a Stata string,
  such as `"vce(cluster village)"` or `"robust"`. Requires `effect`.

- kdensityoptions:

  Kernel options as a Stata string, such as
  `"kernel(epan2) bwidth(500) n(100)"`, or a list with elements
  `kernel`, `bwidth` and `n`.

- save:

  Path of a file to save the graph to (`png`, `tiff`, `jpeg`, `pdf`,
  `svg`, `ps` or `eps`). When `save` is given the graph is only written
  to the file.

- width, height:

  Size of the saved graph in pixels (inches times 100 for vector
  formats).

- ...:

  Graphical arguments passed to
  [`graphics::plot.default()`](https://rdrr.io/r/graphics/plot.default.html).

## Value

Invisibly, a list with

- `densities`: a data frame with the arm code (`group`), its legend
  `label`, the evaluation points `x` and the `density`.

- `bandwidths`: one row per arm with the bandwidth, kernel, number of
  points and number of observations.

- `stats`: one row per arm with the value of `stat` (or `NULL`).

- `effect`: one row per treatment arm with the coefficient, standard
  error, p-value and stars (or `NULL`), `N` the number of observations
  in the regression, and `note` the lines of the note.

- `fit`: the treatment-effect regression (coefficients `b`, variance
  `V`, `df_r` and so on), or `NULL`.

## Kernel density

Stata draws each density with `twoway kdensity`, and `iekdensity()`
computes the same estimate. The density is evaluated at `n` equally
spaced points (300 by default) from the minimum to the maximum of the
variable in the arm. The default kernel is Stata's Epanechnikov kernel,
`K(z) = 3/4 (1 - z^2/5) / sqrt(5)` for `|z| < sqrt(5)`. The estimate is
computed exactly at each point, whereas
[`stats::density()`](https://rdrr.io/r/stats/density.html) bins the data
and uses a different default bandwidth and grid. The default bandwidth
is Stata's `0.9 * min(sd, IQR / 1.349) / N^(1/5)`, where the standard
deviation, the quartiles and `N` are those of Stata's
`summarize, detail`, with weights when weights are given. The other
kernels are `epan2`, `biweight`, `cosine`, `gaussian`, `parzen`,
`rectangle` and `triangle`, defined as in Stata.

## Statistics and treatment effects

`stat` adds a dashed vertical line for each arm at the unweighted
statistic Stata's `summarize, detail` reports (`mean`, `min`, `max`, or
a percentile `p1` to `p99`; `"median"` is accepted for `p50`). With
`effect = TRUE` the outcome is regressed on the treatment indicator (two
arms) or on one indicator per treatment arm with `control` as the
omitted arm, with `absorb` fixed effects and the variance estimator in
`regressionoptions`. The note reports each coefficient and its standard
error in `effectformat`, stars for p-values below 0.10, 0.05 and 0.01,
and the number of observations. As in Stata, the arms in the note of a
multi-arm graph are numbered 1, 2, ... in the order of their codes, not
by their codes.

## Differences from Stata

The graph is drawn with base R graphics in the style of Stata's
`s2color` scheme, which `iekdensity` sets when no colors are given; it
is not pixel-identical. Stata's twoway options are replaced by `...`,
arguments for
[`graphics::plot.default()`](https://rdrr.io/r/graphics/plot.default.html)
such as `xlim`, `main` or `xlab`. `kdensityoptions` supports
[`kernel()`](https://rdrr.io/r/stats/kernel.html), `bwidth()` and `n()`;
other `kdensity` options (line styles) are ignored with a warning.
`regressionoptions` supports `robust`, `vce(robust)`, `vce(cluster var)`
and `cluster(var)`. Importance weights are not allowed because Stata's
`twoway kdensity` does not allow them.

## Examples

``` r
res <- iekdensity(ie_sample, "consumption", by = "treatment", stat = "mean",
                  effect = TRUE, control = 0, absorb = "district",
                  regressionoptions = "vce(cluster village)",
                  save = file.path(tempdir(), "iekdensity.png"))
res$effect
#>   arm     beta       se    pvalue stars
#> 1   1 22.72528 239.8921 0.9248493      
#> 2   2 12.93139 247.9937 0.9585901      
res$note
#> [1] "{bf:Treatment effects} ="            
#> [2] "  [treatment == 1] 22.725 (239.892);"
#> [3] "  [treatment == 2] 12.931 (247.994);"
#> [4] "  N = 600."                          
```
