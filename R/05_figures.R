# ============================================================================
# 05_figures.R
# Six figures for the DALY burden-of-disease project.
# Outputs: outputs/figures/fig1...fig6 (PNG, 180 dpi)
# Run from the repository root:   Rscript R/05_figures.R
# ============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
})

fig_dir   <- file.path("outputs", "figures")
table_dir <- file.path("outputs", "tables")
data_dir  <- "data"
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

pal <- c(navy = "#1b3a5c", teal = "#2a9d8f", gold = "#e9c46a",
         coral = "#e76f51", grey = "#8d99ae")
region_cols <- c("Africa" = "#D55E00", "Americas" = "#0072B2",
                 "Eastern Mediterranean" = "#E69F00", "Europe" = "#009E73",
                 "South-East Asia" = "#CC79A7", "Western Pacific" = "#56B4E9")

theme_set(theme_minimal(base_size = 12) +
            theme(panel.grid.minor = element_blank(),
                  plot.title = element_text(face = "bold", size = 14),
                  plot.subtitle = element_text(colour = "grey35"),
                  legend.position = "bottom"))

save_fig <- function(p, name, w = 10, h = 6.2) {
  ggsave(file.path(fig_dir, name), p, width = w, height = h, dpi = 180, bg = "white")
}

## ============================================================================
## Fig 1 — Worked example: YLL and YLD by age
## ============================================================================
prof <- read.csv(file.path(table_dir, "worked_example_age_profile.csv"))
age_lab <- ifelse(is.infinite(prof$age_high), paste0(prof$age_low, "+"),
                  ifelse(prof$age_high - prof$age_low == 1, "0",
                         ifelse(prof$age_low == 1, "1-4", paste0(prof$age_low, "-", prof$age_high - 1))))
prof$age_group <- factor(age_lab, levels = age_lab)
long <- rbind(
  data.frame(age_group = prof$age_group, component = "YLL (premature mortality)", value = prof$yll),
  data.frame(age_group = prof$age_group, component = "YLD (disability)", value = prof$yld)
)
long$component <- factor(long$component, levels = c("YLL (premature mortality)", "YLD (disability)"))

sc <- read.csv(file.path(table_dir, "worked_example_scenarios.csv"))

p1 <- ggplot(long, aes(age_group, value / 1000, fill = component)) +
  geom_col(width = 0.78) +
  scale_fill_manual(values = c("YLL (premature mortality)" = pal[["navy"]], "YLD (disability)" = pal[["coral"]]), name = NULL) +
  scale_y_continuous(labels = function(x) format(x, big.mark = ",")) +
  labs(title = "Illustrative birth cohort of 100,000: YLL and YLD by age group",
       subtitle = sprintf("YLL %.2fM + YLD %.2fM = %.2fM DALYs (YLL %.1f%%); no discounting. Illustrative, not real data.",
                          sc$yll[1] / 1e6, sc$yld[1] / 1e6, sc$daly[1] / 1e6, 100 * sc$yll[1] / sc$daly[1]),
       x = "Age group (years)", y = "DALYs (thousand years)") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

save_fig(p1, "fig1_worked_example_age_profile.png")

## ============================================================================
## Fig 2 — YLL per death by age under discounting and age weighting
## ============================================================================
wd <- read.csv(file.path(data_dir, "worked_example_yll_by_age.csv"))
wd_long <- rbind(
  data.frame(age = wd$age, scheme = "No discounting, no age weighting", yll = wd$no_discount_no_aw),
  data.frame(age = wd$age, scheme = "3% annual discounting", yll = wd$discount_3pct),
  data.frame(age = wd$age, scheme = "Age weighting only", yll = wd$age_weighted),
  data.frame(age = wd$age, scheme = "3% discounting + age weighting", yll = wd$discount_and_aw)
)
wd_long$scheme <- factor(wd_long$scheme, levels = c("No discounting, no age weighting",
                                                    "3% annual discounting",
                                                    "Age weighting only",
                                                    "3% discounting + age weighting"))

p2 <- ggplot(wd_long, aes(age, yll, colour = scheme)) +
  geom_line(linewidth = 1.1) +
  scale_colour_manual(values = c(pal[["navy"]], pal[["teal"]], pal[["gold"]], pal[["coral"]]), name = NULL) +
  labs(title = "Years of life lost per death at each age, by weighting scheme",
       subtitle = "Illustrative life table; age weighting uses the Murray & Lopez (1994) function (K = 1, beta = 0.04, C = 0.1658)",
       x = "Age at death (years)", y = "YLL per death (years)") +
  guides(colour = guide_legend(nrow = 2))

save_fig(p2, "fig2_age_weighting_yll_by_age.png")

