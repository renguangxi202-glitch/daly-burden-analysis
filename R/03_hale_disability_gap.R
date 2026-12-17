# ============================================================================
# 03_hale_disability_gap.R
# WHO Global Health Estimates (2000-2023): life expectancy (LE) and healthy
# life expectancy (HALE) at birth, and the implied disability gap
#   gap = LE - HALE  (expected years lived with disability per newborn,
#                     Sullivan's identity used by WHO GHE)
#
# Inputs:  data-raw/whosis_life_expectancy.csv, data-raw/whosis_hale.csv,
#          data-raw/wb_population_2023.csv
# Outputs: data/hale_country_year.csv; outputs/tables/hale_*.csv
# Run from the repository root:   Rscript R/03_hale_disability_gap.R
# ============================================================================

raw_dir   <- "data-raw"
table_dir <- file.path("outputs", "tables")
data_dir  <- "data"
dir.create(table_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(data_dir, showWarnings = FALSE, recursive = TRUE)

le  <- read.csv(file.path(raw_dir, "whosis_life_expectancy.csv"), stringsAsFactors = FALSE)
ha  <- read.csv(file.path(raw_dir, "whosis_hale.csv"), stringsAsFactors = FALSE)
wb  <- read.csv(file.path(raw_dir, "wb_population_2023.csv"), stringsAsFactors = FALSE)

sex_label <- c(SEX_BTSX = "Both sexes", SEX_MLE = "Male", SEX_FMLE = "Female")
region_label <- c(AFR = "Africa", AMR = "Americas", EMR = "Eastern Mediterranean",
                  EUR = "Europe", SEAR = "South-East Asia", WPR = "Western Pacific")

## --- Country-level panel ------------------------------------------------------
le_c <- le[le$SpatialDimType == "COUNTRY", c("SpatialDim", "ParentLocationCode", "TimeDim", "Dim1", "NumericValue")]
ha_c <- ha[ha$SpatialDimType == "COUNTRY", c("SpatialDim", "TimeDim", "Dim1", "NumericValue")]
names(le_c)[c(1, 5)] <- c("iso3", "le")
names(ha_c)[c(1, 4)] <- c("iso3", "hale")

panel <- merge(le_c, ha_c, by = c("iso3", "TimeDim", "Dim1"))
panel$sex <- unname(sex_label[panel$Dim1])
panel$region <- unname(region_label[panel$ParentLocationCode])
panel$gap <- panel$le - panel$hale
panel$healthy_share_pct <- 100 * panel$hale / panel$le
panel <- merge(panel, wb[, c("iso3", "name", "pop")], by = "iso3", all.x = TRUE)
panel <- panel[order(panel$iso3, panel$Dim1, panel$TimeDim),
               c("iso3", "name", "region", "sex", "TimeDim", "le", "hale", "gap",
                 "healthy_share_pct", "pop")]
names(panel)[names(panel) == "TimeDim"] <- "year"
write.csv(panel, file.path(data_dir, "hale_country_year.csv"), row.names = FALSE)

## --- Global (WHO GHE world aggregate) trend ----------------------------------
gw <- merge(le[le$SpatialDimType == "GLOBAL", c("TimeDim", "Dim1", "NumericValue")],
            ha[ha$SpatialDimType == "GLOBAL", c("TimeDim", "Dim1", "NumericValue")],
            by = c("TimeDim", "Dim1"), suffixes = c("_le", "_hale"))
names(gw) <- c("year", "Dim1", "le", "hale")
gw$sex <- unname(sex_label[gw$Dim1])
gw$gap <- gw$le - gw$hale
gw$healthy_share_pct <- 100 * gw$hale / gw$le
write.csv(gw[gw$sex == "Both sexes", c("year", "le", "hale", "gap", "healthy_share_pct")],
          file.path(table_dir, "hale_world_trend.csv"), row.names = FALSE)

## --- China trend (both sexes) -------------------------------------------------
chn <- panel[panel$iso3 == "CHN" & panel$sex == "Both sexes", ]
chn <- chn[order(chn$year), ]
chn$le_change <- chn$le - chn$le[1]
chn$hale_change <- chn$hale - chn$hale[1]
chn$gap_change <- chn$gap - chn$gap[1]
write.csv(chn[, c("year", "le", "hale", "gap", "healthy_share_pct",
                  "le_change", "hale_change", "gap_change")],
          file.path(table_dir, "hale_china_trend.csv"), row.names = FALSE)

## --- China by sex, 2000 vs 2023 ----------------------------------------------
ch_sex <- panel[panel$iso3 == "CHN" & panel$sex != "Both sexes", ]
c00 <- ch_sex[ch_sex$year == 2000, c("sex", "le", "hale", "gap")]
c23 <- ch_sex[ch_sex$year == 2023, c("sex", "le", "hale", "gap")]
names(c00)[-1] <- paste0(names(c00)[-1], "_2000")
names(c23)[-1] <- paste0(names(c23)[-1], "_2023")
ch_sex_out <- merge(c00, c23, by = "sex")
ch_sex_out$d_le <- ch_sex_out$le_2023 - ch_sex_out$le_2000
ch_sex_out$d_hale <- ch_sex_out$hale_2023 - ch_sex_out$hale_2000
ch_sex_out$d_gap <- ch_sex_out$gap_2023 - ch_sex_out$gap_2000
write.csv(ch_sex_out, file.path(table_dir, "hale_china_by_sex.csv"), row.names = FALSE)

## --- Latest-year country ranking (2023, both sexes) --------------------------
last_year <- max(panel$year)
lat <- panel[panel$year == last_year & panel$sex == "Both sexes" & !is.na(panel$gap), ]
lat <- lat[order(-lat$gap), ]
lat$gap_rank <- seq_len(nrow(lat))
lat$gap_2000 <- panel$gap[match(paste(lat$iso3, 2000, "Both sexes"),
                                paste(panel$iso3, panel$year, panel$sex))]
lat$le_2000  <- panel$le[match(paste(lat$iso3, 2000, "Both sexes"),
                               paste(panel$iso3, panel$year, panel$sex))]
lat$delta_gap_2000_2023 <- lat$gap - lat$gap_2000
lat$delta_le_2000_2023 <- lat$le - lat$le_2000
lat$share_of_global_gap_pct <- NA_real_
write.csv(lat, file.path(table_dir, "hale_country_ranking_2023.csv"), row.names = FALSE)

## --- Gap by level of life expectancy (quintiles of LE, 2023) -----------------
lat$le_quintile <- cut(lat$le, breaks = quantile(lat$le, probs = seq(0, 1, 0.2)),
                       include.lowest = TRUE, labels = paste0("Q", 1:5))
qtab <- do.call(rbind, lapply(split(lat, lat$le_quintile), function(d) {
  data.frame(le_quintile = as.character(d$le_quintile[1]), n_countries = nrow(d),
             le_min = min(d$le), le_max = max(d$le),
             mean_le = mean(d$le), mean_hale = mean(d$hale),
             mean_gap = mean(d$gap), mean_healthy_share_pct = mean(d$healthy_share_pct))
}))
qtab <- qtab[order(qtab$le_quintile), ]
write.csv(qtab, file.path(table_dir, "hale_gap_by_le_quintile.csv"), row.names = FALSE)

## --- Sex comparison, 2023: China vs world vs country mean --------------------
gs <- gw[gw$year == 2023, c("sex", "le", "hale", "gap")]
names(gs)[-1] <- paste0("world_", names(gs)[-1])
cs <- panel[panel$iso3 == "CHN" & panel$year == 2023, c("sex", "le", "hale", "gap")]
names(cs)[-1] <- paste0("china_", names(cs)[-1])
avg <- aggregate(cbind(le, hale, gap) ~ sex, data = panel[panel$year == 2023 & panel$sex != "Both sexes", ], FUN = mean)
names(avg)[-1] <- paste0("countrymean_", names(avg)[-1])
sex_tab <- merge(merge(gs, cs, by = "sex"), avg, by = "sex")
sex_tab$china_share_of_world_le <- NA_real_
write.csv(sex_tab, file.path(table_dir, "hale_sex_comparison_2023.csv"), row.names = FALSE)

## --- Console summary ----------------------------------------------------------
cat("\n=== Healthy life expectancy and the disability gap (WHO GHE 2000-2023) ===\n")
cat(sprintf("Countries: %d | years: %d-%d | rows in panel: %d\n",
            length(unique(panel$iso3)), min(panel$year), max(panel$year), nrow(panel)))
cat(sprintf("\nChina 2000: LE %.1f, HALE %.1f, gap %.1f y (healthy share %.1f%%)\n",
            chn$le[1], chn$hale[1], chn$gap[1], chn$healthy_share_pct[1]))
cat(sprintf("China %d: LE %.1f, HALE %.1f, gap %.1f y (healthy share %.1f%%)\n",
            last_year, chn$le[nrow(chn)], chn$hale[nrow(chn)], chn$gap[nrow(chn)],
            chn$healthy_share_pct[nrow(chn)]))
cat(sprintf("World %d: LE %.1f, HALE %.1f, gap %.1f y\n",
            last_year, gw$le[gw$year == last_year & gw$sex == "Both sexes"],
            gw$hale[gw$year == last_year & gw$sex == "Both sexes"],
            gw$gap[gw$year == last_year & gw$sex == "Both sexes"]))
cat("\nTop 10 countries by disability gap, ", last_year, ":\n", sep = "")
print(head(lat[, c("iso3", "name", "le", "hale", "gap", "healthy_share_pct")], 10), row.names = FALSE)
cat("\nBottom 5:\n")
print(tail(lat[, c("iso3", "name", "le", "hale", "gap")], 5), row.names = FALSE)
cat("\nGap by LE quintile:\n"); print(qtab, row.names = FALSE, digits = 4)
cat("\nChina by sex:\n"); print(ch_sex_out, row.names = FALSE, digits = 4)
cat("\nCorrelation LE vs gap (2023 countries): ",
    round(cor(lat$le, lat$gap), 3), "\n")