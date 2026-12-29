* Reference outputs for iegitaddmd. Each case builds the same small fixture
* folder tree in a scratch folder under c(tmpdir), runs iegitaddmd on it and
* records
* ../stata/iegitaddmd_tree_<case>.txt  every folder (ending in /) and file
*                                      below the fixture root, with the file
*                                      size in bytes after a tab
* ../stata/iegitaddmd_log_<case>.txt   the "File [...] created", "DRY RUN!"
*                                      and "SKIPPED:" lines of the output,
*                                      with the fixture root replaced by <root>
* The default placeholder file is copied to ../stata/iegitaddmd_README.md.
* Calls that must fail are run with capture and their return codes are
* written to ../stata/iegitaddmd_errors.csv. The R tests in
* tests/testthat/test-iegitaddmd.R build the same fixture and compare.

do _helpers.do

* ---- scratch folder (outside the package) ----------------------------------
local tmp = c(tmpdir)
if substr("`tmp'", -1, 1) == "/" local tmp = substr("`tmp'", 1, strlen("`tmp'") - 1)
global igroot "`tmp'/ietk_iegitaddmd"
shell rm -rf "${igroot}"
mkdir "${igroot}"
shell rm -f "${ref}"/iegitaddmd_*

* ---- helpers ----------------------------------------------------------------

* Write a small text file
capture program drop ig_file
program define ig_file
  args path text
  tempname fh
  file open `fh' using `"`path'"', write text replace
  file write `fh' `"`text'"' _n
  file close `fh'
end

* The fixture:
*   <root>/.git/HEAD
*   <root>/code/                      empty
*   <root>/data/raw/                  empty
*   <root>/data/clean/data.csv
*   <root>/docs/README.md             an existing README
*   <root>/hidden/.gitkeep            only a hidden file
*   <root>/output/tables/             empty
*   <root>/output/figures/            empty
*   <root>/skipme/empty/              empty
capture program drop ig_fixture
program define ig_fixture
  args root
  mkdir `"`root'"'
  foreach d in .git code data data/raw data/clean docs hidden output ///
               output/tables output/figures skipme skipme/empty {
    mkdir `"`root'/`d'"'
  }
  ig_file `"`root'/.git/HEAD"' "ref: refs/heads/main"
  ig_file `"`root'/data/clean/data.csv"' "id,value"
  ig_file `"`root'/docs/README.md"' "# Existing documentation"
  ig_file `"`root'/hidden/.gitkeep"' ""
end

* Write all relative paths below `root' with file sizes
capture program drop ig_tree
program define ig_tree
  args root outfile
  tempname fh
  file open `fh' using `"`outfile'"', write text replace
  ig_walk `"`root'"' "" `fh'
  file close `fh'
end

