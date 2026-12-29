* Reference outputs for iematch. Each case writes the household ID and the
* variables iematch adds (result code, match ID, difference, count) with full
* precision to ../stata/iematch_<case>.csv, and the printed result table to
* ../stata/iematch_<case>_table.csv.
* The R tests in tests/testthat/test-iematch.R run the same cases.

do _helpers.do

* Matching scores, computed in the same order of operations as in R
capture program drop ie_scores
program define ie_scores
  gen double score     = consumption/1000 + educ_years/100 + hh_size/7
  gen double score_inc = income/1000 + educ_years/100 + hh_size/7
end

* Export the result of one case. res, id and diff (and count) are the names
* of the variables that iematch created.
capture program drop ie_export
program define ie_export
  syntax anything(name=spec) , res(name) id(name) diff(name) [count(name)]
  gettoken case grpvar : spec
  local grpvar = trim("`grpvar'")
  preserve
  gen str4 result_code = string(`res')
  keep hhid result_code `id' `diff' `count'
  order hhid result_code `id' `diff' `count'
  rename (`id' `diff') (match_id match_diff)
  if "`count'" != "" rename `count' match_count
  capture confirm numeric variable match_id
  if _rc == 0 format match_id %24.17g
  format match_diff %24.17g
  export delimited using "${ref}/iematch_`case'.csv", replace datafmt
  restore
  * The result table: base, target and missing-group counts per result code
  preserve
  gen str4 result_code = string(`res')
  gen byte group = cond(missing(`grpvar'), 2, `grpvar')
  contract result_code group, freq(n)
  export delimited using "${ref}/iematch_`case'_table.csv", replace
  restore
end

* 1. One-to-one, Treatment A (base) to Control (target), with an ID variable
ie_load sample
ie_scores
iematch if treatment != 2, grpdummy(tmt) matchvar(score) idvar(hhid)
ie_export one2one tmt, res(_matchResult) id(_matchID) diff(_matchDiff)

* 2. One-to-one without idvar: the match ID is the row number in the sample
ie_load sample
ie_scores
iematch if treatment != 1, grpdummy(tmt) matchvar(score)
ie_export default_id tmt, res(_matchResult) id(_matchID) diff(_matchDiff)

* 3. One-to-one with maxdiff and custom variable names
ie_load sample
ie_scores
iematch if treatment != 2, grpdummy(tmt) matchvar(score) idvar(hhid) maxdiff(0.02) ///
  matchidname(pair_id) matchdiffname(pair_diff) matchresultname(match_res)
ie_export maxdiff tmt, res(match_res) id(pair_id) diff(pair_diff)

* 4. Missing values in matchvar and grpdummy, and an if condition
ie_load sample
ie_scores
gen double grp = tmt if treatment != 2
iematch if district != 6, grpdummy(grp) matchvar(score_inc) idvar(hhid)
ie_export missing grp, res(_matchResult) id(_matchID) diff(_matchDiff)

* 5. Many-to-one, no limit on the number of matches
ie_load sample
ie_scores
iematch, grpdummy(tmt) matchvar(score) idvar(hhid) m1
ie_export m1 tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)

* 6. Many-to-one with maxdiff and a custom count name
ie_load sample
ie_scores
iematch, grpdummy(tmt) matchvar(score) idvar(hhid) m1 maxdiff(0.01) matchcountname(n_group)
ie_export m1_maxdiff tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(n_group)

* 7. Many-to-one with at most one base per target: target observations run out (.t)
ie_load sample
ie_scores
iematch, grpdummy(tmt) matchvar(score) idvar(hhid) m1 maxmatch(1)
ie_export maxmatch1 tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)

* 8. Many-to-one with at most two bases per target and maxdiff (.d)
ie_load sample
ie_scores
iematch, grpdummy(tmt) matchvar(score) idvar(hhid) m1 maxmatch(2) maxdiff(0.05)
ie_export maxmatch2 tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)

* 9. String ID variable, and replace with existing output variables
ie_load sample
ie_scores
gen str4 hid = "H" + string(hhid, "%03.0f")
gen _matchResult = 99
gen _matchDiff = 99
iematch if treatment != 1, grpdummy(tmt) matchvar(score) idvar(hid) replace
ie_export string_id tmt, res(_matchResult) id(_matchID) diff(_matchDiff)

* 10. Ties between a base and a target observation (allowed without seedok)
ie_load sample
iematch if treatment != 2 & hhid != 301, grpdummy(tmt) matchvar(consumption) idvar(hhid)
ie_export ties tmt, res(_matchResult) id(_matchID) diff(_matchDiff)

* 11. Many-to-one with duplicated values among the base observations (seedok)
ie_load sample
set seed 20240611
iematch, grpdummy(tmt) matchvar(income) idvar(hhid) m1 seedok
ie_export seedok_m1 tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)

* 12. One-to-one with duplicated values among the base observations (seedok).
*     Which of two tied base observations gets a target depends on the draw.
ie_load sample
set seed 20240611
iematch if treatment != 2, grpdummy(tmt) matchvar(income) idvar(hhid) seedok
ie_export seedok_1to1 tmt, res(_matchResult) id(_matchID) diff(_matchDiff)

* 13. Stata's factory storage type (set type float)
ie_load sample
set type float
iematch if treatment != 2 & hhid != 301, grpdummy(tmt) matchvar(consumption) idvar(hhid) maxdiff(25)
ie_export float tmt, res(_matchResult) id(_matchID) diff(_matchDiff)
set type float
iematch if treatment != 2 & hhid != 301, grpdummy(tmt) matchvar(consumption) idvar(hhid) ///
  m1 maxmatch(2) replace
ie_export float_m1 tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)
set type double

* 14. Edge cases: many-to-one without base or without target observations
ie_load sample
ie_scores
iematch if tmt == 0, grpdummy(tmt) matchvar(score) idvar(hhid) m1 maxmatch(2)
ie_export nobase tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)
ie_load sample
ie_scores
iematch if tmt == 1, grpdummy(tmt) matchvar(score) idvar(hhid) m1
ie_export notarget tmt, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)

* 15. Exactly equidistant candidates: Stata prefers the higher value
clear
input hhid grp x
   1 1  2
   2 1  6
   3 1 10
   4 1 11
   5 0  1
   6 0  3
   7 0  5
   8 0  7
   9 0  9
  10 0 12
  11 0 14
  12 1 16
end
tempfile equi
save `equi'
use `equi', clear
iematch, grpdummy(grp) matchvar(x) idvar(hhid)
ie_export equi_1to1 grp, res(_matchResult) id(_matchID) diff(_matchDiff)
use `equi', clear
iematch, grpdummy(grp) matchvar(x) idvar(hhid) m1
ie_export equi_m1 grp, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)
use `equi', clear
iematch, grpdummy(grp) matchvar(x) idvar(hhid) m1 maxmatch(1) maxdiff(1)
ie_export equi_maxmatch grp, res(_matchResult) id(_matchID) diff(_matchDiff) count(_matchCount)
