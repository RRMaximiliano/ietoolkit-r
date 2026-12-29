* Reference outputs for iesave. The reports are written to
* ../stata/iesave_<case>.md or .csv; the returned values, the .dta versions
* of the saved files and the return codes of the error cases are written to
* ../stata/iesave_return.csv, iesave_dtaversion.csv and iesave_errors.csv.
* The data files themselves are saved in a temporary folder.
* The R tests in tests/testthat/test-iesave.R run the same cases.

do _helpers.do

local tmp "`c(tmpdir)'/iesave_validation"
capture mkdir "`tmp'"

* Extra variables covering every section and edge of the report: dates,
* date-times, labels with commas, unlabelled levels, missing values, empty
* strings, and the ranges of the byte, int and long storage types.
capture program drop add_edge_vars
program define add_edge_vars
  gen survey_date = mdy(1,1,2024) + mod(hhid*7, 120)
  format survey_date %td
  gen double interview_time = clock("2024-01-01 08:00:00", "YMDhms") + hhid*5400000
  format interview_time %tc
  gen half = hhid/2
  gen big = hhid*1000
  label variable big "Big number, scaled"
  gen edge_byte = cond(hhid==1, 100, cond(hhid==2, -127, 0))
  gen edge_int = cond(hhid==1, 101, 0)
  gen edge_neg = cond(hhid==1, -128, 0)
  gen region = mod(hhid, 7)
  replace region = . if mod(hhid, 50) == 0
  label define reg 0 "North" 1 "South" 2 "East", replace
  label values region reg
  label variable region "Region"
  gen note = cond(mod(hhid,3)==0, "", "note " + string(mod(hhid,4)))
  gen score = mod(hhid*13, 101) - 50
  gen allmiss = .
  gen str1 emptystr = ""
end

* 1. Markdown report, variables sorted alphabetically, version 15 (saves .dta 14)
ie_load sample
iesave "`tmp'/basic.dta", idvars(hhid) version(15) replace ///
  report(path("${ref}/iesave_basic.md") replace)

* Returned values
tempname fh
file open `fh' using "${ref}/iesave_return.csv", write text replace
file write `fh' "name,value" _n
foreach r in idvars N numvars username computerid versions datasig {
  file write `fh' `"`r',"`r(`r')'""' _n
}
file close `fh'

* 2. CSV report in the order of the data, version 13.1 (saves .dta 13)
ie_load sample
iesave "`tmp'/csv.dta", idvars(hhid) version(13.1) replace ///
  report(path("${ref}/iesave_csv.csv") replace noalpha)

* 3. Edge cases with two ID variables, markdown and CSV reports
ie_load sample
add_edge_vars
iesave "`tmp'/edge.dta", idvars(hhid district) version(14) replace ///
  report(path("${ref}/iesave_edge.md") replace)
ie_load sample
add_edge_vars
iesave "`tmp'/edge.dta", idvars(hhid district) version(14) replace ///
  report(path("${ref}/iesave_edge.csv") replace)

* 4. The .dta version used for each allowed version, read back from the file
file open `fh' using "${ref}/iesave_dtaversion.csv", write text replace
file write `fh' "version,release" _n
foreach v in 12 12.1 13 13.1 14 15.1 16.0 19.5 {
  ie_load sample
  iesave "`tmp'/v.dta", idvars(hhid) version(`v') replace
  dtaversion "`tmp'/v.dta"
  file write `fh' `""`v'",`r(version)'"' _n
}
file close `fh'

* 5. Error cases: the return code of each
capture program drop err_case
program define err_case
  syntax anything(name=case) , fh(string) cmd(string asis)
  capture noisily `cmd'
  file write `fh' "`case',`=_rc'" _n
end

file open `fh' using "${ref}/iesave_errors.csv", write text replace
file write `fh' "case,rc" _n

ie_load sample
replace hhid = 1 in 2
err_case dup_id, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(hhid) version(14) replace)

ie_load sample
replace hhid = . in 3
err_case missing_id, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(hhid) version(14) replace)

ie_load sample
replace village = . in 3
replace hhid = 1 in 2
err_case missing_dup_two_ids, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(hhid village) version(14) replace)

ie_load sample
err_case version_16, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(hhid) version(16) replace)
err_case version_11, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(hhid) version(11) replace)
err_case bad_extension, fh(`fh') cmd(iesave "`tmp'/err.txt", idvars(hhid) version(14) replace)
err_case no_folder, fh(`fh') cmd(iesave "`tmp'/no/such/folder/err.dta", idvars(hhid) version(14) replace)
err_case idvar_not_found, fh(`fh') cmd(iesave "`tmp'/err.dta", idvars(nosuchvar) version(14) replace)

capture erase "`tmp'/exists.dta"
iesave "`tmp'/exists.dta", idvars(hhid) version(14)
err_case file_exists, fh(`fh') cmd(iesave "`tmp'/exists.dta", idvars(hhid) version(14))

capture erase "`tmp'/rep.md"
iesave "`tmp'/rep.dta", idvars(hhid) version(14) replace report(path("`tmp'/rep.md"))
err_case report_exists, fh(`fh') cmd(iesave "`tmp'/rep.dta", idvars(hhid) version(14) replace report(path("`tmp'/rep.md")))
err_case report_bad_extension, fh(`fh') cmd(iesave "`tmp'/rep.dta", idvars(hhid) version(14) replace report(path("`tmp'/rep.txt")))
err_case report_no_folder, fh(`fh') cmd(iesave "`tmp'/rep.dta", idvars(hhid) version(14) replace report(path("`tmp'/no/such/rep.md")))

file close `fh'
