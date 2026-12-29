# ietoolkit for R

This package is an R port of
[`ietoolkit`](https://github.com/worldbank/ietoolkit), the Stata package
that DIME Analytics at the World Bank maintains for impact evaluation
work. It translates all eleven commands of `ietoolkit` 7.5 into R and
checks each one against Stata: the balance table from
[`iebaltab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iebaltab.md),
for example, reports the same means, standard errors, p-values and
F-statistics as Stata’s `iebaltab` to about twelve significant digits,
and writes CSV and LaTeX files that are identical to Stata’s cell by
cell.

The package uses only base R. Its required dependencies are the packages
that ship with R (`stats`, `utils`, `graphics`, `grDevices` and
`tools`); `haven` is needed only to write Stata `.dta` files and
`openxlsx` only to write Excel files.

This is an alpha release. The interface may still change, and reports of
any result that differs from Stata are welcome in the [issue
tracker](https://github.com/RRMaximiliano/ietoolkit-r/issues). The port
is not affiliated with or endorsed by the World Bank.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("RRMaximiliano/ietoolkit-r")
```

## Commands

| Stata command | R function | Purpose |
|----|----|----|
| `iebaltab` | [`iebaltab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iebaltab.md) | Balance tables with multiple groups or treatment arms |
| `ieddtab` | [`ieddtab()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieddtab.md) | Difference-in-differences tables with baseline means and both differences |
| `iematch` | [`iematch()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iematch.md) | Matching of base to target observations on one continuous variable |
| `iegraph` | [`iegraph()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iegraph.md) | Bar graphs of treatment effects estimated by a regression |
| `iekdensity` | [`iekdensity()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iekdensity.md) | Kernel densities of an outcome by treatment arm |
| `iedropone` | [`iedropone()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iedropone.md) | Drops that fail unless the expected number of rows is dropped |
| `iesave` | [`iesave()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iesave.md) | Saves that require unique IDs, with an optional metadata report |
| `ieboilstart` | [`ieboilstart()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ieboilstart.md) | Settings for reproducible sessions at the top of a master script |
| `iefolder` | [`iefolder()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iefolder.md) | DIME project folder structure and master scripts |
| `iegitaddmd` | [`iegitaddmd()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iegitaddmd.md) | Placeholder files that let Git track empty folders |
| `ietoolkit` | [`ietoolkit()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/ietoolkit.md) | Version of the package and of the Stata code it ports |

The [website](https://rrmaximiliano.github.io/ietoolkit-r/) has one page
per command that runs the same examples in Stata and R and shows the two
outputs next to each other.

## Example

The package includes `ie_sample`, a simulated baseline survey from a
trial with three arms randomised by village. The call below tests
whether household characteristics differ between each treatment arm and
the control group, with standard errors clustered by village:

``` r

library(ietoolkit)

bt <- iebaltab(ie_sample,
               balancevars = c("age", "female", "educ_years", "income"),
               groupvar = "treatment", control = 0, total = TRUE,
               vce = "cluster", cluster = "village", feqtest = TRUE,
               savetex = "balance.tex")
bt
bt$rmat["income", "p_1_0"]  # p-value, Treatment A vs Control
```

The Stata equivalent is

``` stata
iebaltab age female educ_years income, groupvar(treatment) control(0) total ///
    vce(cluster village) feqtest savetex("balance.tex")
```

Arguments keep the names of the Stata options. Flags become logical
arguments (`total = TRUE`), the `if` qualifier becomes `subset`, and
weights are given as a column name together with a weight type. Variable
and value labels are read from the `label` and `labels` attributes that
[`haven::read_dta()`](https://haven.tidyverse.org/reference/read_dta.html)
creates, so data imported from Stata keep their labels.

## How the port is validated

The folder `inst/validation` contains a Stata do-file for every command.
Each do-file runs the command on the package’s example data in Stata and
stores what Stata produces: result matrices at full precision, exported
tables, created datasets and folder trees, and graphs. The test suite
runs the same specifications in R and compares the results with those
files. The [validation
page](https://rrmaximiliano.github.io/ietoolkit-r/articles/validation.html)
reruns the comparisons each time the website is built and lists any
difference.

To regenerate the Stata results on a computer with Stata and `ietoolkit`
7.5 installed, run

``` sh
inst/validation/run_stata.sh
```

## Credits

The Stata package `ietoolkit` is written by DIME Analytics, the World
Bank’s Development Impact Evaluation department; its main authors
include Kristoffer Bjärkefur and Luiza Cardoso de Andrade. The
statistical definitions, options and table layouts in this package
follow their code and help files. This R port is maintained by Rony
Rodriguez-Ramirez.

Both the original package and this port are released under the MIT
license.
