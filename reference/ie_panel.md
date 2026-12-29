# Synthetic two-round panel from a cluster-randomised trial

The households in
[ie_sample](https://rrmaximiliano.github.io/ietoolkit-r/reference/ie_sample.md)
observed at baseline (`round = 0`) and endline (`round = 1`), with a
positive treatment effect at endline. The identical CSV file is at
`system.file("extdata", "ie_panel.csv", package = "ietoolkit")`.

## Usage

``` r
ie_panel
```

## Format

A data frame with 1,200 rows and 9 variables: `hhid`, `village`,
`district`, `treatment`, `tmt`, `round` (0 Baseline, 1 Endline),
`income`, `consumption` and `has_phone`.

## Source

Simulated with `data-raw/make_sample.R`.
