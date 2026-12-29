# ieboilstart and ietoolkit: session settings and versions

The Stata command `ieboilstart` is placed at the top of a project’s
master do-file. It reduces the risk that the same code gives different
results on different computers or in future versions of Stata: it sets
the Stata version that commands run as, harmonises memory and other
settings, and can restrict the user-written commands to those in the
project’s own ado-folder.
[`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md)
follows the same purpose in R. Many Stata settings have no counterpart
in R, and R has no command that makes it behave as an older version, so
this page describes how each setting is translated and compares with
Stata only the returned values and the error cases.

## Version control

Stata’s `version` command makes later Stata versions behave as an older
one, including its random number generator. A user-written command
cannot set the version for the rest of a do-file, so `ieboilstart`
returns the line `version 15.1` in `r(version)` and the user runs it on
the next line.

R cannot run as an older version. What it can do, and what matters most
for reproducible randomisation, is use the random number generator of an
older version: `RNGversion("4.1")` sets the generator, the normal
generator and the sampling method that R 4.1 used.
[`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md)
does three things with `versionnumber`:

1.  It checks that `versionnumber` is a valid R version between 3.6.0
    and the running version. A running version older than
    `versionnumber` is an error, because the project code may use
    features added since. Versions before 3.6.0 are not allowed because
    they sampled with a biased method.
2.  It calls `RNGversion(versionnumber)`. Because an R function may
    change the session’s settings, there is no line to run afterwards.
    The returned element `version` holds the call, and
    `eval(res$version)` applies it again, as `` `r(version)' `` does in
    Stata.
3.  It prints a reminder to call
    [`set.seed()`](https://rdrr.io/r/base/Random.html) after
    [`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md),
    because setting the generator re-initialises the random number
    stream.

Stata

``` ie-code
ieboilstart, versionnumber(15.1)
`r(version)'
```

``` ie-out
r(version): version 15.1
```

R

``` ie-code
res <- ieboilstart("4.1")
set.seed(20261228)
sample(10, 3)
```

``` ie-out
res$version: RNGversion("4.1")
RNGkind(): Mersenne-Twister, Inversion, Rejection
set.seed(20261228); sample(10, 3):
4 6 7
```

**✔ Same result as Stata** — Stata returns one value, r(version), in 4
validation calls; R returns it as res\$version, the call that sets the
version.

## Settings

The table lists every setting Stata’s `ieboilstart` applies and what
[`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md)
does in R.

