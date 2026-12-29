# iedropone: drop observations with a check on how many

[`iedropone()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iedropone.md)
drops the observations that satisfy a condition, but only after checking
that the number of observations that satisfy it is exactly the number
expected (one by default). If more or fewer observations match, it stops
with an error and drops nothing. A cleaning script that drops a known
faulty observation therefore fails, instead of silently dropping
different observations, when the raw data change. The function
reproduces the Stata command `iedropone` (ietoolkit 7.5).

Each example below shows the Stata call on the left and the R call on
the right. The Stata results are the households that remained when the
validation do-file ran; the R results are computed when this page is
built. Both languages read the same file, `inst/extdata/ie_sample.csv`,
with 600 households in 60 villages.

## Argument names

| Stata                          | R                                        |
|--------------------------------|------------------------------------------|
| `iedropone if hhid == 17`      | `d <- iedropone(d, hhid == 17)`          |
| `numobs(10)`                   | `numobs = 10`                            |
| `mvar(hhid) mval(101 105 110)` | `mvar = "hhid", mval = c(101, 105, 110)` |
| `mval("North Region" South)`   | `mval = c("North Region", "South")`      |
| `zerook`                       | `zerook = TRUE`                          |

Stata changes the data in memory; R returns the data without the dropped
rows, with variable and value labels kept, and reports the number of
rows dropped in a message.

## Example 1: one observation

Stata

``` ie-code
iedropone if hhid == 17
```

``` ie-out
1 observation was dropped
599 households remain
```

R

``` ie-code
d <- iedropone(ie_sample, hhid == 17)
```

``` ie-out
1 observation was dropped
599 households remain
```

**✔ Same result as Stata** — The 599 households that remain are
identical (compared on hhid, in order).

## Example 2: a known number of observations

Stata

``` ie-code
iedropone if village == 3, numobs(10)
```

``` ie-out
10 observations were dropped
590 households remain
```

R

``` ie-code
d <- iedropone(ie_sample, village == 3,
               numobs = 10)
```

``` ie-out
10 observations were dropped
590 households remain
```

**✔ Same result as Stata** — The 590 households that remain are
identical (compared on hhid, in order).

## Example 3: several values of one variable

With `mvar` and `mval`, the check applies to each value separately:
exactly one household (or `numobs` households) must match the condition
and each value. All values are checked before anything is dropped.

Stata

``` ie-code
iedropone if district == 2, ///
  mvar(hhid) mval(101 105 110)
```

``` ie-out
3 observations were dropped
597 households remain
```

R

``` ie-code
d <- iedropone(ie_sample, district == 2,
               mvar = "hhid",
               mval = c(101, 105, 110))
```

``` ie-out
3 observations were dropped
597 households remain
```

**✔ Same result as Stata** — The 597 households that remain are
identical (compared on hhid, in order).

Stata

``` ie-code
iedropone, mvar(district_name) ///
  mval(Alto Bajo) numobs(100)
```

``` ie-out
200 observations were dropped
400 households remain
```

R

``` ie-code
d <- iedropone(ie_sample,
               mvar = "district_name",
               mval = c("Alto", "Bajo"),
               numobs = 100)
```

``` ie-out
200 observations were dropped
400 households remain
```

**✔ Same result as Stata** — The 400 households that remain are
identical (compared on hhid, in order).

## Example 4: no match allowed

Stata

``` ie-code
iedropone if hhid == 9999, zerook
```

``` ie-out
0 observations were dropped
600 households remain
```

R

``` ie-code
d <- iedropone(ie_sample, hhid == 9999,
               zerook = TRUE)
```

``` ie-out
0 observations were dropped
600 households remain
```

**✔ Same result as Stata** — The 600 households that remain are
identical (compared on hhid, in order).

## Missing values

Stata treats a missing number as larger than every number, so the
condition `age > 75` is true for the 12 households with a missing age as
well as for the one household older than 75. In R, `age > 75` is `NA`
for a missing age, and
[`iedropone()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iedropone.md)
does not drop rows where the condition is `NA`, as
[`subset()`](https://rdrr.io/r/base/subset.html) does not. To select the
same households as Stata, the R condition must include the missing
values explicitly:

Stata

``` ie-code
iedropone if age > 75, numobs(13)
```

``` ie-out
13 observations were dropped
587 households remain
```

R

``` ie-code
d <- iedropone(ie_sample,
               age > 75 | is.na(age),
               numobs = 13)
```

``` ie-out
13 observations were dropped
587 households remain
```

**✔ Same result as Stata** — The 587 households that remain are
identical (compared on hhid, in order).

Without `is.na(age)`, the R condition matches one household, so
`iedropone(ie_sample, age > 75)` drops it, while Stata’s
`iedropone if age > 75` stops with an error because 13 households match.
The table below includes this case.

## Errors

[`iedropone()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iedropone.md)
stops with an error in the same cases as Stata, and drops nothing. The R
error carries Stata’s return code in its field `rc`, which the table
compares. Stata kept all 600 observations after every error.

| Stata | R | Stata return code | R return code |
|----|----|----|----|
| iedropone if hhid == 9999 | iedropone(d, hhid == 9999) | 2000 | 2000 |
| iedropone if village == 3 | iedropone(d, village == 3) | 912 | 912 |
| iedropone if village == 3, numobs(11) | iedropone(d, village == 3, numobs = 11) | 910 | 910 |
| iedropone if village == 3, zerook | iedropone(d, village == 3, zerook = TRUE) | 912 | 912 |
| iedropone if district == 2, mvar(hhid) mval(101 9999 110) | iedropone(d, district == 2, mvar = "hhid", mval = c(101, 9999, 110)) | 2000 | 2000 |
| iedropone, mvar(district_name) mval(Alto Bajo) | iedropone(d, mvar = "district_name", mval = c("Alto", "Bajo")) | 912 | 912 |
| iedropone if hhid == 1, mvar(hhid) | iedropone(d, hhid == 1, mvar = "hhid") | 197 | 197 |
| iedropone if hhid == 1, mval(1) | iedropone(d, hhid == 1, mval = 1) | 197 | 197 |
| iedropone | iedropone(d) | 197 | 197 |
| iedropone if hhid == 1, numobs(0) | iedropone(d, hhid == 1, numobs = 0) | 125 | 125 |
| iedropone if hhid == 1, numobs(1.5) | iedropone(d, hhid == 1, numobs = 1.5) | 126 | 126 |
| iedropone, mvar(nosuchvar) mval(1) | iedropone(d, mvar = "nosuchvar", mval = 1) | 111 | 111 |
| iedropone, mvar(hhid) mval(abc) | iedropone(d, mvar = "hhid", mval = "abc") | 111 | 111 |
| iedropone if age \> 75 | iedropone(d, age \> 75 \| is.na(age)) | 912 | 912 |

**✔ Same result as Stata** — 14 error cases compared; return codes
identical.

The error messages name the condition that failed, as in Stata:

``` r

iedropone(ie_sample, district == 2, mvar = "hhid", mval = c(101, 9999, 110))
```

    ## Error:
    ## ! No observation matches the drop condition "district == 2 & hhid == 9999". Consider using `zerook = TRUE` to suppress this error. No observations dropped.
