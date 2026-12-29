# Changelog

## ietoolkit 0.1.0

- [`iebaltab()`](https://www.rrmaximiliano.com/ietoolkit-r/reference/iebaltab.md)
  gains `browse = TRUE`, which returns the formatted table as a data
  frame with columns `v1`, `v2`, … as Stata’s `browse` option does, and
  an [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  method that returns the unrounded statistics in wide or long shape.

First alpha release. The package ports the eleven commands of the Stata
package `ietoolkit` 7.5 (DIME Analytics, World Bank) to base R and
checks each one against Stata with the validation suite in
`inst/validation`.
