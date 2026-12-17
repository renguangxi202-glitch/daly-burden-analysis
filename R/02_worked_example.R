# ============================================================================
# 02_worked_example.R
# A fully transparent, deliberately ILLUSTRATIVE worked example that exercises
# the DALY calculator end to end.
#
# Setting: a hypothetical birth cohort of 100,000 with an illustrative
# age-specific mortality schedule (not any real population) and one
# hypothetical chronic condition (prevalence rising with age, disability
# weight 0.25).
#   YLL = sum over ages of  dx * ex(age)        [with optional discounting /
#                                                 age weighting]
#   YLD = sum over ages of  person-years * prevalence * DW
#   DALY = YLL + YLD
#
# Outputs: data/worked_example_life_table.csv, data/worked_example_yll_by_age.csv
#          outputs/tables/worked_example_age_profile.csv
#          outputs/tables/worked_example_scenarios.csv
# Run from the repository root:   Rscript R/02_worked_example.R
# ============================================================================

source(file.path("R", "01_daly_functions.R"))

table_dir <- file.path("outputs", "tables")
data_dir  <- "data"
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)

cohort <- 100000

## --- 1. Illustrative abridged life table -------------------------------------
age_low  <- c(0, 1, seq(5, 85, by = 5))
age_high <- c(1, 5, seq(10, 90, by = 5))
age_high[length(age_high)] <- Inf

mx <- numeric(length(age_low))
for (i in seq_along(age_low)) {
  if (age_low[i] == 0) {
    mx[i] <- 0.005
  } else if (age_low[i] == 1) {
    mx[i] <- 0.0003
  } else {
    mx[i] <- 0.0002 * exp(0.075 * (age_low[i] + 2.5 - 5))
  }
}

lt <- life_table(age_low, age_high, mx)
lt$dx_cohort  <- lt$dx * cohort
lt$nLx_cohort <- lt$nLx * cohort
lt$mid_age    <- ifelse(is.infinite(age_high), age_low + 2.5, age_low + (age_high - age_low) / 2)
write.csv(lt, file.path(data_dir, "worked_example_life_table.csv"), row.names = FALSE)

## --- 2. Hypothetical condition -----------------------------------------------
## Prevalence rises from 2% in children to 18% at older ages; DW = 0.25.
lt$prevalence <- pmin(0.02 + 0.0016 * lt$mid_age, 0.18)
lt$dw <- 0.25
lt$yll <- yll(lt$dx_cohort, lt$ex)
lt$yld <- yld(lt$nLx_cohort * lt$prevalence, lt$dw)
lt$daly <- lt$yll + lt$yld

profile <- lt[, c("age_low", "age_high", "mid_age", "mx", "ex", "dx_cohort",
                  "nLx_cohort", "prevalence", "dw", "yll", "yld", "daly")]
write.csv(profile, file.path(table_dir, "worked_example_age_profile.csv"), row.names = FALSE)

## --- 3. Four weighting / discounting scenarios --------------------------------
scenarios <- data.frame(
  scenario = c("No discounting, no age weighting (GBD/GHE convention)",
               "3% annual discounting only",
               "Age weighting only (K = 1, beta = 0.04, C = 0.1658)",
               "3% discounting + age weighting"),
  stringsAsFactors = FALSE
)
scenarios$yll <- c(
  sum(yll(lt$dx_cohort, lt$ex)),
  sum(yll(lt$dx_cohort, lt$ex, r = 0.03)),
  sum(yll(lt$dx_cohort, lt$ex, K = 1, age = lt$mid_age)),
  sum(yll(lt$dx_cohort, lt$ex, r = 0.03, K = 1, age = lt$mid_age))
)
scenarios$yld <- sum(lt$yld)   # YLD is unaffected by YLL weighting in this example
scenarios$daly <- scenarios$yll + scenarios$yld
scenarios$yll_change_pct <- 100 * (scenarios$yll / scenarios$yll[1] - 1)
write.csv(scenarios, file.path(table_dir, "worked_example_scenarios.csv"), row.names = FALSE)

## --- 4. YLL per single death at exact age, by weighting scheme ---------------
ages <- 0:floor(max(lt$mid_age))
ex_at <- approx(lt$mid_age, lt$ex, xout = ages, rule = 2)$y
per_death <- data.frame(
  age = ages,
  no_discount_no_aw = yll(1, ex_at),
  discount_3pct     = yll(1, ex_at, r = 0.03),
  age_weighted      = yll(1, ex_at, K = 1, age = ages),
  discount_and_aw   = yll(1, ex_at, r = 0.03, K = 1, age = ages)
)
write.csv(per_death, file.path(data_dir, "worked_example_yll_by_age.csv"), row.names = FALSE)

summary_row <- daly_summary(lt$yll, lt$yld)

cat("\n=== Illustrative worked example (birth cohort of 100,000) ===\n")
cat(sprintf("Life expectancy at birth (life table): %.2f years\n", lt$ex[1]))
cat(sprintf("YLL = %s | YLD = %s | DALY = %s\n",
            format(round(summary_row$YLL), big.mark = ","),
            format(round(summary_row$YLD), big.mark = ","),
            format(round(summary_row$DALY), big.mark = ",")))
cat(sprintf("YLL share = %.1f%%, YLD share = %.1f%%\n",
            100 * summary_row$YLL_share, 100 * summary_row$YLD_share))
cat("\n--- Scenarios ---\n")
print(scenarios, row.names = FALSE, digits = 4)
cat("\nDALY per 100,000 cohort: ", format(round(summary_row$DALY / cohort * 1e5), big.mark = ","), "\n", sep = "")
cat("Note: mortality schedule, prevalence and DW are illustrative, not real data.\n")