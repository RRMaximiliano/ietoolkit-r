* Reference outputs for iekdensity. For each case this writes
*   ../stata/iekdensity_<case>_dens.csv    the density of each group, computed
*        with twoway__kdensity_gen, the program twoway kdensity runs when
*        iekdensity draws the graph (300 points from the minimum to the
*        maximum unless n() is given), and the bandwidth
*   ../stata/iekdensity_<case>_stats.csv   summarize, detail of each group
*   ../stata/iekdensity_<case>_effect.csv  the treatment-effect regression
*        iekdensity leaves in e() (coefficient, standard error, p-value)
*   ../stata/iekdensity_<case>_note.txt    the lines of the graph note
*   ../stata/iekdensity_<case>.png         the graph
* The R tests in tests/testthat/test-iekdensity.R run the same cases.

do _helpers.do

capture program drop kd_ref
program define kd_ref
  syntax varname [aw fw] [if] , by(varname) case(string) [kopts(string) n(integer 300)]
  preserve
  if `"`if'"' != "" keep `if'
  drop if missing(`by')
  tempname fh fs
  file open `fh' using "${ref}/iekdensity_`case'_dens.csv", write text replace
  file write `fh' "group,x,density,bwidth" _n
  file open `fs' using "${ref}/iekdensity_`case'_stats.csv", write text replace
  local stats mean min max p1 p5 p10 p25 p50 p75 p90 p95 p99
  local head : subinstr local stats " " ",", all
  file write `fs' "group,N,`head'" _n
  levelsof `by', local(levels)
  foreach g of local levels {
    twoway__kdensity_gen `varlist' [`weight'`exp'] if `by' == `g', ///
      range(`varlist') n(`n') `kopts' generate(kd_d kd_x)
    local bw = r(width)
    forvalues i = 1/`n' {
      file write `fh' "`g'," (trim(strofreal(kd_x[`i'], "%24.17g"))) "," ///
        (trim(strofreal(kd_d[`i'], "%24.17g"))) "," (trim(strofreal(`bw', "%24.17g"))) _n
    }
    drop kd_d kd_x
    quietly sum `varlist' if `by' == `g', detail
    file write `fs' "`g',`r(N)'"
    foreach s of local stats {
      file write `fs' "," (trim(strofreal(r(`s'), "%24.17g")))
    }
    file write `fs' _n
  }
  file close `fh'
  file close `fs'
  restore
end

* Coefficients of the regression iekdensity ran, and the graph note
capture program drop effect_ref
program define effect_ref
  args case
  tempname fh B V
  matrix `B' = e(b)
  matrix `V' = e(V)
  local names : colnames `B'
  file open `fh' using "${ref}/iekdensity_`case'_effect.csv", write text replace
  file write `fh' "term,b,se,p,N,df_r" _n
  local j = 0
  foreach c of local names {
    local ++j
    scalar b = `B'[1, `j']
    scalar se = sqrt(`V'[`j', `j'])
    scalar p = 2 * ttail(e(df_r), abs(b / se))
    file write `fh' "`c'," (trim(strofreal(b, "%24.17g"))) "," ///
      (trim(strofreal(se, "%24.17g"))) "," (trim(strofreal(p, "%24.17g"))) "," ///
      (trim(strofreal(e(N), "%24.17g"))) "," (trim(strofreal(e(df_r), "%24.17g"))) _n
  }
  file close `fh'
  file open `fh' using "${ref}/iekdensity_`case'_note.txt", write text replace
  forvalues i = 1/20 {
    local line `"`.Graph.note.text[`i']'"'
    if `"`line'"' != "" file write `fh' `"`line'"' _n
  }
  file close `fh'
end

* 1. Binary treatment, defaults
ie_load sample
iekdensity consumption, by(tmt)
graph export "${ref}/iekdensity_binary.png", width(800) replace
kd_ref consumption, by(tmt) case(binary)

* 2. Three arms with the mean of each arm
ie_load sample
iekdensity consumption, by(treatment) stat(mean)
graph export "${ref}/iekdensity_multi_mean.png", width(800) replace
kd_ref consumption, by(treatment) case(multi_mean)

* 3. Binary treatment, median lines, effect with fixed effects and clustered errors
ie_load sample
iekdensity consumption, by(tmt) stat(p50) effect absorb(district) ///
  regressionoptions(vce(cluster village))
graph export "${ref}/iekdensity_binary_effect.png", width(800) replace
effect_ref binary_effect
kd_ref consumption, by(tmt) case(binary_effect)

* 4. Three arms, median lines, effects against control with fixed effects
*    and clustered errors
ie_load sample
iekdensity consumption, by(treatment) stat(p50) effect control(0) ///
  absorb(district) regressionoptions(cluster(village))
graph export "${ref}/iekdensity_multi_effect.png", width(800) replace
effect_ref multi_effect
kd_ref consumption, by(treatment) case(multi_effect)

* 5. Analytic weights, an if-condition, a Gaussian kernel on 100 points,
*    robust errors, a custom format, colors and line style
ie_load sample
iekdensity income [aw = sample_wt] if district <= 4, by(tmt) stat(mean) ///
  statstyle(lpattern(solid) lwidth(thick)) color(eltblue edkblue) effect ///
  effectformat(%9.2f) regressionoptions(robust) kdensityoptions(kernel(gaussian) n(100))
graph export "${ref}/iekdensity_weights.png", width(800) replace
effect_ref weights
kd_ref income [aw = sample_wt] if district <= 4, by(tmt) case(weights) ///
  kopts(kernel(gaussian)) n(100)