| Stata setting | R counterpart | Reason |
|----|----|----|
| `version` | `RNGversion(versionnumber)` and the version check | Reproducible random numbers across R versions. |
| `set varabbrev off` | `options(warnPartialMatchDollar = TRUE, warnPartialMatchAttr = TRUE)` | R warns when `x$ab` or `attr(x, "ab")` silently matches a longer name, as an abbreviated variable name does in Stata. |
| `adopath("path", strict)` | `adopath = "path", strict = TRUE`: `.libPaths("path")` | Only packages in the project library (and R’s base packages) can be loaded, and [`install.packages()`](https://rdrr.io/r/utils/install.packages.html) installs there. |
| `adopath("path", nostrict)` | `adopath = "path", strict = FALSE`: the project library is added first | Packages in the project library take precedence. |
| `set more off` | `options(warn = 1)` as a setting of the code flow | R never pauses output. With `warn = 1`, warnings are printed when they occur, so a log shows them next to the line that caused them. |
| `pause on` | no R counterpart | [`browser()`](https://rdrr.io/r/base/browser.html) is always available. |
| `set type float` | no R counterpart | R stores every non-integer number as a double. |
| `set maxvar`, `set matsize` | no R counterpart | R has no limit on the number of variables or on matrix size. |
| `set niceness`, `min_memory`, `max_memory`, `segmentsize` | no R counterpart | The operating system manages R’s memory. |
| `clear all` | not applied | A function should not delete the user’s objects. Run the master script in a new R session instead, for example with `Rscript`. |
| `, permanently` (default) and `nopermanently` | not applied | Settings last for the session only. The R counterpart of a permanent setting is the user’s `.Rprofile`, which a package should not edit. |
| `quietly`, `veryquietly` | `quietly = TRUE`, `veryquietly = TRUE` | The same output control. |

[`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md)
also sets options that a user’s `.Rprofile` can change and that change
results or output files. It sets them to R’s defaults: `contrasts` and
`na.action` change regression estimates through the coding of factors
and the handling of missing values; `digits`, `scipen` and `OutDec`
change how numbers are printed and formatted, and therefore numbers
written to output files. `stringsAsFactors` is not set, because
[`data.frame()`](https://rdrr.io/r/base/data.frame.html) and
[`read.table()`](https://rdrr.io/r/utils/read.table.html) default to
`FALSE` since R 4.0.0 and the option is deprecated.

The returned list holds each setting with its new and previous value,
and a function that restores the previous state:

``` r

res <- ieboilstart("4.1", quietly = TRUE)
knitr::kable(res$settings)
```

| setting | value | previous |
|:---|:---|:---|
| RNGkind | Mersenne-Twister, Inversion, Rejection | Mersenne-Twister, Inversion, Rejection |
| warn | 1 | 0 |
| warnPartialMatchDollar | TRUE | FALSE |
| warnPartialMatchAttr | TRUE | FALSE |
| contrasts | c(unordered = “contr.treatment”, ordered = “contr.poly”) | c(unordered = “contr.treatment”, ordered = “contr.poly”) |
| na.action | “na.omit” | “na.omit” |
| digits | 7 | 7 |
| scipen | 0 | 0 |
| OutDec | “.” | “.” |

``` r

res$restore()
```

## Errors

[`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md)
stops with an error where Stata’s `ieboilstart` does, for the options
that have an R counterpart. The R error carries Stata’s return code in
its field `rc`. Stata’s version list is a fixed list of Stata versions;
R’s allowed versions are the R versions from 3.6.0 to the running
version, so the version cases use R version numbers.

| Stata | R | Stata return code | R return code |
|----|----|----|----|
| versionnumber(11) | ieboilstart("3.5.0") | 198 | 198 |
| versionnumber(16) | ieboilstart("4") | 198 | 198 |
| versionnumber(abc) | ieboilstart("abc") | 198 | 198 |
| versionnumber(99.0) | ieboilstart("5.0") | 198 | 198 |
| adopath("path") | ieboilstart("4.1", adopath = "path") | 198 | 198 |
| adopath("path", sloppy) | ieboilstart("4.1", adopath = "path", strict = "sloppy") | 198 | 198 |
| adopath("no/such/folder", strict) | ieboilstart("4.1", adopath = file.path("path", "no"), strict = TRUE) | 198 | 198 |

**✔ Same result as Stata** — 7 error cases compared; return codes
identical.

The other 4 Stata error cases concern options that do not exist in R
(`maxvar()`, `matsize()`, their combination with `noclear`, and the
deprecated `setmem()`); R rejects these arguments as unused.

## ietoolkit

[`ietoolkit()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ietoolkit.md)
prints and returns the version of this R package and the version of the
Stata package it ports. It also returns the lists of Stata versions and
`.dta` versions that the Stata commands accept, which
[`iesave()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iesave.md)
uses to validate its argument `version`.

Stata

``` ie-code
ietoolkit
return list
```

``` ie-out
r(version)     : 7.5
r(versiondate) : 20260331
r(dta_target_versions) : 12 13 14
```

R

``` ie-code
v <- ietoolkit()
```

``` ie-out
This version of the ietoolkit R package is version 0.1.0.
It ports version 7.5 of the Stata package ietoolkit, released on 20260331.
v$stata_version     : 7.5
v$stata_versiondate : 20260331
v$dta_target_versions : 12 13 14
```

**✔ Same result as Stata** — The ported version, its release date and
the 28 Stata versions and 3 .dta versions allowed are identical to
Stata's r().
