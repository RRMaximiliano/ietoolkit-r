* Reference outputs for ieddtab. Each case writes the result matrix
* r(ieddtabResults), the LaTeX table and the table shown in the Results
* window to ../stata/ieddtab_<case>.*
* The R tests in tests/testthat/test-ieddtab.R run the same cases.

do _helpers.do

* Load the panel and add the variables some cases need
capture program drop ie_load_dd
program define ie_load_dd
  ie_load panel
  * Integer weights (frequency, analytic, probability) and non-integer
  * importance weights
  gen double wt  = 1 + mod(hhid, 4)
  gen double iwt = 0.5 + mod(hhid, 5) / 4
  * Covariate with missing values
  gen double hhsize = 2 + mod(hhid * 7, 9)
  replace hhsize = . if mod(hhid, 37) == 0
  * Outcome without a variable label
  gen double cons_k = consumption / 1000
  * Cluster variable with missing values
  gen double village_m = village
  replace village_m = . if village == 3
end

* Keep only the table lines (starting with + or |) of a Results-window log,
* so that the stored file holds no log header with local paths
capture program drop ie_keeptable
program define ie_keeptable
  args filename
  tempname fin fout
  tempfile tmp
  file open `fin' using "`filename'", read text
  file open `fout' using "`tmp'", write text replace
  file read `fin' line
  while r(eof) == 0 {
    local c = substr(`"`macval(line)'"', 1, 1)
    if inlist(`"`c'"', "+", "|") file write `fout' `"`macval(line)'"' _n
    file read `fin' line
  }
  file close `fin'
  file close `fout'
  copy "`tmp'" "`filename'", replace
end

capture program drop run_case
program define run_case
  syntax anything(name=case) , cmd(string asis)
  ie_load_dd
  log using "${ref}/ieddtab_`case'_window.txt", text replace name(win)
  `cmd' savetex("${ref}/ieddtab_`case'.tex") replace
  * Copy the result before -log close- clears r()
  tempname res
  matrix `res' = r(ieddtabResults)
  log close win
  ie_keeptable "${ref}/ieddtab_`case'_window.txt"
  ie_mat2csv `res' "${ref}/ieddtab_`case'_mat.csv"
end

* 1. Defaults with the automatic note, three outcomes (income has missing values)
run_case basic, cmd(ieddtab income consumption has_phone, time(round) treatment(tmt))

* 2. Covariates with missing values, robust errors, standard deviations,
*    variable labels as row titles and custom star levels
run_case robust_cov, cmd(ieddtab income consumption, time(round) treatment(tmt) covariates(hhsize i.district) vce(robust) errortype(sd) rowlabtype(varlab) starlevels(.05 .01 .001))

* 3. Clustered errors, manual row titles and one row of observations
run_case cluster_onerow, cmd(ieddtab consumption has_phone, time(round) treatment(tmt) vce(cluster village) onerow rowlabtext("consumption Consumption (USD) @@ has_phone Has a phone & more"))

* 4. Clustered errors with missing cluster values, all rows of N
run_case cluster, cmd(ieddtab income consumption, time(round) treatment(tmt) vce(cluster village_m) covariates(hhsize))

* 5. Analytic weights, robust errors, comma format
run_case aweight, cmd(ieddtab income consumption [aw=wt], time(round) treatment(tmt) vce(robust) format(%12.3fc))

* 6. Probability weights with clustered errors
run_case pweight, cmd(ieddtab income consumption has_phone [pw=wt], time(round) treatment(tmt) vce(cluster village) errortype(sd))

* 7. Frequency weights
run_case fweight, cmd(ieddtab income consumption [fw=wt], time(round) treatment(tmt))

* 8. Importance weights
run_case iweight, cmd(ieddtab income consumption [iw=iwt], time(round) treatment(tmt) covariates(hhsize))

