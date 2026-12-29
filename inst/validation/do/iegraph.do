* Reference outputs for iegraph. Each case runs a regression, writes the
* values iegraph computes at full precision (../stata/iegraph_<case>_est.csv),
* the data set iegraph prepares to draw the graph (norestore;
* ../stata/iegraph_<case>_data.csv) and the graph (../stata/iegraph_<case>.png).
* The R tests in tests/testthat/test-iegraph.R run the same cases.

do _helpers.do

* Values iegraph computes, following the code of iegraph.ado: control mean,
* coefficient, standard error, test p-value, t critical value and
* confidence bounds. Must run right after the regression.
capture program drop est_out
program define est_out
  syntax varlist , file(string) [confintval(real 0.95)]
  tempvar anyTMT control
  tempname fh
  egen `anyTMT' = rowmax(`varlist') if e(sample)
  gen `control' = (`anyTMT' == 0) if !missing(`anyTMT')
  quietly sum `e(depvar)' if `control' == 1
  scalar ctl_N = r(N)
  scalar ctl_mean = r(mean)
  scalar ctl_sd = r(sd)
  scalar tstat = invt(e(df_r), `confintval' + (1 - `confintval') / 2)
  scalar df_r = e(df_r)
  file open `fh' using "`file'", write text replace
  file write `fh' "var,coeff,se,pvalue,mean,conf_int_min,conf_int_max,obs,ctl_mean,ctl_sd,ctl_N,df,tstat" _n
  foreach v of local varlist {
    quietly test `v'
    scalar pvalue = r(p)
    quietly count if `v' == 1 & e(sample)
    scalar obs = r(N)
    scalar coeff = _b[`v']
    scalar se = _se[`v']
    scalar tmt_mean = ctl_mean + coeff
    scalar ci_min = coeff - tstat * se + ctl_mean
    scalar ci_max = coeff + tstat * se + ctl_mean
    local row "`v'"
    foreach x in coeff se pvalue tmt_mean ci_min ci_max obs ctl_mean ctl_sd ctl_N df_r tstat {
      local row "`row',`=trim(strofreal(scalar(`x'), "%24.17g"))'"
    }
    file write `fh' "`row'" _n
  }
  file close `fh'
end

* Write the data set left in memory by iegraph, norestore
capture program drop data_out
program define data_out
  args file
  tempname fh
  file open `fh' using "`file'", write text replace
  ds
  local vars `r(varlist)'
  local head : subinstr local vars " " ",", all
  file write `fh' "`head'" _n
  forvalues i = 1/`=_N' {
    local row ""
    foreach v of local vars {
      capture confirm string variable `v'
      if !_rc local x `""`=`v'[`i']'""'
      else local x = trim(strofreal(`v'[`i'], "%24.17g"))
      local row `"`row',`x'"'
    }
    local row = substr(`"`row'"', 2, .)
    file write `fh' `"`row'"' _n
  }
  file close `fh'
end

* 1. Model 1: two treatment dummies, covariates, clustered errors
ie_load sample
gen double tmt_a = treatment == 1
gen double tmt_b = treatment == 2
reg income tmt_a tmt_b age educ_years, vce(cluster village)
est_out tmt_a tmt_b, file("${ref}/iegraph_model1_est.csv")
iegraph tmt_a tmt_b, basictitle("Treatment effect on income") norestore
data_out "${ref}/iegraph_model1_data.csv"
graph export "${ref}/iegraph_model1.png", width(800) replace

* 2. Model 1 with OLS errors, a 90% interval, bar labels, variable labels and yzero
ie_load sample
gen double tmt_a = treatment == 1
gen double tmt_b = treatment == 2
label variable tmt_a "Treatment A"
label variable tmt_b "Treatment B"
reg consumption tmt_a tmt_b hh_size
est_out tmt_a tmt_b, file("${ref}/iegraph_confint_est.csv") confintval(.9)
iegraph tmt_a tmt_b, confintval(.9) barlabel varlabels yzero ///
  basictitle("Consumption, 90% confidence intervals") norestore
data_out "${ref}/iegraph_confint_data.csv"
graph export "${ref}/iegraph_confint.png", width(800) replace

* 3. Model 2: difference-in-differences on the panel, clustered errors, grayscale
ie_load panel
gen double post = round
gen double treat = tmt
gen double post_treat = round * tmt
reg income post treat post_treat, vce(cluster village)
est_out post treat post_treat, file("${ref}/iegraph_did_est.csv")
iegraph post treat post_treat, grayscale ///
  basictitle("Treatment effect on income (diff-in-diff)") norestore
data_out "${ref}/iegraph_did_data.csv"
graph export "${ref}/iegraph_did.png", width(800) replace

* 4. Fixed effects, one arm without a confidence interval, custom colors and labels
ie_load sample
gen double tmt_a = treatment == 1
gen double tmt_b = treatment == 2
reg has_phone tmt_a tmt_b i.district, vce(robust)
est_out tmt_a tmt_b, file("${ref}/iegraph_options_est.csv")
iegraph tmt_a tmt_b, confbarsnone(tmt_b) barlabel barlabelformat(%9.3f) ///
  mlabposition(6) mlabcolor(white) barcolors("navy maroon eltblue") norestore
data_out "${ref}/iegraph_options_data.csv"
graph export "${ref}/iegraph_options.png", width(800) replace
