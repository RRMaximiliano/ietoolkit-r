# Version of the ietoolkit package

`ietoolkit()` is the R counterpart of the Stata command `ietoolkit`. It
prints and returns the version of this R package together with the
version of the Stata package `ietoolkit` that the R functions port. The
lists of Stata versions and `.dta` versions that the Stata commands
accept are returned as well, because
[`iesave()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iesave.md)
uses them to validate its `version` argument.

## Usage

``` r
ietoolkit()
```

## Value

Invisibly, a list with

- `version`: version of this R package, as a character string;

- `stata_version`: version of the Stata ietoolkit package that is ported
  (Stata's `r(version)`), as a number;

- `stata_versiondate`: release date of that Stata version (Stata's
  `r(versiondate)`);

- `stata_target_versions`: the Stata versions accepted by `iesave` and
  `ieboilstart` (Stata's `r(stata_target_versions)`);

- `dta_target_versions`: the `.dta` versions `iesave` can save in
  (Stata's `r(dta_target_versions)`).

## Examples

``` r
v <- ietoolkit()
#> This version of the ietoolkit R package is version 0.1.0.
#> It ports version 7.5 of the Stata package ietoolkit, released on 20260331.
v$stata_version
#> [1] 7.5
```
