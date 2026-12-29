* Reference outputs for ieboilstart and ietoolkit. R has no counterpart of
* Stata's version command, so only the returned values and the error cases
* are compared:
*   ../stata/ieboilstart_return.csv    r() of ieboilstart for allowed versions
*   ../stata/ieboilstart_errors.csv    return code of each error case
*   ../stata/ieboilstart_ietoolkit.csv r() of ietoolkit
* The option nopermanently is always used, so that running this file does not
* change the default settings of the Stata installation. ieboilstart runs
* clear all (unless noclear is used), which closes open files, so each result
* is appended to its file right after the call.
* The R tests in tests/testthat/test-ieboilstart.R and test-ietoolkit.R use
* these files.

do _helpers.do
local ref "${ref}"

* ietoolkit
ietoolkit
tempname fh
file open `fh' using "`ref'/ieboilstart_ietoolkit.csv", write text replace
file write `fh' "name,value" _n
file write `fh' `"version,"`r(version)'""' _n
foreach r in versiondate stata_target_versions dta_target_versions {
  file write `fh' `"`r',"`r(`r')'""' _n
}
file close `fh'

* Returned values for allowed versions, with and without clearing
file open `fh' using "`ref'/ieboilstart_return.csv", write text replace
file write `fh' "case,name,value" _n
file close `fh'
foreach case in 12.1 15.1 19.5 {
  ieboilstart, versionnumber(`case') nopermanently
  local rnames : r(macros)
  local rversion "`r(version)'"
  file open `fh' using "`ref'/ieboilstart_return.csv", write text append
  foreach r of local rnames {
    file write `fh' `"`case',`r',"`rversion'""' _n
  }
  file close `fh'
}
ieboilstart, versionnumber(14.0) nopermanently noclear quietly
local rnames : r(macros)
local rversion "`r(version)'"
file open `fh' using "`ref'/ieboilstart_return.csv", write text append
foreach r of local rnames {
  file write `fh' `"14.0 noclear quietly,`r',"`rversion'""' _n
}
file close `fh'

* Error cases (noclear keeps the file handle open where the case allows it)
file open `fh' using "`ref'/ieboilstart_errors.csv", write text replace
file write `fh' "case,rc" _n
file close `fh'

capture program drop err_case
program define err_case
  syntax anything(name=case) , ref(string) cmd(string asis)
  capture noisily `cmd'
  local rc = _rc
  tempname fh
  file open `fh' using "`ref'/ieboilstart_errors.csv", write text append
  file write `fh' "`case',`rc'" _n
  file close `fh'
end

err_case version_too_old, ref(`ref') cmd(ieboilstart, versionnumber(11) nopermanently noclear)
err_case version_not_listed, ref(`ref') cmd(ieboilstart, versionnumber(16) nopermanently noclear)
err_case version_malformed, ref(`ref') cmd(ieboilstart, versionnumber(abc) nopermanently noclear)
err_case version_too_new, ref(`ref') cmd(ieboilstart, versionnumber(99.0) nopermanently noclear)
err_case adopath_no_suboption, ref(`ref') cmd(ieboilstart, versionnumber(15.1) adopath("`c(tmpdir)'") nopermanently noclear)
err_case adopath_bad_suboption, ref(`ref') cmd(ieboilstart, versionnumber(15.1) adopath("`c(tmpdir)'", sloppy) nopermanently noclear)
err_case adopath_no_folder, ref(`ref') cmd(ieboilstart, versionnumber(15.1) adopath("`c(tmpdir)'/no/such/folder", strict) nopermanently noclear)
err_case noclear_maxvar, ref(`ref') cmd(ieboilstart, versionnumber(15.1) maxvar(5000) nopermanently noclear)
err_case maxvar_too_low, ref(`ref') cmd(ieboilstart, versionnumber(15.1) maxvar(100) nopermanently)
err_case matsize_too_high, ref(`ref') cmd(ieboilstart, versionnumber(15.1) matsize(20000) nopermanently noclear)
err_case setmem_deprecated, ref(`ref') cmd(ieboilstart, versionnumber(15.1) setmem(1g) nopermanently noclear)
