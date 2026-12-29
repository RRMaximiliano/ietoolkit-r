* Shared helpers for the ietoolkit R/Stata validation do-files.
* Run every validation do-file from inst/validation/do so that the relative
* paths below resolve: the data are in ../../extdata and the reference
* outputs are written to ../stata.

version 19
set more off
set varabbrev off
set linesize 255
set type double

global extdata "../../extdata"
global ref     "../stata"

* Load one of the synthetic example datasets with the same labels as in R
capture program drop ie_load
program define ie_load
  args which
  import delimited using "${extdata}/ie_`which'.csv", clear asdouble ///
    varnames(1) case(preserve) encoding("utf-8")
  label define arms 0 "Control" 1 "Treatment A" 2 "Treatment B", replace
  label define tmt  0 "Control" 1 "Treatment", replace
  label values treatment arms
  label values tmt tmt
  label variable hhid      "Household ID"
  label variable village   "Village ID (cluster)"
  label variable district  "District (stratum)"
  label variable treatment "Treatment arm"
  label variable tmt       "Any treatment"
  if "`which'" == "sample" {
    label variable district_name "District name"
    label variable female      "Respondent is female"
    label variable age         "Respondent age (years)"
    label variable educ_years  "Years of education"
    label variable hh_size     "Household size"
    label variable income      "Monthly income (USD)"
    label variable land_ha     "Land owned (ha)"
    label variable has_phone   "Owns a mobile phone"
    label variable consumption "Monthly consumption (USD)"
    label variable sample_wt   "Sampling weight"
  }
  if "`which'" == "panel" {
    label define round 0 "Baseline" 1 "Endline", replace
    label values round round
    label variable round       "Survey round"
    label variable income      "Monthly income (USD)"
    label variable consumption "Monthly consumption (USD)"
    label variable has_phone   "Owns a mobile phone"
  }
end

* Write a matrix to CSV with full precision. Extended missing values are
* written as their codes (.c, .n, ...), so R can compare them as well.
capture program drop ie_mat2csv
program define ie_mat2csv
  args matname filename
  tempname fh M
  matrix `M' = `matname'
  local cn : colnames `M'
  local rn : rownames `M'
  file open `fh' using "`filename'", write text replace
  file write `fh' "row"
  foreach c of local cn {
    file write `fh' ",`c'"
  }
  file write `fh' _n
  forvalues i = 1/`=rowsof(`M')' {
    local r : word `i' of `rn'
    file write `fh' "`r'"
    forvalues j = 1/`=colsof(`M')' {
      local v = strofreal(`M'[`i',`j'], "%24.17g")
      file write `fh' ",`=trim("`v'")'"
    }
    file write `fh' _n
  }
  file close `fh'
end
