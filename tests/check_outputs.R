# ============================================================================
# tests/check_outputs.R — sanity checks for reproduced outputs
# Run from the repository root:   Rscript tests/check_outputs.R
# Exits non-zero if any check fails.
# ============================================================================

options(width = 150)
n_pass <- 0L; n_fail <- 0L

check <- function(desc, expr) {
  ok <- tryCatch(isTRUE(expr), error = function(e) FALSE, warning = function(w) FALSE)
  if (ok) { n_pass <<- n_pass + 1L; cat(sprintf("PASS  %s\n", desc)) }
  else    { n_fail <<- n_fail + 1L; cat(sprintf("FAIL  %s\n", desc)) }
}
near <- function(a, b, tol = 1e-6) abs(a - b) <= tol

tdir <- file.path("outputs", "tables"); fdir <- file.path("outputs", "figures"); ddir <- "data"

## ---- 1. Files exist ---------------------------------------------------------
need_data <- c("worked_example_life_table.csv", "worked_example_yll_by_age.csv",
               "hale_country_year.csv", "air_pollution_dalys_2023.csv")
need_tab  <- c("worked_example_age_profile.csv", "worked_example_scenarios.csv",
               "hale_world_trend.csv", "hale_china_trend.csv", "hale_china_by_sex.csv",
               "hale_country_ranking_2023.csv", "hale_gap_by_le_quintile.csv",
               "hale_sex_comparison_2023.csv", "air_pollution_global_region.csv",
               "air_pollution_top20_2023.csv", "air_pollution_sex_selected.csv",
               "air_pollution_headline.csv")
need_fig  <- c("fig1_worked_example_age_profile.png", "fig2_age_weighting_yll_by_age.png",
               "fig3_china_le_hale_gap_trend.png", "fig4_le_vs_disability_gap.png",
               "fig5_largest_disability_gap_2023.png", "fig6_air_pollution_dalys_2023.png")

check("All data files present",  all(file.exists(file.path(ddir, need_data))))
check("All table files present", all(file.exists(file.path(tdir, need_tab))))
check("All figure files present and non-trivial",
      all(file.exists(file.path(fdir, need_fig))) &&
        all(file.info(file.path(fdir, need_fig))$size > 40000))

## ---- 2. Worked example ------------------------------------------------------
lt   <- read.csv(file.path(ddir, "worked_example_life_table.csv"))
prof <- read.csv(file.path(tdir, "worked_example_age_profile.csv"))
sc   <- read.csv(file.path(tdir, "worked_example_scenarios.csv"))
wd   <- read.csv(file.path(ddir, "worked_example_yll_by_age.csv"))

check("Life table has 19 age groups", nrow(lt) == 19)
check("Cohort deaths sum to 100,000 (population conservation)",
      abs(sum(lt$dx_cohort) - 100000) < 0.01)
check("Cohort person-years sum equals sum(nLx_cohort)",
      abs(sum(lt$nLx_cohort) - sum(prof$nLx_cohort)) < 1e-3)
check("Life expectancy positive and strictly decreasing with age",
      all(lt$ex > 0) && all(diff(lt$ex) < 0))
check("Life expectancy at birth ~ 77.0 years", near(lt$ex[1], 76.996, 0.01))
check("All nLx, Tx, dx_cohort non-negative", all(lt$nLx >= 0) && all(lt$Tx >= 0) && all(lt$dx_cohort >= 0))
check("YLL and YLD non-negative in age profile", all(prof$yll >= 0) && all(prof$yld >= 0))
check("Age-profile DALY = YLL + YLD", all(abs(prof$daly - (prof$yll + prof$yld)) < 1e-6))
check("Total YLL = 1,717,146 (+/- 1)", near(sum(prof$yll), 1717145.54, 1))
check("Total YLD = 163,359 (+/- 1)",   near(sum(prof$yld), 163359.02, 1))
check("YLL share of DALY = 91.3%", near(100 * sum(prof$yll) / sum(prof$daly), 91.31, 0.05))
check("Scenario 1 (reference) YLL = 1,717,146", near(sc$yll[1], 1717145.54, 1) && sc$yll_change_pct[1] == 0)
check("3% discounting reduces YLL by 26.49%", near(sc$yll_change_pct[2], -26.4876, 0.01))
check("Age weighting only reduces YLL by 38.49%", near(sc$yll_change_pct[3], -38.4851, 0.01))
check("Both reduce YLL by 55.77%", near(sc$yll_change_pct[4], -55.7686, 0.01))
check("Scenario YLL ordering is monotone decreasing", all(diff(sc$yll) < 0))
check("YLD unchanged across scenarios (disability years not re-discounted here)",
      all(abs(sc$yld - sc$yld[1]) < 1e-6))
