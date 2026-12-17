# ============================================================================
# 04_air_pollution_dalys.R
# WHO Global Health Estimates 2023: DALYs attributable to ambient air pollution
# (GHO indicator AIR_7), all causes, 185 countries.
#   - DALYs, uncertainty interval (Low-High) and DALYs per 100,000
#     (population: World Bank SP.POP.TOTL 2023)
#   - global, regional and country totals; sex breakdown (male / female)
#
# Inputs:  data-raw/air_7_ambient_air_pollution_dalys.csv,
#          data-raw/wb_population_2023.csv
# Outputs: data/air_pollution_dalys_2023.csv; outputs/tables/air_pollution_*.csv
# Run from the repository root:   Rscript R/04_air_pollution_dalys.R
# ============================================================================

raw_dir   <- "data-raw"
table_dir <- file.path("outputs", "tables")
data_dir  <- "data"
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)

air <- read.csv(file.path(raw_dir, "air_7_ambient_air_pollution_dalys.csv"), stringsAsFactors = FALSE)
wb  <- read.csv(file.path(raw_dir, "wb_population_2023.csv"), stringsAsFactors = FALSE)

sex_label <- c(SEX_BTSX = "Both sexes", SEX_MLE = "Male", SEX_FMLE = "Female")
region_label <- c(AFR = "Africa", AMR = "Americas", EMR = "Eastern Mediterranean",
                  EUR = "Europe", SEAR = "South-East Asia", WPR = "Western Pacific",
                  GLOBAL = "Global")

## --- All-cause rows only (GHECAUSE_GHE000000 is the sum of the five causes) --
allc <- air[air$Dim2 == "GHECAUSE_GHE000000", ]
allc$sex <- unname(sex_label[allc$Dim1])

## --- Country table with population and rates ---------------------------------
cc <- allc[allc$SpatialDimType == "COUNTRY", c("SpatialDim", "ParentLocationCode", "TimeDim",
                                                "sex", "NumericValue", "Low", "High")]
names(cc) <- c("iso3", "region_code", "year", "sex", "dalys", "low", "high")
cc$region <- unname(region_label[cc$region_code])
cc <- merge(cc, wb[, c("iso3", "name", "pop")], by = "iso3", all.x = TRUE)
cc$dalys_per_100k <- 1e5 * cc$dalys / cc$pop
cc$low_per_100k   <- 1e5 * cc$low   / cc$pop
cc$high_per_100k  <- 1e5 * cc$high  / cc$pop
cc <- cc[order(cc$iso3, cc$sex), ]
cc <- cc[, c("iso3", "name", "region", "year", "sex", "dalys", "low", "high",
             "pop", "dalys_per_100k", "low_per_100k", "high_per_100k")]
write.csv(cc, file.path(data_dir, "air_pollution_dalys_2023.csv"), row.names = FALSE)

## --- Compare with WHO GHE regional / global aggregate rows -------------------
agg <- allc[allc$SpatialDimType != "COUNTRY", c("SpatialDim", "SpatialDimType", "TimeDim",
                                                "sex", "NumericValue", "Low", "High")]
names(agg) <- c("area_code", "area_type", "year", "sex", "dalys", "low", "high")
agg$area <- ifelse(agg$area_type == "GLOBAL", "Global", unname(region_label[agg$area_code]))
agg$area_type <- ifelse(agg$area_type == "GLOBAL", "Global", "WHO region")
agg <- agg[order(agg$area_type, agg$area, agg$sex), ]
write.csv(agg, file.path(table_dir, "air_pollution_global_region.csv"), row.names = FALSE)

global_both <- agg$dalys[agg$area == "Global" & agg$sex == "Both sexes"]
global_low  <- agg$low[agg$area == "Global" & agg$sex == "Both sexes"]
global_high <- agg$high[agg$area == "Global" & agg$sex == "Both sexes"]

## --- Country ranking, both sexes ---------------------------------------------
b <- cc[cc$sex == "Both sexes", ]
b$share_of_global_pct <- 100 * b$dalys / global_both
b$low_share_pct  <- 100 * b$low  / global_both
b$high_share_pct <- 100 * b$high / global_both
# sex-specific rows for ratio & comparison
male <- cc[cc$sex == "Male", ]; female <- cc[cc$sex == "Female", ]
b$male_dalys   <- male$dalys[match(b$iso3, male$iso3)]
b$female_dalys <- female$dalys[match(b$iso3, female$iso3)]
b$male_female_ratio <- b$male_dalys / b$female_dalys
b$male_per_100k   <- male$dalys_per_100k[match(b$iso3, male$iso3)]
b$female_per_100k <- female$dalys_per_100k[match(b$iso3, female$iso3)]

