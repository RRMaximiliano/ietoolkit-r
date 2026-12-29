# iematch: matching on one continuous variable

[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
matches base observations (value 1 in a group dummy) to target
observations (value 0) that are nearest in one continuous variable, such
as a propensity score. It reproduces the Stata command `iematch`
(ietoolkit 7.5): the same algorithm, the same order of comparisons and
the same treatment of equal distances, so that every observation
receives the same partner, difference and result code as in Stata.

Each example below shows the Stata call on the left and the equivalent R
call on the right. Under each call are the number of observations per
result and group, and the first matched base observations with the ID of
their target observation, the difference and, in a many-to-one match,
the size of their group. The Stata outputs are the files that Stata
wrote when the validation do-file ran; the R outputs are computed when
this page is built. The green box under each example reports the
comparison of every observation in the data. Both languages read the
same file, `inst/extdata/ie_sample.csv`, a simulated baseline survey of
600 households: 360 treated (`tmt = 1`, split into arms A and B) and 240
controls.

## Argument names and results

The R arguments keep the Stata option names. Flags are logical arguments
in R (`m1 = TRUE`), and `if` becomes `subset`. Stata adds the new
variables to the data in memory;
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
returns the data frame with the same new variables at the end.

| Stata | R |
|----|----|
| `iematch, grpdummy(tmt) matchvar(score)` | `iematch(data, "tmt", "score")` |
| `if treatment != 2` | `subset = treatment != 2` |
| `idvar(hhid) m1 maxmatch(2) maxdiff(.05)` | `idvar = "hhid", m1 = TRUE, maxmatch = 2, maxdiff = 0.05` |
| `matchidname(pair)` and the other name options | `matchidname = "pair"` |
| `replace`, `seedok` | `replace = TRUE`, `seedok = TRUE` |
| `set type float` before the call | `type = "float"` |

The variable `_matchResult` is 1 for matched observations and 0 for
target observations that were not matched. Stata codes every other
observation with an extended missing value that gives the reason: `.d`
no match within `maxdiff()`, `.t` no more eligible target observations,
`.i` excluded by `if`, `.g` missing group dummy and `.m` missing match
variable. R has a single missing value, so
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
stores these codes as tagged missing values in the format of the haven
package: they are `NA` in R,
[`haven::na_tag()`](https://haven.tidyverse.org/reference/tagged_na.html)
returns the letter, and
[`haven::write_dta()`](https://haven.tidyverse.org/reference/read_dta.html)
writes them back as Stata’s codes. The codes are also returned as text
in `attr(result, "iematch")$result_codes`, together with the result
table that Stata prints. Stata returns no `r()` results.

The examples match on a score built from three variables. Both languages
compute it with the same operations in the same order, so the values are
identical.

Stata

``` ie-code
gen double score = consumption/1000 + ///
  educ_years/100 + hh_size/7
gen double score_inc = income/1000 + ///
  educ_years/100 + hh_size/7
```

R

``` ie-code
d <- ie_sample
d$score <- d$consumption / 1000 +
  d$educ_years / 100 + d$hh_size / 7
d$score_inc <- d$income / 1000 +
  d$educ_years / 100 + d$hh_size / 7
```

## Example 1: one-to-one match

Each household in arm A is matched to one control household. A pair is
formed when two households prefer each other, and the step is repeated
until every base household has a partner.

Stata

``` ie-code
iematch if treatment != 2, ///
  grpdummy(tmt) matchvar(score) idvar(hhid)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 153      | 0.043100   |
| 12   | 1      | 306      | 0.020329   |
| 13   | 1      | 584      | 0.016729   |
| 14   | 1      | 114      | 0.005643   |
| 15   | 1      | 445      | 0.000000   |
| 16   | 1      | 518      | 0.010014   |

R

``` ie-code
iematch(d, grpdummy = "tmt", matchvar = "score",
        idvar = "hhid", subset = treatment != 2)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 153      | 0.043100   |
| 12   | 1      | 306      | 0.020329   |
| 13   | 1      | 584      | 0.016729   |
| 14   | 1      | 114      | 0.005643   |
| 15   | 1      | 445      | 0.000000   |
| 16   | 1      | 518      | 0.010014   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

## Example 2: maximum difference and custom variable names

Base households whose nearest available control is more than 0.02 away
remain unmatched with the code `.d`.

Stata

``` ie-code
iematch if treatment != 2, ///
  grpdummy(tmt) matchvar(score) idvar(hhid) ///
  maxdiff(0.02) matchidname(pair_id) ///
  matchdiffname(pair_diff) matchresultname(match_res)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 111      | 111        |
| 0      | 0        | 129        |
| .d     | 69       | 0          |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 13   | 1      | 584      | 0.016729   |
| 14   | 1      | 114      | 0.005643   |
| 15   | 1      | 445      | 0.000000   |
| 16   | 1      | 518      | 0.010014   |
| 18   | 1      | 393      | 0.016000   |
| 19   | 1      | 598      | 0.004229   |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        maxdiff = 0.02, matchidname = "pair_id",
        matchdiffname = "pair_diff",
        matchresultname = "match_res",
        subset = treatment != 2)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 111      | 111        |
| 0      | 0        | 129        |
| .d     | 69       | 0          |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 13   | 1      | 584      | 0.016729   |
| 14   | 1      | 114      | 0.005643   |
| 15   | 1      | 445      | 0.000000   |
| 16   | 1      | 518      | 0.010014   |
| 18   | 1      | 393      | 0.016000   |
| 19   | 1      | 598      | 0.004229   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

## Example 3: missing values and a sample restriction

The group dummy is missing for arm B and the score is missing where
income is missing. Households outside the `if` condition are coded `.i`,
which takes precedence over `.g` and `.m`, as in Stata.

Stata

``` ie-code
gen double grp = tmt if treatment != 2
iematch if district != 6, ///
  grpdummy(grp) matchvar(score_inc) idvar(hhid)
```

| Result | 1 (base) | 0 (target) | missing |
|--------|----------|------------|---------|
| 1      | 148      | 148        | 0       |
| 0      | 0        | 49         | 0       |
| .i     | 30       | 40         | 30      |
| .g     | 0        | 0          | 150     |
| .m     | 2        | 3          | 0       |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 310      | 0.069143   |
| 12   | 1      | 381      | 0.015414   |
| 13   | 1      | 457      | 0.002214   |
| 14   | 1      | 398      | 0.003129   |
| 15   | 1      | 391      | 0.004600   |
| 16   | 1      | 282      | 0.339029   |

R

``` ie-code
d$grp <- ifelse(d$treatment != 2, d$tmt, NA)
iematch(d, "grp", "score_inc", idvar = "hhid",
        subset = district != 6)
```

| Result | 1 (base) | 0 (target) | missing |
|--------|----------|------------|---------|
| 1      | 148      | 148        | 0       |
| 0      | 0        | 49         | 0       |
| .i     | 30       | 40         | 30      |
| .g     | 0        | 0          | 150     |
| .m     | 2        | 3          | 0       |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 310      | 0.069143   |
| 12   | 1      | 381      | 0.015414   |
| 13   | 1      | 457      | 0.002214   |
| 14   | 1      | 398      | 0.003129   |
| 15   | 1      | 391      | 0.004600   |
| 16   | 1      | 282      | 0.339029   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

## Example 4: many-to-one match

With `m1`, every base household is matched to its nearest control, and a
control can receive several base households. `_matchCount` gives the
number of base households in each group. As in Stata, the matched base
households also carry the count of their group, and the difference shown
for a matched control is its distance to its own nearest base household.

Stata

``` ie-code
iematch, grpdummy(tmt) matchvar(score) ///
  idvar(hhid) m1
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 360      | 170        |
| 0      | 0        | 70         |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 595      | 0.018143   | 3     |
| 12   | 1      | 306      | 0.020329   | 2     |
| 13   | 1      | 584      | 0.016729   | 4     |
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 5     |
| 16   | 1      | 518      | 0.010014   | 5     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 360      | 170        |
| 0      | 0        | 70         |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 595      | 0.018143   | 3     |
| 12   | 1      | 306      | 0.020329   | 2     |
| 13   | 1      | 584      | 0.016729   | 4     |
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 5     |
| 16   | 1      | 518      | 0.010014   | 5     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

## Example 5: many-to-one match with a maximum difference

Stata

``` ie-code
iematch, grpdummy(tmt) matchvar(score) ///
  idvar(hhid) m1 maxdiff(0.01) ///
  matchcountname(n_group)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 221      | 141        |
| 0      | 0        | 99         |
| .d     | 139      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 5     |
| 18   | 1      | 387      | 0.003771   | 3     |
| 19   | 1      | 598      | 0.004229   | 2     |
| 20   | 1      | 251      | 0.001000   | 1     |
| 21   | 1      | 143      | 0.002643   | 1     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE, maxdiff = 0.01,
        matchcountname = "n_group")
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 221      | 141        |
| 0      | 0        | 99         |
| .d     | 139      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 5     |
| 18   | 1      | 387      | 0.003771   | 3     |
| 19   | 1      | 598      | 0.004229   | 2     |
| 20   | 1      | 251      | 0.001000   | 1     |
| 21   | 1      | 143      | 0.002643   | 1     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

## Example 6: at most one base household per control

With `maxmatch(1)` the 240 controls are used up before the 360 treated
households are matched. The remaining base households are coded `.t`.

Stata

``` ie-code
iematch, grpdummy(tmt) matchvar(score) ///
  idvar(hhid) m1 maxmatch(1)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 240      | 240        |
| .t     | 120      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 12   | 1      | 395      | 0.021957   | 1     |
| 14   | 1      | 451      | 0.118600   | 1     |
| 15   | 1      | 445      | 0.000000   | 1     |
| 17   | 1      | 350      | 0.075071   | 1     |
| 18   | 1      | 248      | 0.140414   | 1     |
| 19   | 1      | 598      | 0.004229   | 1     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE, maxmatch = 1)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 240      | 240        |
| .t     | 120      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 12   | 1      | 395      | 0.021957   | 1     |
| 14   | 1      | 451      | 0.118600   | 1     |
| 15   | 1      | 445      | 0.000000   | 1     |
| 17   | 1      | 350      | 0.075071   | 1     |
| 18   | 1      | 248      | 0.140414   | 1     |
| 19   | 1      | 598      | 0.004229   | 1     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

## Example 7: at most two base households per control, within 0.05

Stata

``` ie-code
iematch, grpdummy(tmt) matchvar(score) ///
  idvar(hhid) m1 maxmatch(2) maxdiff(0.05)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 307      | 184        |
| 0      | 0        | 56         |
| .d     | 53       | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 595      | 0.018143   | 2     |
| 12   | 1      | 306      | 0.020329   | 2     |
| 13   | 1      | 120      | 0.019443   | 2     |
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 2     |
| 16   | 1      | 10       | 0.011786   | 2     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE, maxmatch = 2, maxdiff = 0.05)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 307      | 184        |
| 0      | 0        | 56         |
| .d     | 53       | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 595      | 0.018143   | 2     |
| 12   | 1      | 306      | 0.020329   | 2     |
| 13   | 1      | 120      | 0.019443   | 2     |
| 14   | 1      | 157      | 0.004557   | 2     |
| 15   | 1      | 445      | 0.000000   | 2     |
| 16   | 1      | 10       | 0.011786   | 2     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

## Example 8: a string ID and replacing existing variables

The match ID takes the type of the ID variable. With `replace`,
variables that already have the names of the new variables are dropped
and created again at the end of the data.

Stata

``` ie-code
gen str4 hid = "H" + string(hhid, "%03.0f")
gen _matchResult = 99
gen _matchDiff = 99
iematch if treatment != 1, grpdummy(tmt) ///
  matchvar(score) idvar(hid) replace
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 41   | 1      | H247     | 0.014743   |
| 42   | 1      | H441     | 0.021314   |
| 43   | 1      | H342     | 0.149086   |
| 44   | 1      | H255     | 0.002429   |
| 45   | 1      | H237     | 0.000914   |
| 46   | 1      | H473     | 0.001900   |

R

``` ie-code
d$hid <- sprintf("H%03d", d$hhid)
d$`_matchResult` <- 99
d$`_matchDiff` <- 99
iematch(d, "tmt", "score", idvar = "hid",
        replace = TRUE, subset = treatment != 1)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 41   | 1      | H247     | 0.014743   |
| 42   | 1      | H441     | 0.021314   |
| 43   | 1      | H342     | 0.149086   |
| 44   | 1      | H255     | 0.002429   |
| 45   | 1      | H237     | 0.000914   |
| 46   | 1      | H473     | 0.001900   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

## Example 9: no ID variable

Without `idvar()`, Stata generates `_ID` as the row number within the
sample and uses it as the match ID; it does not keep `_ID` in the data.
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
does the same.

Stata

``` ie-code
iematch if treatment != 1, ///
  grpdummy(tmt) matchvar(score)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 41   | 1      | 167      | 0.014743   |
| 42   | 1      | 291      | 0.021314   |
| 43   | 1      | 242      | 0.149086   |
| 44   | 1      | 175      | 0.002429   |
| 45   | 1      | 157      | 0.000914   |
| 46   | 1      | 323      | 0.001900   |

R

``` ie-code
iematch(d, "tmt", "score",
        subset = treatment != 1)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 60         |
| .i     | 180      | 0          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 41   | 1      | 167      | 0.014743   |
| 42   | 1      | 291      | 0.021314   |
| 43   | 1      | 242      | 0.149086   |
| 44   | 1      | 175      | 0.002429   |
| 45   | 1      | 157      | 0.000914   |
| 46   | 1      | 323      | 0.001900   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

## Example 10: equal values and equal distances

Consumption has the same value for some pairs of a treated and a control
household. Such ties are allowed without `seedok`, and they do not
change the result. The second call uses a small dataset in which several
base observations are exactly as far from a lower as from a higher
target observation. In that case Stata prefers the higher value, and so
does
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md).

Stata

``` ie-code
iematch if treatment != 2 & hhid != 301, ///
  grpdummy(tmt) matchvar(consumption) idvar(hhid)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 59         |
| .i     | 180      | 1          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 160      | 11.500000  |
| 12   | 1      | 149      | 2.400000   |
| 13   | 1      | 469      | 3.300000   |
| 14   | 1      | 114      | 78.500000  |
| 15   | 1      | 592      | 0.500000   |
| 16   | 1      | 513      | 1.200000   |

R

``` ie-code
iematch(d, "tmt", "consumption", idvar = "hhid",
        subset = treatment != 2 & hhid != 301)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 180        |
| 0      | 0        | 59         |
| .i     | 180      | 1          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 160      | 11.500000  |
| 12   | 1      | 149      | 2.400000   |
| 13   | 1      | 469      | 3.300000   |
| 14   | 1      | 114      | 78.500000  |
| 15   | 1      | 592      | 0.500000   |
| 16   | 1      | 513      | 1.200000   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

Stata

``` ie-code
* hhid grp x: base at 2 6 10 11 16,
* targets at 1 3 5 7 9 12 14
iematch, grpdummy(grp) matchvar(x) idvar(hhid)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 5        | 5          |
| 0      | 0        | 2          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 1    | 1      | 6        | 1.000000   |
| 2    | 1      | 8        | 1.000000   |
| 3    | 1      | 9        | 1.000000   |
| 4    | 1      | 10       | 1.000000   |
| 12   | 1      | 11       | 2.000000   |

R

``` ie-code
d_equi <- data.frame(hhid = 1:12,
  grp = c(1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1),
  x = c(2, 6, 10, 11, 1, 3, 5, 7, 9, 12, 14, 16))
iematch(d_equi, "grp", "x", idvar = "hhid")
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 5        | 5          |
| 0      | 0        | 2          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 1    | 1      | 6        | 1.000000   |
| 2    | 1      | 8        | 1.000000   |
| 3    | 1      | 9        | 1.000000   |
| 4    | 1      | 10       | 1.000000   |
| 12   | 1      | 11       | 2.000000   |

**✔ Same result as Stata** — 12 observations compared one by one: result
codes and match IDs identical; largest absolute difference in the match
difference 0.0e+00.

## Example 11: duplicated values with `seedok`

Two treated households report the same income, and two others in arm B
do as well. Stata stops unless `seedok` is given, because it orders tied
observations with a random draw. In a many-to-one match, observations
with the same value always choose the same target, so the result does
not depend on the draw and R reproduces Stata exactly.

Stata

``` ie-code
set seed 20240611
iematch, grpdummy(tmt) matchvar(income) ///
  idvar(hhid) m1 seedok
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 348      | 158        |
| 0      | 0        | 76         |
| .m     | 12       | 6          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 452      | 48.500000  | 2     |
| 12   | 1      | 149      | 22.100000  | 7     |
| 13   | 1      | 52       | 0.100000   | 2     |
| 14   | 1      | 234      | 0.800000   | 4     |
| 15   | 1      | 37       | 6.100000   | 3     |
| 16   | 1      | 256      | 8.600000   | 5     |

R

``` ie-code
set.seed(20240611)
iematch(d, "tmt", "income", idvar = "hhid",
        m1 = TRUE, seedok = TRUE)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 348      | 158        |
| 0      | 0        | 76         |
| .m     | 12       | 6          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 452      | 48.500000  | 2     |
| 12   | 1      | 149      | 22.100000  | 7     |
| 13   | 1      | 52       | 0.100000   | 2     |
| 14   | 1      | 234      | 0.800000   | 4     |
| 15   | 1      | 37       | 6.100000   | 3     |
| 16   | 1      | 256      | 8.600000   | 5     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

In a one-to-one match the draw decides which of the two tied households
is paired with which control. Stata draws from its own generator after
an unstable sort, which R cannot reproduce, so the two tied households
can swap partners. Everything else is the same: the comparison below
checks that every household outside the tied pairs has the same partner
as in Stata, and that the list of matched values, differences and
partners’ values is identical.

Stata

``` ie-code
set seed 20240611
iematch if treatment != 2, grpdummy(tmt) ///
  matchvar(income) idvar(hhid) seedok
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 177      | 177        |
| 0      | 0        | 57         |
| .i     | 180      | 0          |
| .m     | 3        | 6          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 15   | 1      | 37       | 6.100000   |
| 330  | 1      | 389      | 21.200000  |

R

``` ie-code
set.seed(20240611)
iematch(d, "tmt", "income", idvar = "hhid",
        seedok = TRUE, subset = treatment != 2)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 177      | 177        |
| 0      | 0        | 57         |
| .i     | 180      | 0          |
| .m     | 3        | 6          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 15   | 1      | 389      | 21.200000  |
| 330  | 1      | 37       | 6.100000   |

**✔ Same matching as Stata up to the tied households** — 600
observations compared: result codes identical; 596 observations outside
the tied pairs have the same partner; the tied households 15 and 330
have the same income and exchange their partners in this run.

## Example 12: Stata’s default storage type

Stata stores the differences it compares in the default storage type,
which is `float` unless the user has run `set type double`. With
`type = "float"`,
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
rounds the same values to single precision at the same steps, so the
differences and the matches equal those of a Stata session with the
factory settings. The other examples on this page correspond to
`set type double`.

Stata

``` ie-code
set type float
iematch if treatment != 2 & hhid != 301, ///
  grpdummy(tmt) matchvar(consumption) ///
  idvar(hhid) maxdiff(25)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 124      | 124        |
| 0      | 0        | 115        |
| .d     | 56       | 0          |
| .i     | 180      | 1          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 160      | 11.500097  |
| 12   | 1      | 149      | 2.399951   |
| 13   | 1      | 469      | 3.300098   |
| 15   | 1      | 592      | 0.500049   |
| 16   | 1      | 513      | 1.200024   |
| 17   | 1      | 598      | 2.599902   |

R

``` ie-code
iematch(d, "tmt", "consumption", idvar = "hhid",
        maxdiff = 25, type = "float",
        subset = treatment != 2 & hhid != 301)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 124      | 124        |
| 0      | 0        | 115        |
| .d     | 56       | 0          |
| .i     | 180      | 1          |

| hhid | result | match ID | difference |
|------|--------|----------|------------|
| 11   | 1      | 160      | 11.500097  |
| 12   | 1      | 149      | 2.399951   |
| 13   | 1      | 469      | 3.300098   |
| 15   | 1      | 592      | 0.500049   |
| 16   | 1      | 513      | 1.200024   |
| 17   | 1      | 598      | 2.599902   |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes and match IDs identical; largest absolute difference in the
match difference 0.0e+00.

Stata

``` ie-code
set type float
iematch if treatment != 2 & hhid != 301, ///
  grpdummy(tmt) matchvar(consumption) ///
  idvar(hhid) m1 maxmatch(2)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 122        |
| 0      | 0        | 117        |
| .i     | 180      | 1          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 160      | 11.500097  | 2     |
| 12   | 1      | 149      | 2.399951   | 1     |
| 13   | 1      | 469      | 3.300098   | 2     |
| 14   | 1      | 98       | 9.200048   | 2     |
| 15   | 1      | 592      | 0.500049   | 1     |
| 16   | 1      | 513      | 1.200024   | 2     |

R

``` ie-code
iematch(d, "tmt", "consumption", idvar = "hhid",
        m1 = TRUE, maxmatch = 2, type = "float",
        subset = treatment != 2 & hhid != 301)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 180      | 122        |
| 0      | 0        | 117        |
| .i     | 180      | 1          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | 160      | 11.500097  | 2     |
| 12   | 1      | 149      | 2.399951   | 1     |
| 13   | 1      | 469      | 3.300098   | 2     |
| 14   | 1      | 98       | 9.200048   | 2     |
| 15   | 1      | 592      | 0.500049   | 1     |
| 16   | 1      | 513      | 1.200024   | 2     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

Under `float` storage, two different values of the match variable can
round to the same number. Stata then orders them with its random draw,
and for some draws its one-to-one loop never ends.
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
stops with an error when a round matches no observation, which is the
condition under which Stata loops forever.

## Example 13: a sample without base or without target observations

These two calls show behaviour that follows from the Stata code rather
than from its documentation. With `maxmatch()` and no base observations,
every target observation is coded as matched. With `m1` and no target
observations, every base observation is coded as matched with a missing
match ID.
[`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md)
keeps both results.

Stata

``` ie-code
iematch if tmt == 0, grpdummy(tmt) ///
  matchvar(score) idvar(hhid) m1 maxmatch(2)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 0        | 240        |
| .i     | 360      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 1    | 1      | 1        | .          | .     |
| 2    | 1      | 2        | .          | .     |
| 3    | 1      | 3        | .          | .     |
| 4    | 1      | 4        | .          | .     |
| 5    | 1      | 5        | .          | .     |
| 6    | 1      | 6        | .          | .     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE, maxmatch = 2, subset = tmt == 0)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 0        | 240        |
| .i     | 360      | 0          |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 1    | 1      | 1        | .          | .     |
| 2    | 1      | 2        | .          | .     |
| 3    | 1      | 3        | .          | .     |
| 4    | 1      | 4        | .          | .     |
| 5    | 1      | 5        | .          | .     |
| 6    | 1      | 6        | .          | .     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.

Stata

``` ie-code
iematch if tmt == 1, grpdummy(tmt) ///
  matchvar(score) idvar(hhid) m1
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 360      | 0          |
| .i     | 0        | 240        |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | .        | .          | .     |
| 12   | 1      | .        | .          | .     |
| 13   | 1      | .        | .          | .     |
| 14   | 1      | .        | .          | .     |
| 15   | 1      | .        | .          | .     |
| 16   | 1      | .        | .          | .     |

R

``` ie-code
iematch(d, "tmt", "score", idvar = "hhid",
        m1 = TRUE, subset = tmt == 1)
```

| Result | 1 (base) | 0 (target) |
|--------|----------|------------|
| 1      | 360      | 0          |
| .i     | 0        | 240        |

| hhid | result | match ID | difference | count |
|------|--------|----------|------------|-------|
| 11   | 1      | .        | .          | .     |
| 12   | 1      | .        | .          | .     |
| 13   | 1      | .        | .          | .     |
| 14   | 1      | .        | .          | .     |
| 15   | 1      | .        | .          | .     |
| 16   | 1      | .        | .          | .     |

**✔ Same result as Stata** — 600 observations compared one by one:
result codes, match IDs and match counts identical; largest absolute
difference in the match difference 0.0e+00.
