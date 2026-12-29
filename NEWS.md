# ietoolkit 0.1.0

* `iebaltab()` gains `browse = TRUE`, which returns the formatted table as a
  data frame with columns `v1`, `v2`, ... as Stata's `browse` option does,
  and an `as.data.frame()` method that returns the unrounded statistics in
  wide or long shape.

First alpha release. The package ports the eleven commands of the Stata
package `ietoolkit` 7.5 (DIME Analytics, World Bank) to base R and checks
each one against Stata with the validation suite in `inst/validation`.
