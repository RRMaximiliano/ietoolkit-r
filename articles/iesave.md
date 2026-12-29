# iesave: save data with an ID check and a metadata report

[`iesave()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iesave.md)
saves a data set after checking that its ID variables uniquely and fully
identify the observations, and can write a report with metadata on the
data set and on every variable. It reproduces the checks, the error
conditions and the report of the Stata command `iesave` (ietoolkit 7.5).
The report is meant to be tracked in Git next to the code: when a change
in the code changes the data, the report changes too, even though the
data file itself is not tracked.

Each example below shows the Stata call on the left and the equivalent R
call on the right, each with the report it writes. The Stata reports are
the files Stata wrote when the validation do-file ran; the R reports are
written when this page is built. Both languages read the same file,
`inst/extdata/ie_sample.csv`, a simulated baseline survey with 600
households.

## Argument names

The R arguments keep the Stata option names. The sub-options of Stata’s
`report()` become separate arguments.

| Stata | R |
|----|----|
| `iesave "file.dta", idvars(hhid)` | `iesave(data, "file.dta", idvars = "hhid")` |
| `version(13.1)` | `version = "13.1"` or `version = 13.1` |
| `replace`, `userinfo` | `replace = TRUE`, `userinfo = TRUE` |
| `report` | `report = TRUE` |
| `report(path("r.md") replace)` | `report_path = "r.md", report_replace = TRUE` |
| `report(csv noalpha)` | `csv = TRUE, noalpha = TRUE` |
| `r(idvars)`, `r(N)`, `r(datasig)`, … | `res$idvars`, `res$N`, `res$datasig`, … |

The file format follows the extension: `.dta` (written with the haven
package), `.rds` or `.csv`. The argument `version` is required for
`.dta` files and has no effect on the other formats. A number such as
`16` cannot be told apart from `16.0` in R, so it is read as `"16.0"`,
which Stata allows; the string `"16"` is rejected, as in Stata.

## Example 1: markdown report

Stata

``` ie-code
iesave "sample.dta", idvars(hhid) ///
  version(15) replace report
```

``` ie-out
This report was created by the Stata command iesave (version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

- **Number of observations:** 600
- **Number of variables:** 15
- **ID variable(s):** hhid
- **.dta version used:** 14
- **Data signature:** 600:15(76856):2201876321:25872407
- **Last saved by:** User info withheld, see option userinfo in command iesave.
- **Last saved at:** 21:07:58 28 Dec 2026

## Variable type: String

| Name | Label | Type | Complete obs | Number of levels |
|---|---|---|---|---|
| district_name | "District name" | str6 | 600 | 6 |

## Variable type: Continuous

| Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
|---|---|---|---|---|---|---|---|---|---|---|
| age | "Respondent age (years)" | byte | 588 | 40.49 | 11.9 | 18 | 32 | 40 | 49 | 81 |
| consumption | "Monthly consumption (USD)" | double | 600 | 2559 | 1709 | 444.5 | 1419 | 2053 | 3219 | 12705 |
| district | "District (stratum)" | byte | 600 | 3.5 | 1.709 | 1 | 2 | 3.5 | 5 | 6 |
| educ_years | "Years of education" | byte | 600 | 7.173 | 3.513 | 0 | 5 | 7 | 10 | 18 |
| female | "Respondent is female" | byte | 600 | .445 | .4974 | 0 | 0 | 0 | 1 | 1 |
| has_phone | "Owns a mobile phone" | byte | 600 | .5933 | .4916 | 0 | 0 | 1 | 1 | 1 |
| hh_size | "Household size" | byte | 600 | 4.588 | 2.006 | 1 | 3 | 4 | 6 | 11 |
| hhid | "Household ID" | int | 600 | 300.5 | 173.3 | 1 | 150.5 | 300.5 | 450.5 | 600 |
| income | "Monthly income (USD)" | double | 582 | 3739 | 2841 | 341.1 | 1795 | 2909 | 4797 | 20749 |
| land_ha | "Land owned (ha)" | double | 591 | 1.341 | .9452 | .03 | .66 | 1.12 | 1.79 | 6.76 |
| sample_wt | "Sampling weight" | double | 600 | 1.776 | .7189 | .502 | 1.159 | 1.796 | 2.385 | 2.996 |
| village | "Village ID (cluster)" | byte | 600 | 30.5 | 17.33 | 1 | 15.5 | 30.5 | 45.5 | 60 |

## Variable type: Categorical

| Name | Label | Value label | Complete obs | Number of levels | Number of unlabeled levels | Top count |
|---|---|---|---|---|---|---|
| tmt | "Any treatment" | tmt | 600 | 2 | 0 | Treatment:360 Control:240 |
| treatment | "Treatment arm" | arms | 600 | 3 | 0 | Control:240 Treatment A:180 Treatment B:180 |
```

R

``` ie-code
iesave(ie_sample, tempfile(fileext = ".dta"),
       idvars = "hhid", version = 15,
       report = TRUE)
```

``` ie-out
This report was created by the R function iesave() in the ietoolkit R package (version 0.1.0), a port of the Stata command iesave (ietoolkit version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

- **Number of observations:** 600
- **Number of variables:** 15
- **ID variable(s):** hhid
- **.dta version used:** 14
- **Data signature:** 600:15:fe4b5c477bcf624424d41ad72aa29e31
- **Last saved by:** User info withheld, see option userinfo in command iesave.
- **Last saved at:** 02:21:26 29 Dec 2026

## Variable type: String

| Name | Label | Type | Complete obs | Number of levels |
|---|---|---|---|---|
| district_name | "District name" | str6 | 600 | 6 |

## Variable type: Continuous

| Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
|---|---|---|---|---|---|---|---|---|---|---|
| age | "Respondent age (years)" | byte | 588 | 40.49 | 11.9 | 18 | 32 | 40 | 49 | 81 |
| consumption | "Monthly consumption (USD)" | double | 600 | 2559 | 1709 | 444.5 | 1419 | 2053 | 3219 | 12705 |
| district | "District (stratum)" | byte | 600 | 3.5 | 1.709 | 1 | 2 | 3.5 | 5 | 6 |
| educ_years | "Years of education" | byte | 600 | 7.173 | 3.513 | 0 | 5 | 7 | 10 | 18 |
| female | "Respondent is female" | byte | 600 | .445 | .4974 | 0 | 0 | 0 | 1 | 1 |
| has_phone | "Owns a mobile phone" | byte | 600 | .5933 | .4916 | 0 | 0 | 1 | 1 | 1 |
| hh_size | "Household size" | byte | 600 | 4.588 | 2.006 | 1 | 3 | 4 | 6 | 11 |
| hhid | "Household ID" | int | 600 | 300.5 | 173.3 | 1 | 150.5 | 300.5 | 450.5 | 600 |
| income | "Monthly income (USD)" | double | 582 | 3739 | 2841 | 341.1 | 1795 | 2909 | 4797 | 20749 |
| land_ha | "Land owned (ha)" | double | 591 | 1.341 | .9452 | .03 | .66 | 1.12 | 1.79 | 6.76 |
| sample_wt | "Sampling weight" | double | 600 | 1.776 | .7189 | .502 | 1.159 | 1.796 | 2.385 | 2.996 |
| village | "Village ID (cluster)" | byte | 600 | 30.5 | 17.33 | 1 | 15.5 | 30.5 | 45.5 | 60 |

## Variable type: Categorical

| Name | Label | Value label | Complete obs | Number of levels | Number of unlabeled levels | Top count |
|---|---|---|---|---|---|---|
| tmt | "Any treatment" | tmt | 600 | 2 | 0 | Treatment:360 Control:240 |
| treatment | "Treatment arm" | treatment | 600 | 3 | 0 | Control:240 Treatment A:180 Treatment B:180 |
```

**✔ Same result as Stata** — 40 report lines compared. 36 are identical
as written; the other 4 contain only fields that cannot be identical
(see below) and agree once these fields are replaced by placeholders.

Version 15 has no `.dta` format of its own, so both commands save in the
format of version 14 and say so.

## Example 2: CSV report in the order of the data

Stata

``` ie-code
iesave "sample.dta", idvars(hhid) ///
  version(13.1) replace report(csv noalpha)
```

``` ie-out
This report was created by the Stata command iesave (version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

Number of observations:,600
Number of variables:,15
ID variable(s):,hhid
.dta version used:,13
Data signature:,600:15(76856):2201876321:25872407
Last saved by:,User info withheld, see option userinfo in command iesave.
Last saved at:,21:07:58 28 Dec 2026

Variable type: String
Name,Label,Type,Complete obs,Number of levels
district_name,"District name",str6,600,6

Variable type: Continuous
Name,Label,Type,Complete obs,Mean,Std Dev,p0,p25,p50,p75,p100
hhid,"Household ID",int,600, 300.5, 173.3, 1, 150.5, 300.5, 450.5, 600
village,"Village ID (cluster)",byte,600, 30.5, 17.33, 1, 15.5, 30.5, 45.5, 60
district,"District (stratum)",byte,600, 3.5, 1.709, 1, 2, 3.5, 5, 6
female,"Respondent is female",byte,600, .445, .4974, 0, 0, 0, 1, 1
age,"Respondent age (years)",byte,588, 40.49, 11.9, 18, 32, 40, 49, 81
educ_years,"Years of education",byte,600, 7.173, 3.513, 0, 5, 7, 10, 18
hh_size,"Household size",byte,600, 4.588, 2.006, 1, 3, 4, 6, 11
income,"Monthly income (USD)",double,582, 3739, 2841, 341.1, 1795, 2909, 4797, 20749
land_ha,"Land owned (ha)",double,591, 1.341, .9452, .03, .66, 1.12, 1.79, 6.76
has_phone,"Owns a mobile phone",byte,600, .5933, .4916, 0, 0, 1, 1, 1
consumption,"Monthly consumption (USD)",double,600, 2559, 1709, 444.5, 1419, 2053, 3219, 12705
sample_wt,"Sampling weight",double,600, 1.776, .7189, .502, 1.159, 1.796, 2.385, 2.996

Variable type: Categorical
Name,Label,Value label,Complete obs,Number of levels,Number of unlabeled levels,Top count
treatment,"Treatment arm",arms,600,3,0,Control:240 Treatment A:180 Treatment B:180
tmt,"Any treatment",tmt,600,2,0,Treatment:360 Control:240
```

R

``` ie-code
iesave(ie_sample, tempfile(fileext = ".dta"),
       idvars = "hhid", version = 13.1,
       csv = TRUE, noalpha = TRUE)
```

``` ie-out
This report was created by the R function iesave() in the ietoolkit R package (version 0.1.0), a port of the Stata command iesave (ietoolkit version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

Number of observations:,600
Number of variables:,15
ID variable(s):,hhid
.dta version used:,13
Data signature:,600:15:fe4b5c477bcf624424d41ad72aa29e31
Last saved by:,User info withheld, see option userinfo in command iesave.
Last saved at:,02:21:26 29 Dec 2026

Variable type: String
Name,Label,Type,Complete obs,Number of levels
district_name,"District name",str6,600,6

Variable type: Continuous
Name,Label,Type,Complete obs,Mean,Std Dev,p0,p25,p50,p75,p100
hhid,"Household ID",int,600, 300.5, 173.3, 1, 150.5, 300.5, 450.5, 600
village,"Village ID (cluster)",byte,600, 30.5, 17.33, 1, 15.5, 30.5, 45.5, 60
district,"District (stratum)",byte,600, 3.5, 1.709, 1, 2, 3.5, 5, 6
female,"Respondent is female",byte,600, .445, .4974, 0, 0, 0, 1, 1
age,"Respondent age (years)",byte,588, 40.49, 11.9, 18, 32, 40, 49, 81
educ_years,"Years of education",byte,600, 7.173, 3.513, 0, 5, 7, 10, 18
hh_size,"Household size",byte,600, 4.588, 2.006, 1, 3, 4, 6, 11
income,"Monthly income (USD)",double,582, 3739, 2841, 341.1, 1795, 2909, 4797, 20749
land_ha,"Land owned (ha)",double,591, 1.341, .9452, .03, .66, 1.12, 1.79, 6.76
has_phone,"Owns a mobile phone",byte,600, .5933, .4916, 0, 0, 1, 1, 1
consumption,"Monthly consumption (USD)",double,600, 2559, 1709, 444.5, 1419, 2053, 3219, 12705
sample_wt,"Sampling weight",double,600, 1.776, .7189, .502, 1.159, 1.796, 2.385, 2.996

Variable type: Categorical
Name,Label,Value label,Complete obs,Number of levels,Number of unlabeled levels,Top count
treatment,"Treatment arm",treatment,600,3,0,Control:240 Treatment A:180 Treatment B:180
tmt,"Any treatment",tmt,600,2,0,Treatment:360 Control:240
```

**✔ Same result as Stata** — 34 report lines compared. 30 are identical
as written; the other 4 contain only fields that cannot be identical
(see below) and agree once these fields are replaced by placeholders.

In the CSV report, numbers that are shorter than Stata’s nine-character
`%9.4g` display width keep one leading space. R writes the same spaces.

## Example 3: dates, labels, storage types and missing values

This example adds variables to the data that cover every part of the
report: a date and a date-time, a categorical variable with unlabelled
levels and missing values, strings with empty values, an all-missing
variable, a label that contains a comma, and integers at the limits of
Stata’s `byte` and `int` storage types. The data have two ID variables.

Stata

``` ie-code
gen survey_date = mdy(1,1,2024) + mod(hhid*7, 120)
format survey_date %td
gen double interview_time = ///
  clock("2024-01-01 08:00:00", "YMDhms") + hhid*5400000
format interview_time %tc
gen half = hhid/2
gen big = hhid*1000
label variable big "Big number, scaled"
gen edge_byte = cond(hhid==1, 100, cond(hhid==2, -127, 0))
gen edge_int = cond(hhid==1, 101, 0)
gen edge_neg = cond(hhid==1, -128, 0)
gen region = mod(hhid, 7)
replace region = . if mod(hhid, 50) == 0
label define reg 0 "North" 1 "South" 2 "East"
label values region reg
label variable region "Region"
gen note = cond(mod(hhid,3)==0, "", "note " + string(mod(hhid,4)))
gen score = mod(hhid*13, 101) - 50
gen allmiss = .
gen str1 emptystr = ""
iesave "edge.dta", idvars(hhid district) ///
  version(14) replace report
```

``` ie-out
This report was created by the Stata command iesave (version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

- **Number of observations:** 600
- **Number of variables:** 27
- **ID variable(s):** hhid district
- **.dta version used:** 14
- **Data signature:** 600:27(90456):2554058167:1272303682
- **Last saved by:** User info withheld, see option userinfo in command iesave.
- **Last saved at:** 21:07:58 28 Dec 2026

## Variable type: String

| Name | Label | Type | Complete obs | Number of levels |
|---|---|---|---|---|
| district_name | "District name" | str6 | 600 | 6 |
| emptystr | "" | str1 | 0 | 0 |
| note | "" | str6 | 400 | 4 |

## Variable type: Continuous

| Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
|---|---|---|---|---|---|---|---|---|---|---|
| age | "Respondent age (years)" | byte | 588 | 40.49 | 11.9 | 18 | 32 | 40 | 49 | 81 |
| allmiss | "" | byte | 0 | . | . | . | . | . | . | . |
| big | "Big number, scaled" | long | 600 | 300500 | 173349 | 1000 | 150500 | 300500 | 450500 | 600000 |
| consumption | "Monthly consumption (USD)" | double | 600 | 2559 | 1709 | 444.5 | 1419 | 2053 | 3219 | 12705 |
| district | "District (stratum)" | byte | 600 | 3.5 | 1.709 | 1 | 2 | 3.5 | 5 | 6 |
| edge_byte | "" | byte | 600 | -.045 | 6.604 | -127 | 0 | 0 | 0 | 100 |
| edge_int | "" | int | 600 | .1683 | 4.123 | 0 | 0 | 0 | 0 | 101 |
| edge_neg | "" | int | 600 | -.2133 | 5.226 | -128 | 0 | 0 | 0 | 0 |
| educ_years | "Years of education" | byte | 600 | 7.173 | 3.513 | 0 | 5 | 7 | 10 | 18 |
| female | "Respondent is female" | byte | 600 | .445 | .4974 | 0 | 0 | 0 | 1 | 1 |
| half | "" | double | 600 | 150.3 | 86.67 | .5 | 75.25 | 150.3 | 225.3 | 300 |
| has_phone | "Owns a mobile phone" | byte | 600 | .5933 | .4916 | 0 | 0 | 1 | 1 | 1 |
| hh_size | "Household size" | byte | 600 | 4.588 | 2.006 | 1 | 3 | 4 | 6 | 11 |
| hhid | "Household ID" | int | 600 | 300.5 | 173.3 | 1 | 150.5 | 300.5 | 450.5 | 600 |
| income | "Monthly income (USD)" | double | 582 | 3739 | 2841 | 341.1 | 1795 | 2909 | 4797 | 20749 |
| land_ha | "Land owned (ha)" | double | 591 | 1.341 | .9452 | .03 | .66 | 1.12 | 1.79 | 6.76 |
| sample_wt | "Sampling weight" | double | 600 | 1.776 | .7189 | .502 | 1.159 | 1.796 | 2.385 | 2.996 |
| score | "" | byte | 600 | -.01667 | 29.18 | -50 | -25 | 0 | 25 | 50 |
| village | "Village ID (cluster)" | byte | 600 | 30.5 | 17.33 | 1 | 15.5 | 30.5 | 45.5 | 60 |

## Variable type: Date or date-time

| Name | Label | Format | Complete obs | Unique values | Mean | Std Dev | Min | Median | Max |
|---|---|---|---|---|---|---|---|---|---|
| interview_time | "" | %tc | 600 | 600 | 20jan2024 02:45:00 | 9.36e+08 | 01jan2024 09:30:00 | 20jan2024 02:45:00 | 07feb2024 20:00:00 |
| survey_date | "" | %td | 600 | 120 | 29feb2024 | 34.67 | 01jan2024 | 29feb2024 | 29apr2024 |

## Variable type: Categorical

| Name | Label | Value label | Complete obs | Number of levels | Number of unlabeled levels | Top count |
|---|---|---|---|---|---|---|
| region | "Region" | reg | 588 | 7 | 1 | North:84 South:84 East:84 :84 :84 |
| tmt | "Any treatment" | tmt | 600 | 2 | 0 | Treatment:360 Control:240 |
| treatment | "Treatment arm" | arms | 600 | 3 | 0 | Control:240 Treatment A:180 Treatment B:180 |
```

R

``` ie-code
d <- ie_sample
h <- as.vector(unclass(d$hhid)); attributes(h) <- NULL
d$survey_date <- as.Date("2024-01-01") + (h * 7) %% 120
d$interview_time <-
  as.POSIXct("2024-01-01 08:00:00", tz = "UTC") + h * 5400
d$half <- h / 2
d$big <- structure(h * 1000, label = "Big number, scaled")
d$edge_byte <- ifelse(h == 1, 100, ifelse(h == 2, -127, 0))
d$edge_int <- ifelse(h == 1, 101, 0)
d$edge_neg <- ifelse(h == 1, -128, 0)
reg <- h %% 7
reg[h %% 50 == 0] <- NA
d$region <- structure(reg, label = "Region",
  labels = c(North = 0, South = 1, East = 2))
d$note <- ifelse(h %% 3 == 0, "", paste("note", h %% 4))
d$score <- (h * 13) %% 101 - 50
d$allmiss <- NA_real_
d$emptystr <- ""
iesave(d, tempfile(fileext = ".dta"),
       idvars = c("hhid", "district"),
       version = 14, report = TRUE)
```

``` ie-out
This report was created by the R function iesave() in the ietoolkit R package (version 0.1.0), a port of the Stata command iesave (ietoolkit version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

- **Number of observations:** 600
- **Number of variables:** 27
- **ID variable(s):** hhid district
- **.dta version used:** 14
- **Data signature:** 600:27:303b0aba8b4907b0cc22fd3255aa34a9
- **Last saved by:** User info withheld, see option userinfo in command iesave.
- **Last saved at:** 02:21:26 29 Dec 2026

## Variable type: String

| Name | Label | Type | Complete obs | Number of levels |
|---|---|---|---|---|
| district_name | "District name" | str6 | 600 | 6 |
| emptystr | "" | str1 | 0 | 0 |
| note | "" | str6 | 400 | 4 |

## Variable type: Continuous

| Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
|---|---|---|---|---|---|---|---|---|---|---|
| age | "Respondent age (years)" | byte | 588 | 40.49 | 11.9 | 18 | 32 | 40 | 49 | 81 |
| allmiss | "" | byte | 0 | . | . | . | . | . | . | . |
| big | "Big number, scaled" | long | 600 | 300500 | 173349 | 1000 | 150500 | 300500 | 450500 | 600000 |
| consumption | "Monthly consumption (USD)" | double | 600 | 2559 | 1709 | 444.5 | 1419 | 2053 | 3219 | 12705 |
| district | "District (stratum)" | byte | 600 | 3.5 | 1.709 | 1 | 2 | 3.5 | 5 | 6 |
| edge_byte | "" | byte | 600 | -.045 | 6.604 | -127 | 0 | 0 | 0 | 100 |
| edge_int | "" | int | 600 | .1683 | 4.123 | 0 | 0 | 0 | 0 | 101 |
| edge_neg | "" | int | 600 | -.2133 | 5.226 | -128 | 0 | 0 | 0 | 0 |
| educ_years | "Years of education" | byte | 600 | 7.173 | 3.513 | 0 | 5 | 7 | 10 | 18 |
| female | "Respondent is female" | byte | 600 | .445 | .4974 | 0 | 0 | 0 | 1 | 1 |
| half | "" | double | 600 | 150.3 | 86.67 | .5 | 75.25 | 150.3 | 225.3 | 300 |
| has_phone | "Owns a mobile phone" | byte | 600 | .5933 | .4916 | 0 | 0 | 1 | 1 | 1 |
| hh_size | "Household size" | byte | 600 | 4.588 | 2.006 | 1 | 3 | 4 | 6 | 11 |
| hhid | "Household ID" | int | 600 | 300.5 | 173.3 | 1 | 150.5 | 300.5 | 450.5 | 600 |
| income | "Monthly income (USD)" | double | 582 | 3739 | 2841 | 341.1 | 1795 | 2909 | 4797 | 20749 |
| land_ha | "Land owned (ha)" | double | 591 | 1.341 | .9452 | .03 | .66 | 1.12 | 1.79 | 6.76 |
| sample_wt | "Sampling weight" | double | 600 | 1.776 | .7189 | .502 | 1.159 | 1.796 | 2.385 | 2.996 |
| score | "" | byte | 600 | -.01667 | 29.18 | -50 | -25 | 0 | 25 | 50 |
| village | "Village ID (cluster)" | byte | 600 | 30.5 | 17.33 | 1 | 15.5 | 30.5 | 45.5 | 60 |

## Variable type: Date or date-time

| Name | Label | Format | Complete obs | Unique values | Mean | Std Dev | Min | Median | Max |
|---|---|---|---|---|---|---|---|---|---|
| interview_time | "" | %tc | 600 | 600 | 20jan2024 02:45:00 | 9.36e+08 | 01jan2024 09:30:00 | 20jan2024 02:45:00 | 07feb2024 20:00:00 |
| survey_date | "" | %td | 600 | 120 | 29feb2024 | 34.67 | 01jan2024 | 29feb2024 | 29apr2024 |

## Variable type: Categorical

| Name | Label | Value label | Complete obs | Number of levels | Number of unlabeled levels | Top count |
|---|---|---|---|---|---|---|
| region | "Region" | region | 588 | 7 | 4 | North:84 South:84 East:84 :84 :84 |
| tmt | "Any treatment" | tmt | 600 | 2 | 0 | Treatment:360 Control:240 |
| treatment | "Treatment arm" | treatment | 600 | 3 | 0 | Control:240 Treatment A:180 Treatment B:180 |
```

**✔ Same result as Stata** — 57 report lines compared. 52 are identical
as written; the other 5 contain only fields that cannot be identical
(see below) and agree once these fields are replaced by placeholders.

The same data with a CSV report:

Stata

``` ie-code
gen survey_date = mdy(1,1,2024) + mod(hhid*7, 120)
format survey_date %td
gen double interview_time = ///
  clock("2024-01-01 08:00:00", "YMDhms") + hhid*5400000
format interview_time %tc
gen half = hhid/2
gen big = hhid*1000
label variable big "Big number, scaled"
gen edge_byte = cond(hhid==1, 100, cond(hhid==2, -127, 0))
gen edge_int = cond(hhid==1, 101, 0)
gen edge_neg = cond(hhid==1, -128, 0)
gen region = mod(hhid, 7)
replace region = . if mod(hhid, 50) == 0
label define reg 0 "North" 1 "South" 2 "East"
label values region reg
label variable region "Region"
gen note = cond(mod(hhid,3)==0, "", "note " + string(mod(hhid,4)))
gen score = mod(hhid*13, 101) - 50
gen allmiss = .
gen str1 emptystr = ""
iesave "edge.dta", idvars(hhid district) ///
  version(14) replace report(csv)
```

``` ie-out
This report was created by the Stata command iesave (version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

Number of observations:,600
Number of variables:,27
ID variable(s):,hhid district
.dta version used:,14
Data signature:,600:27(90456):2554058167:1272303682
Last saved by:,User info withheld, see option userinfo in command iesave.
Last saved at:,21:07:58 28 Dec 2026

Variable type: String
Name,Label,Type,Complete obs,Number of levels
district_name,"District name",str6,600,6
emptystr,"",str1,0,0
note,"",str6,400,4

Variable type: Continuous
Name,Label,Type,Complete obs,Mean,Std Dev,p0,p25,p50,p75,p100
age,"Respondent age (years)",byte,588, 40.49, 11.9, 18, 32, 40, 49, 81
allmiss,"",byte,0, ., ., ., ., ., ., .
big,"Big number, scaled",long,600, 300500, 173349, 1000, 150500, 300500, 450500, 600000
consumption,"Monthly consumption (USD)",double,600, 2559, 1709, 444.5, 1419, 2053, 3219, 12705
district,"District (stratum)",byte,600, 3.5, 1.709, 1, 2, 3.5, 5, 6
edge_byte,"",byte,600, -.045, 6.604, -127, 0, 0, 0, 100
edge_int,"",int,600, .1683, 4.123, 0, 0, 0, 0, 101
edge_neg,"",int,600, -.2133, 5.226, -128, 0, 0, 0, 0
educ_years,"Years of education",byte,600, 7.173, 3.513, 0, 5, 7, 10, 18
female,"Respondent is female",byte,600, .445, .4974, 0, 0, 0, 1, 1
half,"",double,600, 150.3, 86.67, .5, 75.25, 150.3, 225.3, 300
has_phone,"Owns a mobile phone",byte,600, .5933, .4916, 0, 0, 1, 1, 1
hh_size,"Household size",byte,600, 4.588, 2.006, 1, 3, 4, 6, 11
hhid,"Household ID",int,600, 300.5, 173.3, 1, 150.5, 300.5, 450.5, 600
income,"Monthly income (USD)",double,582, 3739, 2841, 341.1, 1795, 2909, 4797, 20749
land_ha,"Land owned (ha)",double,591, 1.341, .9452, .03, .66, 1.12, 1.79, 6.76
sample_wt,"Sampling weight",double,600, 1.776, .7189, .502, 1.159, 1.796, 2.385, 2.996
score,"",byte,600, -.01667, 29.18, -50, -25, 0, 25, 50
village,"Village ID (cluster)",byte,600, 30.5, 17.33, 1, 15.5, 30.5, 45.5, 60

Variable type: Date or date-time
Name,Label,Format,Complete obs,Unique values,Mean,Std Dev,Min,Median,Max
interview_time,"",%tc,600,600,20jan2024 02:45:00, 9.36e+08,01jan2024 09:30:00,20jan2024 02:45:00,07feb2024 20:00:00
survey_date,"",%td,600,120,29feb2024, 34.67,01jan2024,29feb2024,29apr2024

Variable type: Categorical
Name,Label,Value label,Complete obs,Number of levels,Number of unlabeled levels,Top count
region,"Region",reg,588,7,1,North:84 South:84 East:84 :84 :84
tmt,"Any treatment",tmt,600,2,0,Treatment:360 Control:240
treatment,"Treatment arm",arms,600,3,0,Control:240 Treatment A:180 Treatment B:180
```

R

``` ie-code
d <- ie_sample
h <- as.vector(unclass(d$hhid)); attributes(h) <- NULL
d$survey_date <- as.Date("2024-01-01") + (h * 7) %% 120
d$interview_time <-
  as.POSIXct("2024-01-01 08:00:00", tz = "UTC") + h * 5400
d$half <- h / 2
d$big <- structure(h * 1000, label = "Big number, scaled")
d$edge_byte <- ifelse(h == 1, 100, ifelse(h == 2, -127, 0))
d$edge_int <- ifelse(h == 1, 101, 0)
d$edge_neg <- ifelse(h == 1, -128, 0)
reg <- h %% 7
reg[h %% 50 == 0] <- NA
d$region <- structure(reg, label = "Region",
  labels = c(North = 0, South = 1, East = 2))
d$note <- ifelse(h %% 3 == 0, "", paste("note", h %% 4))
d$score <- (h * 13) %% 101 - 50
d$allmiss <- NA_real_
d$emptystr <- ""
iesave(d, tempfile(fileext = ".dta"),
       idvars = c("hhid", "district"),
       version = 14, csv = TRUE)
```

``` ie-out
This report was created by the R function iesave() in the ietoolkit R package (version 0.1.0), a port of the Stata command iesave (ietoolkit version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

Number of observations:,600
Number of variables:,27
ID variable(s):,hhid district
.dta version used:,14
Data signature:,600:27:303b0aba8b4907b0cc22fd3255aa34a9
Last saved by:,User info withheld, see option userinfo in command iesave.
Last saved at:,02:21:26 29 Dec 2026

Variable type: String
Name,Label,Type,Complete obs,Number of levels
district_name,"District name",str6,600,6
emptystr,"",str1,0,0
note,"",str6,400,4

Variable type: Continuous
Name,Label,Type,Complete obs,Mean,Std Dev,p0,p25,p50,p75,p100
age,"Respondent age (years)",byte,588, 40.49, 11.9, 18, 32, 40, 49, 81
allmiss,"",byte,0, ., ., ., ., ., ., .
big,"Big number, scaled",long,600, 300500, 173349, 1000, 150500, 300500, 450500, 600000
consumption,"Monthly consumption (USD)",double,600, 2559, 1709, 444.5, 1419, 2053, 3219, 12705
district,"District (stratum)",byte,600, 3.5, 1.709, 1, 2, 3.5, 5, 6
edge_byte,"",byte,600, -.045, 6.604, -127, 0, 0, 0, 100
edge_int,"",int,600, .1683, 4.123, 0, 0, 0, 0, 101
edge_neg,"",int,600, -.2133, 5.226, -128, 0, 0, 0, 0
educ_years,"Years of education",byte,600, 7.173, 3.513, 0, 5, 7, 10, 18
female,"Respondent is female",byte,600, .445, .4974, 0, 0, 0, 1, 1
half,"",double,600, 150.3, 86.67, .5, 75.25, 150.3, 225.3, 300
has_phone,"Owns a mobile phone",byte,600, .5933, .4916, 0, 0, 1, 1, 1
hh_size,"Household size",byte,600, 4.588, 2.006, 1, 3, 4, 6, 11
hhid,"Household ID",int,600, 300.5, 173.3, 1, 150.5, 300.5, 450.5, 600
income,"Monthly income (USD)",double,582, 3739, 2841, 341.1, 1795, 2909, 4797, 20749
land_ha,"Land owned (ha)",double,591, 1.341, .9452, .03, .66, 1.12, 1.79, 6.76
sample_wt,"Sampling weight",double,600, 1.776, .7189, .502, 1.159, 1.796, 2.385, 2.996
score,"",byte,600, -.01667, 29.18, -50, -25, 0, 25, 50
village,"Village ID (cluster)",byte,600, 30.5, 17.33, 1, 15.5, 30.5, 45.5, 60

Variable type: Date or date-time
Name,Label,Format,Complete obs,Unique values,Mean,Std Dev,Min,Median,Max
interview_time,"",%tc,600,600,20jan2024 02:45:00, 9.36e+08,01jan2024 09:30:00,20jan2024 02:45:00,07feb2024 20:00:00
survey_date,"",%td,600,120,29feb2024, 34.67,01jan2024,29feb2024,29apr2024

Variable type: Categorical
Name,Label,Value label,Complete obs,Number of levels,Number of unlabeled levels,Top count
region,"Region",region,588,7,4,North:84 South:84 East:84 :84 :84
tmt,"Any treatment",tmt,600,2,0,Treatment:360 Control:240
treatment,"Treatment arm",treatment,600,3,0,Control:240 Treatment A:180 Treatment B:180
```

**✔ Same result as Stata** — 49 report lines compared. 44 are identical
as written; the other 5 contain only fields that cannot be identical
(see below) and agree once these fields are replaced by placeholders.

## Fields that cannot be identical

The comparisons above replace the following fields with placeholders
before comparing; every other character of the reports is compared as
written.

- The first line names the program that wrote the report.
- “Data signature”: Stata’s `datasignature` uses a checksum whose
  algorithm is not published. R reports `N:k:md5`, where `md5` is the
  MD5 hash of the variable names and values in their current order. Like
  Stata’s signature, it changes when any value, variable name or the
  sort order changes, so it serves the same purpose in Git.
- “Last saved at” is the time of saving, and “Last saved by” names the
  user and computer when `userinfo = TRUE` (without it, both languages
  write the same text).
- “Value label”: R has no names for sets of value labels, so R writes
  the name of the variable. This is also the name haven gives to the
  value label when it writes a `.dta` file. Stata writes the name of the
  label, `arms` for `treatment` in these data.
- “Number of unlabeled levels”: Stata 7.5 counts the words of a quoted
  string, which is always one, so it reports 1 whenever at least one
  level has no label. R reports the number of levels without a label: 4
  for `region` in Example 3. The comparison checks that both are zero or
  both are positive.
- “Top count”: Stata sorts the levels by their count with `gsort`, which
  orders levels with the same count arbitrarily, so two Stata runs can
  list “Treatment A:180 Treatment B:180” in either order. R lists tied
  levels in the order of their values. The comparison sorts tied levels
  by label, and when the five levels shown end in a tie that continues
  beyond them, it masks the labels of that tie.

The column “Type” holds the storage type the variable has after Stata’s
`compress`, which R computes from the values: `byte`, `int` or `long`
for integers in the ranges of these types, `double` for other numbers,
and `str#` for strings. It matches in every example. R has no
single-precision numbers, so `float` cannot occur, while data that Stata
stores as `float` show `double` in R. All statistics, formats and labels
are identical. Numbers are formatted with an exact port of Stata’s
`%9.4g` display format, which was checked against Stata on 40,000
numbers between 1e-10 and 1e12.

## Example 4: the .dta version of the saved file

For every Stata version, the file R saves has the same `.dta` format
(the release number in the file header) as the file Stata saves.

Stata

``` ie-code
foreach v in 12 12.1 13 13.1 14 15.1 16.0 19.5 {
  iesave "v.dta", idvars(hhid) version(`v') replace
  dtaversion "v.dta"
}
```

R

``` ie-code
for (v in c("12", "12.1", "13", "13.1", "14", "15.1",
           "16.0", "19.5")) {
  iesave(ie_sample, "v.dta", idvars = "hhid",
         version = v, replace = TRUE)
}
```

| version() | Stata: release written | R: release written |
|-----------|------------------------|--------------------|
| 12        | 115                    | 115                |
| 12.1      | 115                    | 115                |
| 13        | 117                    | 117                |
| 13.1      | 117                    | 117                |
| 14        | 118                    | 118                |
| 15.1      | 118                    | 118                |
| 16.0      | 118                    | 118                |
| 19.5      | 118                    | 118                |

**✔ Same result as Stata** — 8 versions compared; release numbers
identical (115 is .dta version 12, 117 is 13, 118 is 14).

## Example 5: errors

[`iesave()`](https://rrmaximiliano.github.io/ietoolkit-r/reference/iesave.md)
stops with an error exactly where Stata does. The R error carries
Stata’s return code in its field `rc`, which the table compares.

| Case | Stata return code | R return code |
|----|----|----|
| A duplicated ID | 459 | 459 |
| A missing ID | 459 | 459 |
| Two ID variables, one missing and one duplicated value | 459 | 459 |
| version(16), which is not an allowed version | 198 | 198 |
| version(11) | 198 | 198 |
| A data file ending in .txt | 198 | 198 |
| A folder that does not exist | 601 | 601 |
| An ID variable that does not exist | 111 | 111 |
| The data file exists and replace is not used | 602 | 602 |
| The report exists and its replace is not used | 601 | 601 |
| A report file ending in .txt | 601 | 601 |
| A report folder that does not exist | 601 | 601 |

**✔ Same result as Stata** — 12 error cases compared; return codes
identical.

For example, a duplicated ID gives this error in R:

``` r

d <- ie_sample
d$hhid[2] <- 1
iesave(d, tempfile(fileext = ".rds"), idvars = "hhid")
```

    ## Error:
    ## ! To be uniquely identifying, the ID variable(s) should not have any duplicates. The ID variable(s) hhid has duplicate observations in the following values:
    ##  hhid
    ##     1
    ##     1
    ## The variable(s) hhid do not uniquely identify the observations.

R allows `.rds` and `.csv` data files, which Stata does not write, so an
extension error in R lists these formats as allowed. Stata also rejects
a report path without a folder, such as `report(path("r.md"))`, because
it looks for the folder before the last slash; R reads such a path as
relative to the working directory.

## Returned values

| Returned value | Stata r() | R |
|----|----|----|
| idvars | hhid | hhid |
| N | 600 | 600 |
| numvars | 15 | 15 |
| username | Username withheld, see option userinfo in command iesave. | Username withheld, see option userinfo in command iesave. |
| computerid | Computer ID withheld, see option userinfo in command iesave. | Computer ID withheld, see option userinfo in command iesave. |
| versions | c(stata_version):19.5 c(version):12 c(userversion):19.5 | R.version:4.6.2 ietoolkit:0.1.0 |
| datasig | 600:15(76856):2201876321:25872407 | 600:15:fe4b5c477bcf624424d41ad72aa29e31 |

**✔ Same result as Stata** — All 7 values Stata returns are returned in
R; the 5 that do not depend on the software are identical. The data
signature and the version settings differ by design.

For `.rds` files, the same metadata is stored in the attribute
`"iesave"` of the saved data, the counterpart of the characteristics
`_dta[iesave_*]` that Stata adds to the data. haven cannot write
characteristics or notes, so a `.dta` file saved by R does not contain
them.
