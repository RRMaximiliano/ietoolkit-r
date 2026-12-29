* Reference outputs for iefolder. The do-file builds one DataWork folder in a
* scratch folder under c(tmpdir), step by step, and after each step records
* ../stata/iefolder_tree_<step>.txt   every folder (ending in /) and file
*                                     below the project folder, one per line
* ../stata/iefolder_files/master_<step>.do   the project master do-file
* After the last step all do-files in the tree are copied to
* ../stata/iefolder_files/<file name> (the file names are unique). Calls that
* must fail are run with capture and their return codes are written to
* ../stata/iefolder_errors.csv. The R tests in tests/testthat/test-iefolder.R
* repeat every step and compare trees and file contents.

do _helpers.do

* ---- scratch folder (outside the package) ----------------------------------
local tmp = c(tmpdir)
if substr("`tmp'", -1, 1) == "/" local tmp = substr("`tmp'", 1, strlen("`tmp'") - 1)
global iefroot "`tmp'/ietk_iefolder"
shell rm -rf "${iefroot}"
mkdir "${iefroot}"
global proj "${iefroot}/project"
mkdir "${proj}"

shell rm -rf "${ref}/iefolder_files"
shell rm -f "${ref}"/iefolder_tree_*.txt "${ref}/iefolder_errors.csv"
mkdir "${ref}/iefolder_files"

* ---- helpers ----------------------------------------------------------------

* Write all relative paths below `root' to `outfile'. With copydo, copy every
* .do file to ${ref}/iefolder_files/<file name>.
capture program drop ief_tree
program define ief_tree
  syntax , root(string) outfile(string) [copydo]
  tempname fh
  file open `fh' using `"`outfile'"', write text replace
  ief_walk `"`root'"' "" `fh' "`copydo'"
  file close `fh'
end

capture program drop ief_walk
program define ief_walk
  args root rel fh copydo
  if `"`rel'"' == "" local here `"`root'"'
  else local here `"`root'/`rel'"'
  local fl : dir `"`here'"' files "*", respectcase
  local dl : dir `"`here'"' dirs  "*", respectcase
  foreach f of local fl {
    if `"`rel'"' == "" local p `"`f'"'
    else local p `"`rel'/`f'"'
    file write `fh' `"`p'"' _n
    if "`copydo'" != "" & substr(`"`f'"', -3, 3) == ".do" {
      copy `"`here'/`f'"' `"${ref}/iefolder_files/`f'"', replace
    }
  }
  foreach d of local dl {
    if `"`rel'"' == "" local p `"`d'"'
    else local p `"`rel'/`d'"'
    file write `fh' `"`p'/"' _n
    ief_walk `"`root'"' `"`p'"' `fh' "`copydo'"
  }
end

* Record the tree and the project master do-file after one step
capture program drop ief_snap
program define ief_snap
  args step
  ief_tree, root("${proj}") outfile("${ref}/iefolder_tree_`step'.txt")
  copy "${proj}/DataWork/Project_MasterDofile.do" ///
    "${ref}/iefolder_files/master_`step'.do", replace
end

* ---- 1. new project -----------------------------------------------------------
iefolder new project, projectfolder("${proj}")
ief_snap project

* ---- 2. new round without abbreviation ----------------------------------------
iefolder new round Baseline, projectfolder("${proj}")
ief_snap round

* ---- 3. second round with an abbreviation -------------------------------------
iefolder new round Endline, projectfolder("${proj}") abbreviation(EL)
ief_snap round_abb

* ---- 4. new unit of observation with an abbreviation --------------------------
iefolder new unitofobs household, projectfolder("${proj}") abbreviation(HH)
ief_snap unitofobs

* ---- 5. new unit of observation without an abbreviation -----------------------
iefolder new unitofobs village, projectfolder("${proj}")
ief_snap unitofobs_noabb

* ---- 6. new subfolder -----------------------------------------------------------
iefolder new subfolder followup, projectfolder("${proj}")
ief_snap subfolder

* ---- 7. new round inside the subfolder ----------------------------------------
iefolder new round studentFU, projectfolder("${proj}") subfolder(followup) abbreviation(sFU)
ief_snap round_subfolder

* All do-files in the final tree
ief_tree, root("${proj}") outfile("${ref}/iefolder_tree_final.txt") copydo

* ---- 8. calls that must fail ----------------------------------------------------
* A DataWork folder without master do-file, for the missing-file error
mkdir "${iefroot}/nomaster"
mkdir "${iefroot}/nomaster/DataWork"
mkdir "${iefroot}/nomaster/DataWork/EncryptedData"

tempname eh
file open `eh' using "${ref}/iefolder_errors.csv", write text replace
file write `eh' "case,rc" _n

capture program drop ief_err
program define ief_err
  syntax anything(name=case) , handle(string) cmd(string asis)
  capture noisily `cmd'
  file write `handle' "`case',`=_rc'" _n
end

ief_err project_exists,  handle(`eh') cmd(iefolder new project, projectfolder("${proj}"))
ief_err no_parent,       handle(`eh') cmd(iefolder new project, projectfolder("${iefroot}/nosuch"))
ief_err round_exists,    handle(`eh') cmd(iefolder new round Baseline, projectfolder("${proj}"))
ief_err abb_used,        handle(`eh') cmd(iefolder new round Midline, projectfolder("${proj}") abbreviation(EL))
ief_err name_used_unit,  handle(`eh') cmd(iefolder new round household, projectfolder("${proj}"))
ief_err name_used_abb,   handle(`eh') cmd(iefolder new subfolder HH, projectfolder("${proj}"))
ief_err no_subfolder,    handle(`eh') cmd(iefolder new round Midline, projectfolder("${proj}") subfolder(nosuch))
ief_err bad_subcommand,  handle(`eh') cmd(iefolder create round Midline, projectfolder("${proj}"))
ief_err bad_itemtype,    handle(`eh') cmd(iefolder new survey Midline, projectfolder("${proj}"))
ief_err project_name,    handle(`eh') cmd(iefolder new project Midline, projectfolder("${proj}"))
ief_err no_name,         handle(`eh') cmd(iefolder new round, projectfolder("${proj}"))
ief_err abb_subfolder,   handle(`eh') cmd(iefolder new subfolder midsub, projectfolder("${proj}") abbreviation(ms))
ief_err two_words,       handle(`eh') cmd(iefolder new round Mid line, projectfolder("${proj}"))
ief_err invalid_name,    handle(`eh') cmd(iefolder new round 2ndround, projectfolder("${proj}"))
ief_err short_name,      handle(`eh') cmd(iefolder new round A, projectfolder("${proj}"))
ief_err invalid_abb,     handle(`eh') cmd(iefolder new round Midline, projectfolder("${proj}") abbreviation(2M))
ief_err subfolder_unit,  handle(`eh') cmd(iefolder new unitofobs school, projectfolder("${proj}") subfolder(followup))
ief_err subfolder_space, handle(`eh') cmd(iefolder new round Midline, projectfolder("${proj}") subfolder(a b))
ief_err no_master,       handle(`eh') cmd(iefolder new round Midline, projectfolder("${iefroot}/nomaster"))
file close `eh'

* The failed calls must leave the folder tree and the master do-file unchanged
ief_snap after_errors