* 9. Hidden errors, one row, no stars, no column numbers, stand-alone
*    document, caption, label, note width, row spacing, added note and an
*    if-condition
run_case errhide_doc, cmd(ieddtab consumption has_phone if district <= 4, time(round) treatment(tmt) errortype(errhide) onerow stardrop nonumbers texdocument texcaption("DiD 50% sample_A") texlabel(tab:did) texnotewidth(1.2) texvspace(2ex) addnotes("Districts 1 to 4 only."))

* 10. Hidden errors without onerow, clusters, upper-case error type
run_case errhide, cmd(ieddtab income consumption, time(round) treatment(tmt) errortype(ERRHIDE) vce(cluster village))

* 11. No notes. Without savetex() this works; with savetex() ietoolkit 7.5
*     stops with "option note() required" (r(198)), because the empty note
*     is passed to an option of the LaTeX writer that is required.
ie_load_dd
log using "${ref}/ieddtab_nonotes_window.txt", text replace name(win)
ieddtab consumption, time(round) treatment(tmt) nonotes
matrix nonotes_res = r(ieddtabResults)
log close win
ie_keeptable "${ref}/ieddtab_nonotes_window.txt"
ie_mat2csv nonotes_res "${ref}/ieddtab_nonotes_mat.csv"
capture ieddtab consumption, time(round) treatment(tmt) nonotes savetex("${ref}/ieddtab_nonotes.tex") replace
assert _rc == 198
capture confirm file "${ref}/ieddtab_nonotes.tex"
assert _rc == 601

* 12. Variable labels when one outcome has no label, exponential format,
*     added note together with nonotes
run_case varlab_nolab, cmd(ieddtab income cons_k has_phone, time(round) treatment(tmt) rowlabtype(varlab) format(%9.3e) nonotes addnotes("Only a manual note."))

* 13. Manual row title for some outcomes, the rest variable names
run_case rowlabtext, cmd(ieddtab income cons_k has_phone, time(round) treatment(tmt) rowlabtext("has_phone Phone_owner @@ income Income 100%") format(%9.4f) starlevels(.2 .1 .05) vce(robust) errortype(sd))

* 14. Input errors. The R tests check that ieddtab() stops in the same cases.
capture program drop expect_rc
program define expect_rc
  gettoken rc 0 : 0
  gettoken colon 0 : 0
  capture `0'
  di as text `"`0' -> r("' _rc ")"
  assert _rc == `rc'
end
ie_load_dd
expect_rc 480 : ieddtab income, time(round) treatment(treatment)
expect_rc 480 : ieddtab income if hhid <= 1, time(round) treatment(tmt)
expect_rc 480 : ieddtab income consumption, time(round) treatment(tmt) onerow
expect_rc 198 : ieddtab income round, time(round) treatment(tmt)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) vce(r)
expect_rc 111 : ieddtab income, time(round) treatment(tmt) vce(cluster nosuchvar)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) errortype(var)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) rowlabtype(label)
expect_rc 111 : ieddtab income, time(round) treatment(tmt) rowlabtext(consumption Cons)
expect_rc 124 : ieddtab income, time(round) treatment(tmt) starlevels(.1 .1 .01)
expect_rc 120 : ieddtab income, time(round) treatment(tmt) format(%9.2s)
expect_rc 120 : ieddtab income, time(round) treatment(tmt) format(%td)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) savetex(../stata/ieddtab_err.pdf)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) savetex(../stata/ieddtab_err.tex) texvspace(3xx)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) savetex(../stata/ieddtab_err.tex) texvspace(aex)
expect_rc 198 : ieddtab income, time(round) treatment(tmt) savetex(../stata/ieddtab_err.tex) texnotewidth(-1)
capture confirm file "../stata/ieddtab_err.tex"
assert _rc == 601
* An existing file is not overwritten without replace (copy returns r(602))
expect_rc 602 : ieddtab income, time(round) treatment(tmt) savetex("${ref}/ieddtab_basic.tex")
