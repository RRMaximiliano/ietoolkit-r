# Drop observations with a check on how many are dropped

`iedropone()` is the R port of the Stata command `iedropone`. It drops
the rows of `data` that satisfy `condition`, but only after checking
that exactly `numobs` rows satisfy it. If more or fewer rows match, the
function stops with an error and nothing is dropped. This protects a
cleaning script against silently dropping a different set of
observations after the raw data change.

## Usage

``` r
iedropone(
  data,
  condition,
  numobs = 1,
  mvar = NULL,
  mval = NULL,
  zerook = FALSE
)
```

## Arguments

- data:

  A data frame.

- condition:

  A logical expression evaluated in `data`, the equivalent of Stata's
  `if` condition. It may be omitted when `mvar` and `mval` are used.

- numobs:

  The number of rows that must match the condition (for each value in
  `mval`). Default 1.

- mvar:

  Name of a variable for which several values are dropped. Must be used
  together with `mval`.

- mval:

  Vector of values of `mvar` to drop. Values that contain spaces need no
  special quoting, unlike in Stata.

- zerook:

  Allow that no row matches the condition. A count that is positive but
  different from `numobs` is still an error.

## Value

`data` without the dropped rows. Column attributes such as variable and
value labels are kept. The number of rows dropped is reported in a
message.

## Details

With `mvar` and `mval`, the check is done separately for each value in
`mval`: for each value `v`, exactly `numobs` rows must satisfy
`condition & mvar == v`. All values are checked before any row is
dropped, as in Stata.

## Missing values

Stata treats a missing numeric value as larger than any number, so
`iedropone if age > 80` also matches observations with a missing `age`.
In R a comparison with `NA` is `NA`, and `iedropone()` does not drop
rows where `condition` is `NA`, as
[`base::subset()`](https://rdrr.io/r/base/subset.html) does. To
reproduce the Stata selection, add the missing values explicitly:
`age > 80 | is.na(age)`.

## Examples

``` r
d <- iedropone(ie_sample, hhid == 17)
#> 1 observation was dropped
nrow(d)
#> [1] 599

# Exactly 10 households live in village 3
d <- iedropone(ie_sample, village == 3, numobs = 10)
#> 10 observations were dropped

# One household per value of hhid, all within district 2
d <- iedropone(ie_sample, district == 2, mvar = "hhid", mval = c(101, 105, 110))
#> 3 observations were dropped

# An error: ten households, not one, live in village 3
try(iedropone(ie_sample, village == 3))
#> Error : There are more than exactly 1 observation that match the drop condition "village == 3". No observations dropped.
```
