# Save data after checking the ID variables, with an optional metadata report

`iesave()` is the R port of the Stata command `iesave`. Before saving
`data`, it checks that the ID variable(s) in `idvars` uniquely and fully
identify the rows: an ID variable may not have missing values, and no
two rows may share the same combination of ID values. If the check
fails, nothing is saved. Optionally, it writes a report with metadata on
the data set and on every variable, in markdown or CSV format, in the
same layout as the Stata command. The report is meant to be tracked in
Git: when the data change, the report changes.

## Usage

``` r
iesave(
  data,
  file,
  idvars,
  version = NULL,
  replace = FALSE,
  userinfo = FALSE,
  report = FALSE,
  report_path = NULL,
  report_replace = FALSE,
  csv = FALSE,
  noalpha = FALSE
)
```

## Arguments

- data:

  A data frame.

- file:

  Path of the file to save, ending in `.dta`, `.rds` or `.csv`.

- idvars:

  Character vector with the name(s) of the ID variable(s).

- version:

  The Stata version whose `.dta` format is used. Required for `.dta`
  files and ignored for other formats. Allowed values are the Stata
  versions in `ietoolkit()$stata_target_versions`, such as `"13.1"` or
  `15`. A number such as `16` cannot be told apart from `16.0`, so it is
  read as `"16.0"`; the string `"16"` is not allowed, as in Stata.

- replace:

  Overwrite `file` if it exists. Unless `report_path` is used, this also
  applies to the report.

- userinfo:

  Include the user name and computer name in the metadata. By default
  they are withheld for privacy.

- report:

  Write a report with metadata. It is written next to `file`, with the
  same name and the extension `.md` (or `.csv` with `csv = TRUE`). Using
  any of `report_path`, `report_replace`, `csv` or `noalpha` also writes
  the report, as in Stata.

- report_path:

  Path of the report, ending in `.md` or `.csv`, the equivalent of
  `report(path())`. The format follows the extension and `csv` is then
  ignored.

- report_replace:

  Overwrite the report if it exists, the equivalent of
  `report(replace)`.

- csv:

  Write the report in CSV format instead of markdown.

- noalpha:

  List the variables in the report in the order of the data instead of
  alphabetically.

## Value

Invisibly, a list with the elements Stata returns in `r()`: `idvars`,
`username`, `computerid`, `versions`, `datasig`, `N` and `numvars`, plus
`file`, `dtaversion` (`NA` unless a `.dta` file was written),
`report_file` and `report` (the lines of the report, or `NULL`), and the
names of the string, date, categorical and continuous variables in
`iesave_str`, `iesave_date`, `iesave_cat` and `iesave_cont` (Stata 7.5
returns these four empty).

## File formats

The format is chosen from the extension of `file`: `.dta` (written with
[`haven::write_dta()`](https://haven.tidyverse.org/reference/read_dta.html),
which requires the haven package), `.rds`
([`saveRDS()`](https://rdrr.io/r/base/readRDS.html)) or `.csv`
([`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html),
without row names and with missing values as empty cells). As in Stata,
a file name without an extension gets `.dta`. For `.dta` files,
`version` is required and is translated to a `.dta` version as Stata
does: 12, 13 and 14 are used as they are; any other allowed Stata
version uses the highest of these that is not larger (for example 13.1
saves in version 13 and 15 or later in version 14). Variables with value
labels in a `labels` attribute are saved as Stata value labels, named
after the variable.

Stata stores the metadata in characteristics of the saved data
(`char _dta[iesave_*]`) and adds the note `ID = idvars`. For `.rds`
files, `iesave()` stores the same metadata in the attribute `"iesave"`
of the saved data frame. Characteristics and notes cannot be written
with haven, so `.dta` files saved by R do not contain them, and `.csv`
files cannot hold metadata. Stata's `compress` has no counterpart: the
data are saved with the storage types they have in R.

## The report

The report has a header with the number of observations and variables,
the ID variable(s), the `.dta` version, a data signature, the user who
saved the data and when, followed by one table per variable type:
string, continuous, date or date-time, and categorical (numeric
variables with value labels, and factors). The statistics are computed
as in Stata: percentiles follow `summarize, detail`, numbers are
formatted with Stata's `%9.4g` display format, and dates with `%td` and
`%tc`.

The column "Type" holds the Stata storage type the variable would have
after Stata's `compress`: `byte`, `int` or `long` for integer values in
the ranges of those types, `double` for other numbers, and `str#` (or
`strL`) for character variables. R has no single-precision type, so
`float` never appears. The following fields cannot be identical to the
Stata report:

- The first line names the R function instead of the Stata command.

- "Data signature": Stata's `datasignature` uses an unpublished
  checksum. `iesave()` reports `N:k:md5`, where `md5` is the MD5 hash of
  the variable names and values in their current order. Like Stata's
  signature, it changes when any value, name or the sort order changes.

- "Last saved by" (with `userinfo = TRUE`) and "Last saved at" describe
  the user and the time of saving.

- "Value label": R has no names for sets of value labels, so the
  variable name is used, which is also the name haven gives the value
  label when it writes a `.dta` file.

- "Number of unlabeled levels": Stata 7.5 reports 1 whenever at least
  one level is unlabelled (it counts the words of a quoted string). R
  reports the number of unlabelled levels.

- "Top count": when several levels have the same count, Stata orders
  them arbitrarily (its `gsort` is not stable). R orders them by value.

## Examples

``` r
f <- file.path(tempdir(), "sample.rds")
res <- iesave(ie_sample, f, idvars = "hhid", replace = TRUE, report = TRUE)
#> Meta data saved to /tmp/Rtmpd21TcW/sample.md
#> Data saved in .rds format at /tmp/Rtmpd21TcW/sample.rds
cat(readLines(res$report_file, n = 20), sep = "\n")
#> This report was created by the R function iesave() in the ietoolkit R package (version 0.1.0), a port of the Stata command iesave (ietoolkit version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave
#> 
#> - **Number of observations:** 600
#> - **Number of variables:** 15
#> - **ID variable(s):** hhid
#> - **.dta version used:** none (saved as .rds)
#> - **Data signature:** 600:15:fe4b5c477bcf624424d41ad72aa29e31
#> - **Last saved by:** User info withheld, see option userinfo in command iesave.
#> - **Last saved at:** 02:33:59 29 Dec 2026
#> 
#> ## Variable type: String
#> 
#> | Name | Label | Type | Complete obs | Number of levels |
#> |---|---|---|---|---|
#> | district_name | "District name" | str6 | 600 | 6 |
#> 
#> ## Variable type: Continuous
#> 
#> | Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
#> |---|---|---|---|---|---|---|---|---|---|---|

# A duplicated ID is an error and nothing is saved
d <- ie_sample
d$hhid[2] <- 1
try(iesave(d, f, idvars = "hhid", replace = TRUE))
#> Error : To be uniquely identifying, the ID variable(s) should not have any duplicates. The ID variable(s) hhid has duplicate observations in the following values:
#>  hhid
#>     1
#>     1
#> The variable(s) hhid do not uniquely identify the observations.

if (requireNamespace("haven", quietly = TRUE)) {
  iesave(ie_sample, file.path(tempdir(), "sample.dta"), idvars = "hhid",
         version = 13.1, replace = TRUE)
}
#> `version = 13.1` was specified but version 13 will be used as not all Stata versions have a corresponding .dta version and .dta version 13 is the highest version that can be read in Stata 13.1.
#> Data saved in .dta version 13 at /tmp/Rtmpd21TcW/sample.dta
```
