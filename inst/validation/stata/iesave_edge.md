This report was created by the Stata command iesave (version 7.5). Read more about this command and the purpose of this report on https://dimewiki.worldbank.org/iesave

- **Number of observations:** 600
- **Number of variables:** 27
- **ID variable(s):** hhid district
- **.dta version used:** 14
- **Data signature:** 600:27(90456):2554058167:1272303682
- **Last saved by:** User info withheld, see option userinfo in command iesave.
- **Last saved at:** 21:07:58 28 Dec 2026

## Variable type: String

| Name | Label | Type | Complete obs | Number of levels |
|---|---|---|---|---|
| district_name | "District name" | str6 | 600 | 6 |
| emptystr | "" | str1 | 0 | 0 |
| note | "" | str6 | 400 | 4 |

## Variable type: Continuous

| Name | Label | Type | Complete obs | Mean | Std Dev | p0 | p25 | p50 | p75 | p100 |
|---|---|---|---|---|---|---|---|---|---|---|
| age | "Respondent age (years)" | byte | 588 | 40.49 | 11.9 | 18 | 32 | 40 | 49 | 81 |
| allmiss | "" | byte | 0 | . | . | . | . | . | . | . |
| big | "Big number, scaled" | long | 600 | 300500 | 173349 | 1000 | 150500 | 300500 | 450500 | 600000 |
| consumption | "Monthly consumption (USD)" | double | 600 | 2559 | 1709 | 444.5 | 1419 | 2053 | 3219 | 12705 |
| district | "District (stratum)" | byte | 600 | 3.5 | 1.709 | 1 | 2 | 3.5 | 5 | 6 |
| edge_byte | "" | byte | 600 | -.045 | 6.604 | -127 | 0 | 0 | 0 | 100 |
| edge_int | "" | int | 600 | .1683 | 4.123 | 0 | 0 | 0 | 0 | 101 |
| edge_neg | "" | int | 600 | -.2133 | 5.226 | -128 | 0 | 0 | 0 | 0 |
| educ_years | "Years of education" | byte | 600 | 7.173 | 3.513 | 0 | 5 | 7 | 10 | 18 |
| female | "Respondent is female" | byte | 600 | .445 | .4974 | 0 | 0 | 0 | 1 | 1 |
| half | "" | double | 600 | 150.3 | 86.67 | .5 | 75.25 | 150.3 | 225.3 | 300 |
| has_phone | "Owns a mobile phone" | byte | 600 | .5933 | .4916 | 0 | 0 | 1 | 1 | 1 |
| hh_size | "Household size" | byte | 600 | 4.588 | 2.006 | 1 | 3 | 4 | 6 | 11 |
| hhid | "Household ID" | int | 600 | 300.5 | 173.3 | 1 | 150.5 | 300.5 | 450.5 | 600 |
| income | "Monthly income (USD)" | double | 582 | 3739 | 2841 | 341.1 | 1795 | 2909 | 4797 | 20749 |
| land_ha | "Land owned (ha)" | double | 591 | 1.341 | .9452 | .03 | .66 | 1.12 | 1.79 | 6.76 |
| sample_wt | "Sampling weight" | double | 600 | 1.776 | .7189 | .502 | 1.159 | 1.796 | 2.385 | 2.996 |
| score | "" | byte | 600 | -.01667 | 29.18 | -50 | -25 | 0 | 25 | 50 |
| village | "Village ID (cluster)" | byte | 600 | 30.5 | 17.33 | 1 | 15.5 | 30.5 | 45.5 | 60 |

## Variable type: Date or date-time

| Name | Label | Format | Complete obs | Unique values | Mean | Std Dev | Min | Median | Max |
|---|---|---|---|---|---|---|---|---|---|
| interview_time | "" | %tc | 600 | 600 | 20jan2024 02:45:00 | 9.36e+08 | 01jan2024 09:30:00 | 20jan2024 02:45:00 | 07feb2024 20:00:00 |
| survey_date | "" | %td | 600 | 120 | 29feb2024 | 34.67 | 01jan2024 | 29feb2024 | 29apr2024 |

## Variable type: Categorical

| Name | Label | Value label | Complete obs | Number of levels | Number of unlabeled levels | Top count |
|---|---|---|---|---|---|---|
| region | "Region" | reg | 588 | 7 | 1 | North:84 South:84 East:84 :84 :84 |
| tmt | "Any treatment" | tmt | 600 | 2 | 0 | Treatment:360 Control:240 |
| treatment | "Treatment arm" | arms | 600 | 3 | 0 | Control:240 Treatment A:180 Treatment B:180 |

