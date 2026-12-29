# Match base observations to target observations on one continuous variable

`iematch()` is the R port of the Stata command `iematch`. Observations
with `grpdummy == 1` (base observations) are matched to the observations
with `grpdummy == 0` (target observations) that are nearest in
`matchvar`. The function returns `data` with the same new variables,
holding the same values, as the Stata command adds to the data in
memory.

## Usage

``` r
iematch(
  data,
  grpdummy,
  matchvar,
  idvar = NULL,
  m1 = FALSE,
  maxdiff = NULL,
  maxmatch = NULL,
  seedok = FALSE,
  matchidname = NULL,
  matchdiffname = NULL,
  matchresultname = NULL,
  matchcountname = NULL,
  replace = FALSE,
  subset = NULL,
  type = c("double", "float")
)
```

## Arguments

- data:

  A data frame.

- grpdummy:

  Name of the group dummy: 1 for base observations, 0 for target
  observations, `NA` for observations excluded from the match.

- matchvar:

  Name of the numeric variable to match on.

- idvar:

  Name of a variable that uniquely and fully identifies the observations
  in the sample. If `NULL`, the row number within the sample is used, as
  Stata's generated `_ID` variable.

- m1:

  Allow many-to-one matches.

- maxdiff:

  Maximum difference in `matchvar` allowed in a match. A positive
  number.

- maxmatch:

  Maximum number of base observations matched to each target
  observation. A positive integer; requires `m1 = TRUE`.

- seedok:

  Allow duplicated values of `matchvar` within the base or the target
  observations (see the section on ties).

- matchidname, matchdiffname, matchresultname, matchcountname:

  Names of the new variables. Defaults `_matchID`, `_matchDiff`,
  `_matchResult` and `_matchCount`; `matchcountname` requires
  `m1 = TRUE`.

- replace:

  Replace existing variables with the names of the new variables.

- subset:

  Optional logical expression evaluated in `data`, the equivalent of
  Stata's `if`.

- type:

  Storage type of the computed values, `"double"` (default) or `"float"`
  (see the section on storage type).

## Value

`data` with the new variables added at the end (existing variables of
the same names are replaced when `replace = TRUE`):

