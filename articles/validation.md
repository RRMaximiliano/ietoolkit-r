# Validation against Stata

Every command in this package is checked against the Stata package
`ietoolkit` 7.5 running in Stata 19.5. The checks work in three steps.

1.  Validation do-files in `inst/validation/do/` run each Stata command
    on the simulated datasets that ship with the package and write
    Stata’s results to `inst/validation/stata/`: result matrices with
    full numeric precision and with Stata’s extended missing codes, the
    exported CSV, Excel and LaTeX tables, the datasets a command
    creates, the folder trees it writes, and the graphs it draws. The
    script `inst/validation/run_stata.sh` regenerates these files.
2.  The test suite in `tests/testthat/` runs the same specifications in
    R and compares the results with Stata’s files: statistics must agree
    to a relative difference of 1e-8, missing-value codes and exported
    tables must be identical, and created datasets and folder trees must
    match row by row and file by file. Graphs are compared through the
    numbers they plot.
3.  This page runs that test suite when the website is built, so the
    table below shows the result for the version of the code that
    produced the site.

Stata is not available on the machines that build the site, so step 1
runs on a computer with a Stata licence and its outputs are committed to
the repository. Steps 2 and 3 need only R.

| Command | Tests | Expectations | Failed | Errors | Skipped | Status |
|:---|---:|---:|---:|---:|---:|:---|
| [`iebaltab`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iebaltab.md) | 17 | 119 | 0 | 0 | 0 | ✔ pass |
| [`ieboilstart`](https://rrmaximiliano.github.io/ietoolkit-r/articles/ieboilstart.md) | 6 | 34 | 0 | 0 | 0 | ✔ pass |
| [`ieddtab`](https://rrmaximiliano.github.io/ietoolkit-r/articles/ieddtab.md) | 17 | 92 | 0 | 0 | 0 | ✔ pass |
| [`iedropone`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iedropone.md) | 6 | 20 | 0 | 0 | 0 | ✔ pass |
| [`iefolder`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iefolder.md) | 9 | 112 | 0 | 0 | 0 | ✔ pass |
| [`iegitaddmd`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iegitaddmd.md) | 13 | 66 | 0 | 0 | 0 | ✔ pass |
| [`iegraph`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iegraph.md) | 8 | 58 | 0 | 0 | 0 | ✔ pass |
| [`iekdensity`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iekdensity.md) | 9 | 77 | 0 | 0 | 0 | ✔ pass |
| [`iematch`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iematch.md) | 22 | 151 | 0 | 0 | 0 | ✔ pass |
| [`iesave`](https://rrmaximiliano.github.io/ietoolkit-r/articles/iesave.md) | 10 | 43 | 0 | 0 | 0 | ✔ pass |
| `ietoolkit` | 2 | 6 | 0 | 0 | 0 | ✔ pass |

In total, 778 expectations in 119 tests were run on 29 December 2026
with R 4.6.2; 0 failed.

## What can and cannot be identical

Point estimates, standard errors, test statistics, p-values and
observation counts are computed by the same formulas as Stata’s
`regress` and `test`, including Stata’s small-sample corrections for
robust and clustered variances and its treatment of each weight type, so
they agree to rounding error (typically below 1e-12). Displayed numbers
follow Stata’s display formats, including the switch to exponential
notation when a number does not fit the column width.

A few outputs cannot be identical by construction, and the comparisons
exclude them explicitly:

- the echo of the command as the user typed it, which `iebaltab` and
  other commands write into table notes and file headers;
- comment lines that name the program that wrote a file;
- dates, times and user names written into generated files;
- statistics that depend on random draws, such as bootstrap standard
  errors, because R and Stata use different random number generators;
- quantities specific to Stata with no R counterpart, such as the data
  signature computed by Stata’s `datasignature`.

Graphs drawn with base R graphics follow the layout of the Stata graphs
but are not pixel-identical; the articles show both versions next to
each other.