check("Per-death YLL table: 88 ages, no NA", nrow(wd) == 88 && !anyNA(wd))
check("Per-death YLL (no discounting) decreases with age", all(diff(wd$no_discount_no_aw) < 0))
check("Age-weighted YLL peaks in early childhood (<=10 y) and combined scheme in late childhood (5-20 y)",
      wd$age[which.max(wd$age_weighted)] <= 10 && wd$age[which.max(wd$discount_and_aw)] >= 5 &&
        wd$age[which.max(wd$discount_and_aw)] <= 20)

## ---- 3. HALE panel and China trend -----------------------------------------
hale <- read.csv(file.path(ddir, "hale_country_year.csv"))
wld  <- read.csv(file.path(tdir, "hale_world_trend.csv"))
chn  <- read.csv(file.path(tdir, "hale_china_trend.csv"))
cbs  <- read.csv(file.path(tdir, "hale_china_by_sex.csv"))
rank <- read.csv(file.path(tdir, "hale_country_ranking_2023.csv"))
qnt  <- read.csv(file.path(tdir, "hale_gap_by_le_quintile.csv"))
scmp <- read.csv(file.path(tdir, "hale_sex_comparison_2023.csv"))

check("HALE panel has 13,320 rows (185 countries x 24 years x 3 sexes)", nrow(hale) == 13320)
check("HALE panel has 185 countries, years 2000-2023, 3 sex categories",
      length(unique(hale$iso3)) == 185 && all(2000:2023 %in% hale$year) && length(unique(hale$sex)) == 3)
check("HALE panel: 0 < HALE < LE for all rows", all(hale$hale > 0 & hale$hale < hale$le))
check("HALE panel: gap equals LE - HALE", all(abs(hale$gap - (hale$le - hale$hale)) < 1e-8))
check("World 2023: LE 73.3, HALE 62.8, gap 10.5",
      near(wld$le[nrow(wld)], 73.3, 0.05) && near(wld$hale[nrow(wld)], 62.8, 0.05) && near(wld$gap[nrow(wld)], 10.5, 0.05))
check("China 2023: LE 77.9, HALE 68.0, gap 9.9",
      near(chn$le[nrow(chn)], 77.9, 0.05) && near(chn$hale[nrow(chn)], 68.0, 0.05) && near(chn$gap[nrow(chn)], 9.9, 0.05))
check("China 2000: LE 72.1, HALE 63.2, gap 8.9",
      near(chn$le[1], 72.1, 0.05) && near(chn$hale[1], 63.2, 0.05) && near(chn$gap[1], 8.9, 0.05))
check("China 2023 by sex: female LE 81.1 / HALE 69.9, male LE 75.0 / HALE 66.2",
      near(cbs$le_2023[cbs$sex == "Female"], 81.1, 0.05) && near(cbs$hale_2023[cbs$sex == "Female"], 69.9, 0.05) &&
        near(cbs$le_2023[cbs$sex == "Male"], 75.0, 0.05) && near(cbs$hale_2023[cbs$sex == "Male"], 66.2, 0.05))
check("China female gap grew 10.0 -> 11.2; male 8.1 -> 8.8",
      near(cbs$gap_2000[cbs$sex == "Female"], 10.0, 0.05) && near(cbs$gap_2023[cbs$sex == "Female"], 11.2, 0.05) &&
        near(cbs$gap_2000[cbs$sex == "Male"], 8.1, 0.05) && near(cbs$gap_2023[cbs$sex == "Male"], 8.8, 0.05))
check("Country ranking 2023 has 185 countries", nrow(rank) == 185 && !anyNA(rank$gap))
check("Largest gap: United States 13.9; smallest: Somalia 7.0",
      rank$iso3[1] == "USA" && near(rank$gap[1], 13.9, 0.05) && near(min(rank$gap), 7.0, 0.05))
check("China gap rank is 108 of 185", rank$gap_rank[rank$iso3 == "CHN"] == 108)
check("Gap quintile means rise monotonically 8.67 -> 12.17",
      all(diff(qnt$mean_gap) > 0) && near(qnt$mean_gap[1], 8.67, 0.02) && near(qnt$mean_gap[5], 12.17, 0.02))
check("Healthy share lower in the top LE quintile than the bottom (86.19% -> 85.16%) and falls from Q2 to Q5",
      near(qnt$mean_healthy_share_pct[1], 86.19, 0.02) && near(qnt$mean_healthy_share_pct[5], 85.16, 0.02) &&
        qnt$mean_healthy_share_pct[5] < qnt$mean_healthy_share_pct[1] &&
        all(diff(qnt$mean_healthy_share_pct[2:5]) < 0))
