* Reference outputs for iedropone. For each case that succeeds, the IDs of
* the households that remain are written to ../stata/iedropone_<case>.csv.
* For each error case, the return code and the number of observations left
* (nothing may be dropped) are written to ../stata/iedropone_errors.csv.
* The R tests in tests/testthat/test-iedropone.R run the same cases.

do _helpers.do

capture program drop keep_case
program define keep_case
  syntax anything(name=case) , cmd(string asis)
  ie_load sample
  `cmd'
  export delimited hhid using "${ref}/iedropone_`case'.csv", replace
end

* 1. One observation
keep_case single, cmd(iedropone if hhid == 17)

* 2. Exactly ten observations
keep_case numobs, cmd(iedropone if village == 3, numobs(10))

* 3. Several numeric values within a condition
keep_case mval_num, cmd(iedropone if district == 2, mvar(hhid) mval(101 105 110))

* 4. Several string values, no condition, 100 observations each
keep_case mval_str, cmd(iedropone, mvar(district_name) mval(Alto Bajo) numobs(100))

* 5. No match allowed with zerook
keep_case zerook, cmd(iedropone if hhid == 9999, zerook)

* 6. Missing values: Stata counts a missing age as larger than 75, so the
*    condition matches 1 household aged over 75 and the 12 with missing age
keep_case missing, cmd(iedropone if age > 75, numobs(13))

* Error cases
tempname fh
file open `fh' using "${ref}/iedropone_errors.csv", write text replace
file write `fh' "case,rc,N" _n

capture program drop err_case
program define err_case
  syntax anything(name=case) , fh(string) cmd(string asis)
  ie_load sample
  capture noisily `cmd'
  file write `fh' "`case',`=_rc',`=_N'" _n
end

err_case zero_match, fh(`fh') cmd(iedropone if hhid == 9999)
err_case too_many, fh(`fh') cmd(iedropone if village == 3)
err_case too_few, fh(`fh') cmd(iedropone if village == 3, numobs(11))
err_case zerook_too_many, fh(`fh') cmd(iedropone if village == 3, zerook)
err_case mval_one_zero, fh(`fh') cmd(iedropone if district == 2, mvar(hhid) mval(101 9999 110))
err_case mval_one_too_many, fh(`fh') cmd(iedropone, mvar(district_name) mval(Alto Bajo))
err_case mvar_without_mval, fh(`fh') cmd(iedropone if hhid == 1, mvar(hhid))
err_case mval_without_mvar, fh(`fh') cmd(iedropone if hhid == 1, mval(1))
err_case no_condition, fh(`fh') cmd(iedropone)
err_case numobs_zero, fh(`fh') cmd(iedropone if hhid == 1, numobs(0))
err_case numobs_fraction, fh(`fh') cmd(iedropone if hhid == 1, numobs(1.5))
err_case mvar_not_found, fh(`fh') cmd(iedropone, mvar(nosuchvar) mval(1))
err_case mval_not_numeric, fh(`fh') cmd(iedropone, mvar(hhid) mval(abc))
err_case missing_r_semantics, fh(`fh') cmd(iedropone if age > 75)

file close `fh'