## ============================================================================
## Fig 3 — China and world: life expectancy, HALE and the disability gap
## ============================================================================
chn <- read.csv(file.path(table_dir, "hale_china_trend.csv"))
wld <- read.csv(file.path(table_dir, "hale_world_trend.csv"))

tr <- rbind(
  data.frame(year = chn$year, value = chn$le, series = "China: life expectancy (LE)"),
  data.frame(year = chn$year, value = chn$hale, series = "China: healthy life expectancy (HALE)"),
  data.frame(year = wld$year, value = wld$le, series = "World: LE"),
  data.frame(year = wld$year, value = wld$hale, series = "World: HALE")
)
tr$series <- factor(tr$series, levels = c("China: life expectancy (LE)", "China: healthy life expectancy (HALE)",
                                          "World: LE", "World: HALE"))

p3a <- ggplot(tr, aes(year, value, colour = series, linetype = series)) +
  geom_line(linewidth = 1.05) +
  scale_colour_manual(values = c(pal[["navy"]], pal[["teal"]], pal[["grey"]], "grey60"), name = NULL) +
  scale_linetype_manual(values = c("solid", "solid", "dashed", "dashed"), name = NULL) +
  scale_x_continuous(breaks = seq(2000, 2023, 4)) +
  labs(title = "Life expectancy and healthy life expectancy, 2000-2023",
       subtitle = "China vs the world (WHO Global Health Estimates 2025 release; both sexes)",
       x = NULL, y = "Years at birth") +
  guides(colour = guide_legend(nrow = 2), linetype = "none")

gap_tab <- rbind(
  data.frame(year = chn$year, gap = chn$gap, area = "China"),
  data.frame(year = wld$year, gap = wld$gap, area = "World")
)
p3b <- ggplot(gap_tab, aes(year, gap, colour = area)) +
  geom_line(linewidth = 1.15) +
  geom_point(size = 1.8) +
  scale_colour_manual(values = c("China" = pal[["coral"]], "World" = pal[["navy"]]), name = NULL) +
  scale_x_continuous(breaks = seq(2000, 2023, 4)) +
  labs(title = "Implied years lived with disability: LE - HALE",
       subtitle = sprintf("China %.1f y in 2000 -> %.1f y in 2023 (+%.1f); world %.1f y in 2023",
                          chn$gap[1], chn$gap[nrow(chn)], chn$gap[nrow(chn)] - chn$gap[1], wld$gap[nrow(wld)]),
       x = NULL, y = "Gap LE - HALE (years)")

p3 <- (p3a | p3b) + plot_annotation(
  title = "Longer lives, more years lived with disability?",
  theme = theme(plot.title = element_text(face = "bold", size = 14)))
save_fig(p3, "fig3_china_le_hale_gap_trend.png", w = 12, h = 5.8)

## ============================================================================
## Fig 4 — Cross-country: life expectancy vs disability gap (2023)
## ============================================================================
lat <- read.csv(file.path(table_dir, "hale_country_ranking_2023.csv"))
lat$region <- factor(lat$region, levels = names(region_cols))
r_val <- cor(lat$le, lat$gap)

lab_iso <- c("CHN", "USA", "IND", "JPN", "NGA", "SOM")
lab_df <- lat[lat$iso3 %in% lab_iso & !is.na(lat$name), ]
lab_df$label <- c(CHN = "China", USA = "United States", IND = "India",
                  JPN = "Japan", NGA = "Nigeria", SOM = "Somalia")[lab_df$iso3]
lab_df$nudge_y <- ifelse(lab_df$iso3 %in% c("USA"), -0.6,
                         ifelse(lab_df$iso3 %in% c("JPN"), 1.0, 0.55))
lab_df$hjust <- ifelse(lab_df$iso3 %in% c("JPN"), 1.05, 0.5)

p4 <- ggplot(lat, aes(le, gap)) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "grey45", fill = "grey85", linewidth = 0.7) +
  geom_point(aes(colour = region, size = pop), alpha = 0.8) +
  geom_text(data = lab_df, aes(label = label, y = gap + nudge_y, hjust = hjust), size = 3.3, fontface = "bold", colour = "grey15") +
  geom_point(data = lat[lat$iso3 == "CHN", ], shape = 21, size = 4.6, colour = "black", stroke = 0.8, fill = NA) +
  scale_colour_manual(values = region_cols, name = "WHO region") +
  scale_size_continuous(range = c(1.2, 8), labels = function(x) format(x / 1e6, big.mark = ","),
                        name = "Population (millions)") +
  annotate("text", x = 56, y = 13.6, hjust = 0, size = 3.6, colour = "grey25",
           label = sprintf("r = %.2f (185 countries); slope = %.2f years of disability per extra year of life",
                           r_val, coef(lm(gap ~ le, data = lat))[2])) +
  labs(title = "Higher life expectancy comes with more years lived with disability",
       subtitle = "Life expectancy at birth vs the gap LE - HALE, 2023 (WHO GHE); both sexes",
       x = "Life expectancy at birth (years)", y = "LE - HALE (years)") +
  guides(colour = guide_legend(nrow = 2, override.aes = list(alpha = 1)), size = guide_legend(nrow = 1)) +
  theme(legend.box = "vertical")