b <- b[order(-b$dalys), ]
b$rank_total <- seq_len(nrow(b))
top20 <- b[1:20, c("rank_total", "iso3", "name", "region", "dalys", "low", "high",
                   "dalys_per_100k", "low_per_100k", "high_per_100k",
                   "share_of_global_pct", "male_female_ratio")]
write.csv(top20, file.path(table_dir, "air_pollution_top20_2023.csv"), row.names = FALSE)

## --- Selected countries by sex (population >= 50 million, or China/India/USA) -
sel <- c("CHN", "IND", "USA", "NGA", "PAK", "IDN", "BRA", "RUS")
sex_tab <- cc[cc$iso3 %in% sel & cc$sex != "Both sexes", ]
sex_tab$region <- NULL
wide <- reshape(sex_tab[, c("iso3", "name", "sex", "dalys", "dalys_per_100k")],
                idvar = c("iso3", "name"), timevar = "sex", direction = "wide")
names(wide) <- sub("dalys\\.Male", "male_dalys", names(wide))
names(wide) <- sub("dalys\\.Female", "female_dalys", names(wide))
names(wide) <- sub("dalys_per_100k\\.Male", "male_per_100k", names(wide))
names(wide) <- sub("dalys_per_100k\\.Female", "female_per_100k", names(wide))
# add global row
gm <- agg[agg$area == "Global" & agg$sex %in% c("Male", "Female"), ]
wide <- rbind(wide, data.frame(
  iso3 = "GLOBAL", name = "World",
  male_dalys = gm$dalys[gm$sex == "Male"], female_dalys = gm$dalys[gm$sex == "Female"],
  male_per_100k = NA_real_, female_per_100k = NA_real_))
wide$male_female_ratio <- wide$male_dalys / wide$female_dalys
wide$male_share_pct <- 100 * wide$male_dalys / (wide$male_dalys + wide$female_dalys)
write.csv(wide, file.path(table_dir, "air_pollution_sex_selected.csv"), row.names = FALSE)

## --- Headline summary ---------------------------------------------------------
top5_share  <- sum(b$share_of_global_pct[1:5])
top10_share <- sum(b$share_of_global_pct[1:10])
chn <- b[b$iso3 == "CHN", ]; ind <- b[b$iso3 == "IND", ]; usa <- b[b$iso3 == "USA", ]
summary_tab <- data.frame(
  metric = c("Global attributable DALYs, 2023 (both sexes)",
             "Global 95% uncertainty interval, Low", "Global 95% uncertainty interval, High",
             "China attributable DALYs (share of global %)",
             "India attributable DALYs (share of global %)",
             "United States attributable DALYs (share of global %)",
             "Top 5 countries' combined share (%)",
             "Top 10 countries' combined share (%)",
             "China DALYs per 100,000 (rank among 185 countries)",
             "World male:female ratio"),
  value = c(round(global_both), round(global_low), round(global_high),
            sprintf("%.0f (%.1f%%)", chn$dalys, chn$share_of_global_pct),
            sprintf("%.0f (%.1f%%)", ind$dalys, ind$share_of_global_pct),
            sprintf("%.0f (%.1f%%)", usa$dalys, usa$share_of_global_pct),
            sprintf("%.1f", top5_share), sprintf("%.1f", top10_share),
            sprintf("%.0f (#%d)", chn$dalys_per_100k,
                    sum(b$dalys_per_100k > chn$dalys_per_100k) + 1),
            sprintf("%.2f", wide$male_female_ratio[wide$iso3 == "GLOBAL"])),
  stringsAsFactors = FALSE)
write.csv(summary_tab, file.path(table_dir, "air_pollution_headline.csv"), row.names = FALSE)

cat("\n=== Ambient air pollution attributable DALYs, 2023 (WHO GHE) ===\n")
print(summary_tab, row.names = FALSE)
cat("\nTop 10 countries:\n")
print(head(b[, c("rank_total", "iso3", "name", "dalys", "dalys_per_100k", "share_of_global_pct")], 10),
      row.names = FALSE, digits = 4)
cat("\nSex (selected):\n"); print(wide, row.names = FALSE, digits = 4)
cat("\nWHO regions (both sexes):\n")
print(agg[agg$area_type == "WHO region" & agg$sex == "Both sexes", c("area", "dalys", "low", "high")], row.names = FALSE, digits = 4)
cat("\nTop 10 by rate per 100,000:\n")
print(head(b[order(-b$dalys_per_100k), c("iso3", "name", "dalys_per_100k", "dalys")], 10), row.names = FALSE, digits = 4)