check("Country-level cor(LE, gap) = 0.87", near(cor(rank$le, rank$gap), 0.869, 0.005))
check("Sex comparison: world gap female 12.0 > male 9.1; China gap female 11.2 > male 8.8",
      near(scmp$world_gap[scmp$sex == "Female"], 12.0, 0.05) && near(scmp$world_gap[scmp$sex == "Male"], 9.1, 0.05) &&
        scmp$china_gap[scmp$sex == "Female"] > scmp$china_gap[scmp$sex == "Male"])

## ---- 4. Ambient air pollution DALYs ----------------------------------------
air  <- read.csv(file.path(ddir, "air_pollution_dalys_2023.csv"))
reg  <- read.csv(file.path(tdir, "air_pollution_global_region.csv"))
t20  <- read.csv(file.path(tdir, "air_pollution_top20_2023.csv"))
ssel <- read.csv(file.path(tdir, "air_pollution_sex_selected.csv"))

check("Air pollution country file: 555 rows (185 x 3 sexes)", nrow(air) == 555 && length(unique(air$iso3)) == 185)
check("All DALYs positive and point estimate inside [low, high]",
      all(air$dalys > 0) && all(air$low <= air$dalys) && all(air$dalys <= air$high))
check("Global 2023 attributable DALYs = 116,848,522", near(reg$dalys[reg$area_code == "GLOBAL" & reg$sex == "Both sexes"], 116848522, 1))
check("Global uncertainty interval 86,504,623 to 149,810,860",
      near(reg$low[reg$area_code == "GLOBAL" & reg$sex == "Both sexes"], 86504623, 1) &&
        near(reg$high[reg$area_code == "GLOBAL" & reg$sex == "Both sexes"], 149810860, 1))
gm <- reg$dalys[reg$area_code == "GLOBAL" & reg$sex == "Male"]
gf <- reg$dalys[reg$area_code == "GLOBAL" & reg$sex == "Female"]
check("Global male 69.05M, female 47.80M, ratio 1.44",
      near(gm, 69050785, 5) && near(gf, 47797738, 5) && near(gm / gf, 1.444, 0.01))
reg6 <- reg[reg$area_type == "WHO region" & reg$sex == "Both sexes", ]
check("Six WHO regions sum to the global total",
      nrow(reg6) == 6 && abs(sum(reg6$dalys) - 116848522) < 10)
check("Top-20 table has 20 rows, sorted descending", nrow(t20) == 20 && all(diff(t20$dalys) <= 0))
check("India ranks 1st (27.1M, 23.2%), China 2nd (26.3M, 22.5%)",
      t20$iso3[1] == "IND" && near(t20$dalys[1], 27105607, 5) && near(t20$share_of_global_pct[1], 23.2, 0.1) &&
        t20$iso3[2] == "CHN" && near(t20$dalys[2], 26269269, 5) && near(t20$share_of_global_pct[2], 22.5, 0.1))
check("China per 100,000 = 1,862; India 1,885; US 698",
      near(t20$dalys_per_100k[t20$iso3 == "CHN"], 1862.1, 1) &&
        near(t20$dalys_per_100k[t20$iso3 == "IND"], 1884.9, 1) &&
        near(t20$dalys_per_100k[t20$iso3 == "USA"], 698.4, 1))
check("Top-5 share 57.9%, top-10 share 67.6%",
      near(sum(t20$share_of_global_pct[1:5]), 57.9, 0.15) && near(sum(t20$share_of_global_pct[1:10]), 67.6, 0.15))
check("China male-to-female ratio 1.70; per 100,000 male 1,171 vs female 691",
      near(ssel$male_female_ratio[ssel$iso3 == "CHN"], 1.696, 0.01) &&
        near(ssel$male_per_100k[ssel$iso3 == "CHN"], 1171.4, 1) &&
        near(ssel$female_per_100k[ssel$iso3 == "CHN"], 690.7, 1))
check("Male rate exceeds female rate in every selected country",
      all(ssel$male_per_100k > ssel$female_per_100k, na.rm = TRUE))
check("Highest rate country in top-20 is Niger (3,317 per 100,000), then Nigeria (3,150)",
      t20$iso3[which.max(t20$dalys_per_100k)] == "NER" && near(max(t20$dalys_per_100k), 3317.0, 1) &&
        near(t20$dalys_per_100k[t20$iso3 == "NGA"], 3150.3, 1))

## ---- 5. Summary -------------------------------------------------------------
cat(sprintf("\n%d checks passed, %d failed\n", n_pass, n_fail))
if (n_fail > 0) quit(status = 1, save = "no")