save_fig(p4, "fig4_le_vs_disability_gap.png", w = 11, h = 6.4)

## ============================================================================
## Fig 5 — Countries with the largest disability gap (2023)
## ============================================================================
top15 <- head(lat[order(-lat$gap), ], 15)
top15 <- rbind(top15, lat[lat$iso3 == "CHN", ])
top15$label <- paste0(top15$name, " (", round(top15$gap, 1), ")")
top15$label <- factor(top15$label, levels = top15$label[order(top15$gap)])
top15$highlight <- ifelse(top15$iso3 == "CHN", "China", "Other countries")
chn_rank <- which(lat$iso3[order(-lat$gap)] == "CHN")

p5 <- ggplot(top15, aes(label, gap, fill = region)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = sprintf("%.1f y (LE %.1f)", gap, le)), hjust = -0.08, size = 3.2) +
  coord_flip() +
  scale_fill_manual(values = region_cols, name = "WHO region") +
  scale_y_continuous(limits = c(0, 17), breaks = seq(0, 15, 5)) +
  labs(title = "The 15 countries with the largest disability gap (LE - HALE), 2023",
       subtitle = sprintf("China for reference: gap %.1f y (rank %d of 185). Text: gap and life expectancy at birth.",
                          lat$gap[lat$iso3 == "CHN"], chn_rank),
       x = NULL, y = "LE - HALE (years)")

save_fig(p5, "fig5_largest_disability_gap_2023.png", w = 10.5, h = 6.6)

## ============================================================================
## Fig 6 — Ambient air pollution attributable DALYs, 2023
## ============================================================================
top20 <- read.csv(file.path(table_dir, "air_pollution_top20_2023.csv"))
sexsel <- read.csv(file.path(table_dir, "air_pollution_sex_selected.csv"))

t15 <- head(top20, 15)
t15$label <- factor(paste0(t15$name, " (", round(t15$dalys / 1e6, 1), "M)"),
                    levels = rev(paste0(t15$name, " (", round(t15$dalys / 1e6, 1), "M)")))

p6a <- ggplot(t15, aes(dalys / 1e6, label, fill = region)) +
  geom_col(width = 0.72) +
  geom_errorbar(aes(xmin = low / 1e6, xmax = high / 1e6), orientation = "y", width = 0.25, colour = "grey25", linewidth = 0.45) +
  scale_fill_manual(values = region_cols, name = NULL) +
  scale_x_continuous(limits = c(0, 42), breaks = seq(0, 40, 10)) +
  labs(title = "Top 15 countries by total attributable DALYs",
       subtitle = "Whiskers: WHO uncertainty interval; labels show total DALYs",
       x = "Attributable DALYs (millions, 2023)", y = NULL)

sex_long <- rbind(
  data.frame(iso3 = sexsel$iso3, name = sexsel$name, sex = "Male", rate = sexsel$male_per_100k),
  data.frame(iso3 = sexsel$iso3, name = sexsel$name, sex = "Female", rate = sexsel$female_per_100k)
)
sex_long <- sex_long[!is.na(sex_long$rate), ]
ord <- sexsel$name[!is.na(sexsel$male_per_100k)][order(-sexsel$male_per_100k[!is.na(sexsel$male_per_100k)])]
sex_long$name <- factor(sex_long$name, levels = rev(ord))
sex_long$sex <- factor(sex_long$sex, levels = c("Male", "Female"))

p6b <- ggplot(sex_long, aes(name, rate, fill = sex)) +
  geom_col(position = position_dodge(width = 0.76), width = 0.72) +
  coord_flip() +
  scale_fill_manual(values = c("Male" = pal[["navy"]], "Female" = pal[["coral"]]), name = NULL) +
  labs(title = "Attributable DALYs per 100,000 by sex",
       subtitle = "Selected countries; world male:female ratio = 1.44",
       x = NULL, y = "DALYs per 100,000 (2023)")

p6 <- (p6a | p6b) + plot_annotation(
  title = "Ambient air pollution: 116.8 million DALYs worldwide in 2023 (WHO GHE)",
  theme = theme(plot.title = element_text(face = "bold", size = 14))) +
  plot_layout(guides = "collect") & theme(legend.position = "bottom")
save_fig(p6, "fig6_air_pollution_dalys_2023.png", w = 12.5, h = 6.6)

cat("Figures written to", fig_dir, "\n")