- `_matchResult`:

  1 matched, 0 target observation not matched, and `NA` otherwise. As in
  Stata, each `NA` carries the reason as a tagged missing value in the
  format of the haven package: `.d` no match within `maxdiff`, `.t` no
  more eligible target observations, `.i` excluded by `subset`, `.g`
  missing `grpdummy`, `.m` missing `matchvar`. Read the codes with
  [`haven::na_tag()`](https://haven.tidyverse.org/reference/tagged_na.html)
  or from the `result_codes` element described below. The variable has
  Stata's variable label and value labels as `label` and `labels`
  attributes.

- `_matchID`:

  The ID of the target observation of the pair or group, of the same
  type as `idvar`.

- `_matchDiff`:

  The difference in `matchvar` within the pair, or between a base
  observation and its target in a many-to-one match.

- `_matchCount`:

  Only with `m1 = TRUE`: the number of base observations in the group.

The Stata command returns no `r()` results. The R function attaches the
attribute `"iematch"`, a list with `result_codes` (the result of each
row as Stata writes it: `"1"`, `"0"`, `".d"`, `".t"`, `".i"`, `".g"`,
`".m"`), `table` (the result table Stata prints: number of base, target
and, if any, missing-group observations per result), `excluded` (the
notes on excluded observations) and `names` (the names of the new
variables). The table and notes are also shown as messages.

## Matching algorithm

In a one-to-one match each unmatched observation prefers the nearest
unmatched observation of the other group. When two observations are
equally far below and above, the observation with the higher value in
`matchvar` is preferred. Pairs that prefer each other are matched, and
the step is repeated until every base observation is matched or excluded
by `maxdiff`. A many-to-one match (`m1 = TRUE`) matches every base
observation to its preferred target observation in a single step. With
`maxmatch`, the many-to-one match proceeds in rounds as the one-to-one
match does, and a target observation leaves the pool once `maxmatch`
base observations are matched to it. The implementation follows the
Stata code step by step, including its sort orders and its treatment of
missing values, so that the matches are the same as Stata's.

## Ties and randomness

Stata breaks ties in `matchvar` with a uniform random variable drawn
after `set seed`. Without `seedok`, both commands stop when two base
observations or two target observations share a value of `matchvar`.
Ties between one base and one target observation are allowed; they
cannot change the result, and the R results then equal Stata's. With
`seedok = TRUE` and duplicated values, R breaks the ties with
[`stats::runif()`](https://rdrr.io/r/stats/Uniform.html), so the match
is reproducible in R after
[`set.seed()`](https://rdrr.io/r/base/Random.html), but it is not the
same draw as Stata's (Stata draws from its KISS32 generator under
version 12 after an unstable sort), and tied observations may be matched
to different partners than in Stata. The matched values, differences and
counts per value of `matchvar` are the same.

## Storage type

Stata stores the working and output variables in the default storage
type (`set type`). `type = "double"` reproduces Stata under
`set type double`. `type = "float"` reproduces Stata's factory setting,
`set type float`: the values compared and the differences in
`_matchDiff` are then rounded to single precision, as Stata rounds them,
and can select different matches when two candidates are almost equally
far away.

## Stata quirks kept in the port

The default `_ID` variable is the row number within the sample defined
by `subset` and is not added to the data. In a many-to-one match without
`maxmatch`, `_matchDiff` of a matched target observation is its distance
to its own nearest base observation, and matched base observations also
receive the `_matchCount` of their group. With `maxmatch` and no base
observations, every target observation is coded as matched. Stata's
one-to-one and `maxmatch` loops can run forever when rounding (under
`type = "float"`) makes two observations prefer each other's neighbours
in a cycle; R stops with an error in that situation instead.

## Examples

``` r
d <- ie_sample
d$score <- d$consumption / 1000 + d$educ_years / 100 + d$hh_size / 7

# One-to-one match of Treatment A to Control households
m <- iematch(d, grpdummy = "tmt", matchvar = "score", idvar = "hhid",
             subset = treatment != 2)
#> Observations are excluded from the matching for the following reasons:
#> 180 observation(s) were excluded in `subset`: (treatment != 2).
#> Output of matching result:
#>                         1 (base) 0 (target)
#> 1 Matched                    180        180
#> 0 Not matched                  0         60
#> .i Excluded using if/in      180          0
#> N per group                  360        240
head(m[m$treatment == 1, c("hhid", "score", "_matchResult", "_matchID",
                            "_matchDiff")])
#>    hhid    score _matchResult _matchID   _matchDiff
#> 11   11 4.395114            1      153 4.310000e-02
#> 12   12 3.674629            1      306 2.032857e-02
#> 13   13 3.570871            1      584 1.672857e-02
#> 14   14 1.796329            1      114 5.642857e-03
#> 15   15 2.346729            1      445 4.440892e-16
#> 16   16 2.760943            1      518 1.001429e-02
attr(m, "iematch")$table
#>                         1 (base) 0 (target)
#> 1 Matched                    180        180
#> 0 Not matched                  0         60
#> .i Excluded using if/in      180          0
#> N per group                  360        240

# Many-to-one match, at most two base observations per target
m1 <- iematch(d, grpdummy = "tmt", matchvar = "score", idvar = "hhid",
              m1 = TRUE, maxmatch = 2, maxdiff = 0.05)
#> Output of matching result:
#>                              1 (base) 0 (target)
#> 1 Matched                         307        184
#> 0 Not matched                       0         56
#> .d No match within maxdiff()       53          0
#> N per group                       360        240
table(attr(m1, "iematch")$result_codes, m1$tmt)
#>     
#>        0   1
#>   .d   0  53
#>   0   56   0
#>   1  184 307
```
