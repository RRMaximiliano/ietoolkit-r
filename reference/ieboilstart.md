# Harmonise R settings at the top of a master script

`ieboilstart()` is the R counterpart of the Stata command `ieboilstart`.
Placed at the top of a project's master script, it reduces the risk that
the same code gives different results on different computers or in
different versions of R. It checks the running R version against
`versionnumber`, sets the random number generator to the one used by
that version of R, sets options that change results or output files to
fixed values, and optionally sets the project's package library. It
reports what it changed and returns the settings, including a function
that restores the previous state.

## Usage

``` r
ieboilstart(
  versionnumber,
  adopath = NULL,
  strict = NULL,
  quietly = FALSE,
  veryquietly = FALSE
)
```

## Arguments

- versionnumber:

  The R version the project uses, as a string such as `"4.3"` or
  `"4.3.2"`. A number such as `4.3` is accepted, but a string is safer
  (the number `4.10` would be read as `"4.1"`).

- adopath:

  Optional path to the project's package library, the counterpart of
  Stata's project ado-folder. The folder must exist.

- strict:

  Required when `adopath` is used. `TRUE` (Stata's `strict`) makes the
  project library the only library apart from R's base library, so that
  only packages installed in it can be loaded, and
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  installs there. `FALSE` (Stata's `nostrict`) puts the project library
  first and keeps the other libraries. Packages that are already loaded
  stay loaded.

- quietly:

  Suppress the list of settings and the disclaimer.

- veryquietly:

  Suppress all output.

## Value

Invisibly, a list of class `ieboilstart` with

- `version`: the call `RNGversion("versionnumber")`, the counterpart of
  Stata's `r(version)`;

- `versionnumber` and `r_version`: the requested and the running R
  version;

- `settings`: a data frame with each setting, its new value and its
  previous value;

- `restore`: a function that restores the random number generator, its
  state, the options and the library paths to their values before the
  call.

## Version control

Stata's `version` command makes Stata behave as an older version. R has
no such command, so `ieboilstart()` does what R allows:

- It checks that `versionnumber` is a valid R version between 3.6.0 and
  the running version. The running version may not be older than
  `versionnumber`, because the project code may use features added
  since. Versions before 3.6.0 are not allowed because they used a
  biased sampling method (`sample.kind = "Rounding"`).

- It calls `RNGversion(versionnumber)`, which sets the random number
  generator ([`RNGkind()`](https://rdrr.io/r/base/Random.html)) to the
  one of that R version, so that
  [`set.seed()`](https://rdrr.io/r/base/Random.html) followed by
  [`sample()`](https://rdrr.io/r/base/sample.html),
  [`runif()`](https://rdrr.io/r/stats/Uniform.html) or
  [`rnorm()`](https://rdrr.io/r/stats/Normal.html) gives the same
  numbers whichever R version runs the code. This is the purpose of
  `version` in Stata's randomisation.

Unlike Stata, R lets a function change these settings for the rest of
the session, so the user does not need to run `r(version)` after the
command. The returned element `version` is the call
`RNGversion("x.y.z")`: running `eval(res$version)` applies it again.
Setting the generator re-initialises the random number stream, so
[`set.seed()`](https://rdrr.io/r/base/Random.html) must be called after
`ieboilstart()`, not before it.

## Stata settings and their R counterparts

|  |  |  |
|----|----|----|
| **Stata setting** | **R counterpart** | **Reason** |
| `version` | `RNGversion(versionnumber)` and the version check | Reproducible random numbers across versions. |
| `set varabbrev off` | `options(warnPartialMatchDollar = TRUE, warnPartialMatchAttr = TRUE)` | Warn when `x$ab` or `attr(x, "ab")` silently matches a longer name, as an abbreviated variable name does in Stata. |
| `adopath(path, strict)` | `.libPaths(adopath)` | Use only the project's package library (and R's base library). |
| `adopath(path, nostrict)` | `.libPaths(c(adopath, .libPaths()))` | The project library comes first. |
| `set more off` | `options(warn = 1)` | R never pauses output; as a setting of the code flow, warnings are printed when they occur. |
| `pause on` | no R counterpart | [`browser()`](https://rdrr.io/r/base/browser.html) is always available. |
| `set type float` | no R counterpart | R stores all non-integer numbers as doubles. |
| `set maxvar`, `set matsize` | no R counterpart | R has no limit on the number of variables or on matrix size. |
| `set niceness`, `min_memory`, `max_memory`, `segmentsize` | no R counterpart | R's memory is managed by the operating system. |
| `clear all` | not applied | A function should not delete the user's objects; run the master script in a new R session instead (for example with `Rscript`). |
| `, permanently` | not applied | Settings last for the session; R's counterpart of a permanent setting is the user's `.Rprofile`, which a package should not edit. |

## Options set by ieboilstart

A user's `.Rprofile` can change these options, and each of them changes
results, output files or where problems are reported. `ieboilstart()`
sets them to R's defaults, except `warn`:

- `warn = 1`: print warnings as they occur, so that a log shows each
  warning next to the line that caused it (R's default, 0, prints them
  at the end of the top-level call). This is the counterpart of
  `set more off`: a setting of the code flow.

- `contrasts = c(unordered = "contr.treatment", ordered = "contr.poly")`
  and `na.action = "na.omit"`: the coding of factors and the handling of
  missing values in model formulas, which change regression estimates.

- `digits = 7`, `scipen = 0` and `OutDec = "."`: the number of
  significant digits, the choice between fixed and scientific notation,
  and the decimal mark in printed and
  [`format()`](https://rdrr.io/r/base/format.html)ted numbers, which
  change numbers written to output files.

- `warnPartialMatchDollar = TRUE` and `warnPartialMatchAttr = TRUE`: see
  the table above.

`stringsAsFactors` is not set: since R 4.0.0,
[`data.frame()`](https://rdrr.io/r/base/data.frame.html) and
[`read.table()`](https://rdrr.io/r/utils/read.table.html) default to
`stringsAsFactors = FALSE`, and setting the option is deprecated.

## Examples

``` r
res <- ieboilstart("4.1")
#> DISCLAIMER: Due to how settings work in R, this function can only attempt to harmonise settings as much as possible across users. No guarantee can be given that all code will behave identically unless the same version of R is used, with the same versions of all packages.
#> 
#> Settings set by ieboilstart():
#>   RNGversion("4.1")  # RNGkind: Mersenne-Twister, Inversion, Rejection
#>   options(warn = 1)
#>   options(warnPartialMatchDollar = TRUE)
#>   options(warnPartialMatchAttr = TRUE)
#>   options(contrasts = c(unordered = "contr.treatment", ordered = "contr.poly"))
#>   options(na.action = "na.omit")
#>   options(digits = 7)
#>   options(scipen = 0)
#>   options(OutDec = ".")
#> 
#> IMPORTANT: ieboilstart() re-initialised the random number generator. Call set.seed() after ieboilstart(), not before it. Use the function returned in $restore to undo all settings.
res$settings
#>                  setting
#> 1                RNGkind
#> 2                   warn
#> 3 warnPartialMatchDollar
#> 4   warnPartialMatchAttr
#> 5              contrasts
#> 6              na.action
#> 7                 digits
#> 8                 scipen
#> 9                 OutDec
#>                                                      value
#> 1                   Mersenne-Twister, Inversion, Rejection
#> 2                                                        1
#> 3                                                     TRUE
#> 4                                                     TRUE
#> 5 c(unordered = "contr.treatment", ordered = "contr.poly")
#> 6                                                "na.omit"
#> 7                                                        7
#> 8                                                        0
#> 9                                                      "."
#>                                                   previous
#> 1                   Mersenne-Twister, Inversion, Rejection
#> 2                                                        0
#> 3                                                    FALSE
#> 4                                                    FALSE
#> 5 c(unordered = "contr.treatment", ordered = "contr.poly")
#> 6                                                "na.omit"
#> 7                                                        7
#> 8                                                        0
#> 9                                                      "."
set.seed(20261228)
runif(2)
#> [1] 0.2211277 0.3969123
res$restore()
```