capture program drop ig_walk
program define ig_walk
  args root rel fh
  if `"`rel'"' == "" local here `"`root'"'
  else local here `"`root'/`rel'"'
  local fl : dir `"`here'"' files "*", respectcase
  local dl : dir `"`here'"' dirs  "*", respectcase
  foreach f of local fl {
    if `"`rel'"' == "" local p `"`f'"'
    else local p `"`rel'/`f'"'
    checksum `"`here'/`f'"'
    file write `fh' `"`p'"' _tab "`r(filelen)'" _n
  }
  foreach d of local dl {
    if `"`rel'"' == "" local p `"`d'"'
    else local p `"`rel'/`d'"'
    file write `fh' `"`p'/"' _n
    ig_walk `"`root'"' `"`p'"' `fh'
  }
end

* Keep the lines of a text log that report files and skipped folders
capture program drop ig_logfilter
program define ig_logfilter
  args logfile outfile root
  tempname in out
  file open `in'  using `"`logfile'"', read text
  file open `out' using `"`outfile'"', write text replace
  file read `in' line
  while r(eof) == 0 {
    local line = trim(`"`macval(line)'"')
    if strpos(`"`macval(line)'"', "File [") == 1 | strpos(`"`macval(line)'"', "DRY RUN!") == 1 | ///
       strpos(`"`macval(line)'"', "SKIPPED:") == 1 {
      local line : subinstr local line "`root'" "<root>", all
      file write `out' `"`macval(line)'"' _n
    }
    file read `in' line
  }
  file close `in'
  file close `out'
end

* Run one case on a fresh fixture
capture program drop ig_case
program define ig_case
  syntax anything(name=case) , [opts(string asis)]
  local root "${igroot}/`case'/proj"
  mkdir "${igroot}/`case'"
  ig_fixture "`root'"
  log using "${igroot}/`case'.log", text replace name(iglog)
  iegitaddmd, folder("`root'") `opts'
  log close iglog
  ig_tree "`root'" "${ref}/iegitaddmd_tree_`case'.txt"
  ig_logfilter "${igroot}/`case'.log" "${ref}/iegitaddmd_log_`case'.txt" "`root'"
end

* A custom placeholder file outside the fixtures
mkdir "${igroot}/custom"
ig_file "${igroot}/custom/placeholder.txt" "This folder is intentionally empty."

* ---- 1. default: placeholder in every empty folder ---------------------------
ig_case default, opts(automatic)
copy "${igroot}/default/proj/code/README.md" "${ref}/iegitaddmd_README.md", replace

* ---- 2. custom placeholder file ------------------------------------------------
ig_case customfile, opts(customfile("${igroot}/custom/placeholder.txt") automatic)

* ---- 3. skip a folder by name --------------------------------------------------
ig_case skipfolders, opts(skipfolders(skipme) automatic)

* ---- 4. all folders, keep existing README files --------------------------------
ig_case all_skip, opts(all skip automatic)

* ---- 5. all folders, overwrite existing README files ---------------------------
ig_case all_replace, opts(all replace automatic)

* ---- 6. dry run: list files without creating them -------------------------------
ig_case dryrun, opts(automatic dryrun)

* ---- 7. compare a clone with the original folder tree ---------------------------
* The clone has .git, code (with a file) and data/clean (with a file);
* every folder that exists only in the original gets a placeholder.
capture program drop ig_clone
program define ig_clone
  args root
  mkdir `"`root'"'
  foreach d in .git code data data/clean {
    mkdir `"`root'/`d'"'
  }
  ig_file `"`root'/.git/HEAD"' "ref: refs/heads/main"
  ig_file `"`root'/code/main.do"' "* main"
  ig_file `"`root'/data/clean/data.csv"' "id,value"
end

foreach case in compare compare_custom {
  mkdir "${igroot}/`case'"
  mkdir "${igroot}/`case'/original"
  mkdir "${igroot}/`case'/clone"
  ig_fixture "${igroot}/`case'/original/proj"
  ig_clone   "${igroot}/`case'/clone/proj"
  local opts automatic
  if "`case'" == "compare_custom" local opts `"customfile("${igroot}/custom/placeholder.txt") automatic"'
  log using "${igroot}/`case'.log", text replace name(iglog)
  iegitaddmd, folder("${igroot}/`case'/clone/proj") comparefolder("${igroot}/`case'/original/proj") `opts'
  log close iglog
  ig_tree "${igroot}/`case'/clone/proj" "${ref}/iegitaddmd_tree_`case'.txt"
  ig_logfilter "${igroot}/`case'.log" "${ref}/iegitaddmd_log_`case'.txt" "${igroot}/`case'/clone/proj"
}

* ---- 8. calls that must fail -----------------------------------------------------
mkdir "${igroot}/errors"
ig_fixture "${igroot}/errors/proj"
mkdir "${igroot}/errors/other"
mkdir "${igroot}/errors/other/data"

tempname eh
file open `eh' using "${ref}/iegitaddmd_errors.csv", write text replace
file write `eh' "case,rc" _n

capture program drop ig_err
program define ig_err
  syntax anything(name=case) , handle(string) cmd(string asis)
  capture noisily `cmd'
  file write `handle' "`case',`=_rc'" _n
end

local r "${igroot}/errors/proj"
ig_err no_folder,      handle(`eh') cmd(iegitaddmd, folder("${igroot}/nosuch") automatic)
ig_err short_folder,   handle(`eh') cmd(iegitaddmd, folder("/tmp") automatic)
ig_err no_compare,     handle(`eh') cmd(iegitaddmd, folder("`r'") comparefolder("${igroot}/nosuch") automatic)
ig_err compare_name,   handle(`eh') cmd(iegitaddmd, folder("`r'") comparefolder("${igroot}/errors/other/data") automatic)
ig_err no_customfile,  handle(`eh') cmd(iegitaddmd, folder("`r'") customfile("${igroot}/nosuch.md") automatic)
ig_err skip_replace,   handle(`eh') cmd(iegitaddmd, folder("`r'") all skip replace automatic)
ig_err compare_all,    handle(`eh') cmd(iegitaddmd, folder("`r'") comparefolder("${igroot}/default/proj") all automatic)
ig_err skip_slash,     handle(`eh') cmd(iegitaddmd, folder("`r'") skipfolders("data/raw") automatic)
ig_err skip_wildcard,  handle(`eh') cmd(iegitaddmd, folder("`r'") skipfolders("da*") automatic)
ig_err all_exists,     handle(`eh') cmd(iegitaddmd, folder("`r'") all automatic)
file close `eh'
