* Reference outputs for iebaltab. Each case writes the result matrices
* (rmat, fmat) and the CSV and LaTeX tables to ../stata/iebaltab_<case>.*
* The R tests in tests/testthat/test-iebaltab.R run the same cases.

do _helpers.do

capture program drop run_case
program define run_case
  syntax anything(name=case) , cmd(string asis)
  ie_load sample
  if strpos(`"`cmd'"', "STR_TEST") {
    local cmd : subinstr local cmd "STR_TEST" ""
  }
  `cmd' savecsv("${ref}/iebaltab_`case'.csv") savetex("${ref}/iebaltab_`case'.tex") replace
  ie_mat2csv r(iebtab_rmat) "${ref}/iebaltab_`case'_rmat.csv"
  ie_mat2csv r(iebtab_fmat) "${ref}/iebaltab_`case'_fmat.csv"
end

* 1. Default: all pairs, three arms
run_case basic, cmd(iebaltab age female educ_years income, groupvar(treatment) nonote)

* 2. Control group, total column, sd and p-values, both F-tests
run_case control, cmd(iebaltab age female educ_years income land_ha, groupvar(treatment) control(0) total stats(desc(sd) pair(p) f(p) feq(f)) ftest feqtest nonote)

* 3. Clustered errors, fixed effects and covariates
run_case cluster_fe, cmd(iebaltab age female educ_years income, groupvar(treatment) control(0) vce(cluster village) fixedeffect(district) covariates(hh_size) ftest feqtest nonote)

* 4. One row for N with clusters, custom order and labels
run_case onerow, cmd(iebaltab female educ_years hh_size has_phone, groupvar(treatment) order(2 0) onerow vce(cluster village) total ftest feqtest rowvarlabels grouplabels("0 Comparison @ 2 Arm B") totallabel(All households) nonote)

* 5. Robust errors with analytic weights, beta and normalized differences
run_case robust_aw, cmd(iebaltab age female income consumption [aw=sample_wt], groupvar(treatment) vce(robust) stats(desc(var) pair(nrmd)) ftest nonote)

* 6. Probability weights with clusters
run_case pweight, cmd(iebaltab age female income [pw=sample_wt], groupvar(tmt) vce(cluster village) stats(pair(beta)) feqtest ftest nonote)

* 7. Frequency weights
run_case fweight, cmd(iebaltab age female income [fw=hh_size], groupvar(treatment) control(0) stats(pair(t)) feqtest nonote)

* 8. Importance weights
run_case iweight, cmd(iebaltab age female income [iw=sample_wt], groupvar(treatment) stats(pair(se) desc(var)) nonote)

* 9. String group variable (encoded alphabetically), pair sd
run_case string_group, cmd(iebaltab age educ_years, groupvar(district_name) stats(pair(sd)) nonote)

* 10. Normalized beta with covariates, format, star levels and the default note
run_case format_note, cmd(iebaltab age female educ_years income, groupvar(tmt) covariates(hh_size) stats(pair(nrmb)) format(%12.4fc) starlevels(.05 .01 .001) rowlabels("age Age @ income Income (USD)") groupcodes)

* 11. No pair statistics
run_case pairnone, cmd(iebaltab age female, groupvar(treatment) stats(pair(none)) feqtest total nonote)

* 12. Edge cases: constant variable (.n), perfectly explained variable (.v)
ie_load sample
gen double constant = 1
gen double arm_copy = treatment
gen double pop_neg = 0
replace pop_neg = -income if inlist(treatment, 0, 1)
iebaltab income age constant arm_copy, groupvar(treatment) covariates(pop_neg) feqtest nonote ///
  savecsv("${ref}/iebaltab_edge.csv") savetex("${ref}/iebaltab_edge.tex") replace
ie_mat2csv r(iebtab_rmat) "${ref}/iebaltab_edge_rmat.csv"
ie_mat2csv r(iebtab_fmat) "${ref}/iebaltab_edge_fmat.csv"

* 13. F-test with an omitted balance variable (.o)
ie_load sample
gen double land0 = land_ha
replace land0 = 0 if inlist(treatment, 0, 1)
iebaltab age land0, groupvar(treatment) ftest nonote ///
  savecsv("${ref}/iebaltab_omitted.csv") savetex("${ref}/iebaltab_omitted.tex") replace
ie_mat2csv r(iebtab_rmat) "${ref}/iebaltab_omitted_rmat.csv"
ie_mat2csv r(iebtab_fmat) "${ref}/iebaltab_omitted_fmat.csv"

* 14. If-condition and stand-alone LaTeX document
ie_load sample
iebaltab age female income if district <= 4, groupvar(treatment) control(0) nonote ///
  addnote("Sample: districts 1 to 4.") texdocument texcaption("Balance 50% sample") ///
  texlabel(tab:balance) texcolwidth(4cm) texnotewidth(1.2) ///
  savecsv("${ref}/iebaltab_ifdoc.csv") savetex("${ref}/iebaltab_ifdoc.tex") replace
ie_mat2csv r(iebtab_rmat) "${ref}/iebaltab_ifdoc_rmat.csv"
ie_mat2csv r(iebtab_fmat) "${ref}/iebaltab_ifdoc_fmat.csv"

* 15. Excel export
ie_load sample
iebaltab age female income, groupvar(treatment) control(0) total nonote ///
  savexlsx("${ref}/iebaltab_excel.xlsx") replace

* 16. browse: the table replaces the data in memory (all string variables v1, v2, ...)
ie_load sample
iebaltab age female educ_years income, groupvar(treatment) control(0) total ///
  vce(cluster village) feqtest browse
describe, replace clear
keep name type
export delimited using "${ref}/iebaltab_browse_vars.csv", replace quote
ie_load sample
iebaltab age female educ_years income, groupvar(treatment) control(0) total ///
  vce(cluster village) feqtest browse
export delimited using "${ref}/iebaltab_browse.csv", replace quote
