# DALY Burden of Disease in R: Life Tables, Years of Life Lost, HALE and Air-Pollution DALYs

**Disability-adjusted life years, built from first principles in base R: a Chiang life table, the years-of-life-lost (YLL) and years-lived-with-disability (YLD) identity, the classic discounting and age-weighting scenarios, a 185-country healthy-life-expectancy panel (2000–2023) from WHO GHE, and ambient air-pollution DALYs for 2023.**

[English](#english) | [中文](#中文)

![R](https://img.shields.io/badge/R-4.x-276DC3?logo=r&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
![Data](https://img.shields.io/badge/data-WHO%20GHE%20%2B%20World%20Bank-1b3a5c)
![Coverage](https://img.shields.io/badge/coverage-185%20countries%2C%202000--2023-2a9d8f)
![Checks](https://img.shields.io/badge/checks-52%20assertions-e9c46a)
[![Reproduce analysis](https://github.com/renguangxi202-glitch/daly-burden-analysis/actions/workflows/reproduce.yml/badge.svg)](https://github.com/renguangxi202-glitch/daly-burden-analysis/actions/workflows/reproduce.yml)

---

## English

### Overview

> **How many years of healthy life does a population lose — and where are they lost?**

The disability-adjusted life year combines **years of life lost** (YLL, premature mortality) and **years lived with disability** (YLD, morbidity):

\[
\text{DALY}(x) = \text{YLL}(x) + \text{YLD}(x), \qquad
\text{YLL}(x) = d_x \cdot e_x, \qquad
\text{YLD}(x) = P_x \cdot DW \cdot D
\]

where \(d_x\) is the number of deaths at age \(x\), \(e_x\) remaining life expectancy at age \(x\), \(P_x\) prevalence, \(DW\) a disability weight (0 = full health, 1 = death) and \(D\) duration. With 3% time discounting and the Murray–Lopez age weight \(w(a) = C a e^{-\beta a}\):

\[
\text{YLL}(x) = d_x \int_0^{e_x} C\,(x+a)\,e^{-\beta(x+a)}\,e^{-ra}\,da,
\qquad r = 0.03,\ \beta = 0.04,\ C = 0.1658
\]

The repository does three things, all reproducible with `Rscript R/run_all.R`:

1. **Builds DALYs from scratch** — a Chiang life table for an illustrative cohort of 100,000, then YLL, YLD and DALYs by age, with four weighting scenarios: no discounting/no age weighting (current GBD/GHE convention), 3% discounting only, age weighting only, and both.
2. **Measures the "disability gap" worldwide** — life expectancy (LE), healthy life expectancy (HALE) and the implied years lived with disability (LE − HALE) for **185 countries, 2000–2023** (WHO Global Health Estimates 2025 release): China and world trends, sex differences, ranking, quintiles of LE and the correlation between LE and the gap.
3. **Quantifies ambient air-pollution DALYs** — WHO's 2023 attributable DALYs for 185 countries, with uncertainty intervals, WHO regions, sex ratios and rates per 100,000.

### Data sources

| Source | Indicator | Content | Used for |
|---|---|---|---|
| WHO Global Health Observatory (OData API) | `WHOSIS_000001` | Life expectancy at birth, 2000–2023 | LE |
| WHO GHO | `WHOSIS_000002` | Healthy life expectancy (HALE) at birth, 2000–2023 | HALE, gap |
| WHO GHO | `AIR_7` | Ambient air pollution attributable DALYs, 2023 (all causes; with Low/High) | Air-pollution DALYs |
| World Bank API | `SP.POP.TOTL` | Total population, 2023 | Rates per 100,000, bubble sizes |

`R/00_download_data.R` pulls the raw CSVs into `data-raw/` (skipped if present); `data/` holds the cleaned analysis files. The script also validates that the five cause-specific AIR_7 components sum to the "all causes" total before keeping only the total.

### 1. Worked example: DALYs from a life table (`worked_example_scenarios.csv`)

Illustrative cohort of 100,000 with an illustrative mortality schedule (under-five mortality deliberately high, adult mortality rising with age), a linearly rising prevalence (2% → 18% by age 100) and a single disability weight of 0.25. Life expectancy at birth \(e_0 = 77.0\) years. **Parameters are illustrative and not a real country.**

| Scenario | YLL | YLD | DALYs | Change in YLL vs reference |
|---|---:|---:|---:|---:|
| No discounting, no age weighting (GBD/GHE convention) | 1,717,146 | 163,359 | 1,880,505 | — |
| 3% annual discounting only | 1,262,314 | 163,359 | 1,425,673 | −26.5% |
| Age weighting only (\(K = 1,\ \beta = 0.04,\ C = 0.1658\)) | 1,056,301 | 163,359 | 1,219,660 | −38.5% |
| 3% discounting + age weighting | 759,517 | 163,359 | 922,876 | −55.8% |

- **Discounting shrinks the value of deaths averted far in the future**, and age weighting does the same for older ages: together they cut YLL by more than half (755,000 years in this cohort). This is why GBD 2010 dropped both.
- YLL is **91.3%** of total DALYs here — with one 0.25 weight on a mild-to-moderate condition, mortality dominates, exactly as in real burden studies where YLD is a minority share.
- In the per-death view, discounting alone lowers YLL per death at age 0 from 77.0 to 30.0 years; age weighting alone gives the classic **early-childhood peak** (about 85 years at age 3), and adding discounting moves the peak to late childhood (around age 10).

![YLL and YLD by age group in the illustrative cohort](outputs/figures/fig1_worked_example_age_profile.png)

![YLL per death by age under four weighting schemes](outputs/figures/fig2_age_weighting_yll_by_age.png)

### 2. Life expectancy, HALE and the disability gap (`hale_china_trend.csv`, `hale_country_ranking_2023.csv`)

WHO GHE 2025 release, both sexes. The gap LE − HALE is interpreted as the **implied years lived with disability** under the GHE method.

| Year | China LE | China HALE | China gap | China healthy share | World LE | World HALE | World gap |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 2000 | 72.1 | 63.2 | 8.9 | 87.7% | 67.1 | 57.9 | 9.2 |
| 2005 | 74.0 | 64.9 | 9.1 | 87.7% | 68.9 | 59.4 | 9.5 |
| 2010 | 76.5 | 66.6 | 9.9 | 87.1% | 71.0 | 61.1 | 9.9 |
| 2015 | 77.8 | 67.6 | 10.2 | 86.9% | 72.5 | 62.3 | 10.2 |
| 2019 | 78.5 | 68.4 | 10.1 | 87.1% | 73.4 | 63.2 | 10.2 |
| 2020 | 78.6 | 68.6 | 10.0 | 87.3% | 72.7 | 62.4 | 10.3 |
| 2022 | 78.2 | 68.2 | 10.0 | 87.2% | 72.7 | 62.3 | 10.4 |
| 2023 | **77.9** | **68.0** | **9.9** | 87.3% | **73.3** | **62.8** | **10.5** |

- **China gained 5.8 years of LE but only 4.8 years of HALE** between 2000 and 2023: the disability gap widened from 8.9 to 9.9 years (+1.0), peaking at 10.2 in 2015 and edging down since.
- **Sex:** Chinese women live longer (LE 81.1 vs 75.0 in 2023) and also carry a larger disability gap (11.2 vs 8.8 years); both gaps rose since 2000 (women +1.2, men +0.7).
- **Across 185 countries in 2023**, the gap ranges from 7.0 years (Somalia) to 13.9 years (United States) and correlates strongly with LE: **r = 0.87**, slope ≈ 0.18 extra years of disability per extra year of life.
- **Quintiles of LE:** mean gap rises monotonically 8.67 → 9.34 → 10.27 → 11.19 → 12.17 years from the lowest to the highest LE quintile, while the healthy share slips from 86.19% to 85.16%.
- **Largest gaps** are high-income countries (United States 13.9, Australia and Canada 13.5, Kuwait 12.8, Netherlands 12.8, New Zealand 12.7, Costa Rica 12.7, Switzerland 12.6, Bahrain 12.6, UAE 12.5; the UK and France 12.5). **China's gap of 9.9 years ranks 108 of 185** — below the middle of the distribution, in part because HALE in China improved faster than in most countries.
- **Worldwide the gap rose from 9.2 to 10.5 years**; the 2020–2021 pandemic years reduced LE more than HALE, briefly narrowing the gap before it widened again.

![China and world LE, HALE and disability gap, 2000-2023](outputs/figures/fig3_china_le_hale_gap_trend.png)

![LE versus disability gap across 185 countries, 2023](outputs/figures/fig4_le_vs_disability_gap.png)

![Countries with the largest disability gap, 2023](outputs/figures/fig5_largest_disability_gap_2023.png)

### 3. Ambient air pollution attributable DALYs, 2023 (`air_pollution_top20_2023.csv`)

WHO GHE estimate for ambient (outdoor) particulate-matter pollution, all causes, both sexes, with 95% uncertainty intervals.

**Global: 116.8 million DALYs (UI 86.5–149.8 million)** — men 69.1 million, women 47.8 million, male:female ratio 1.44.

| Rank | Country | DALYs (millions) | 95% UI (millions) | Per 100,000 | Share of global | Male:female |
|---:|---|---:|---:|---:|---:|---:|
| 1 | India | 27.11 | 21.56–33.50 | 1,885 | 23.2% | 1.48 |
| 2 | China | 26.27 | 20.32–32.58 | 1,862 | 22.5% | 1.70 |
| 3 | Nigeria | 7.18 | 5.42–9.09 | 3,150 | 6.1% | 1.19 |
| 4 | Pakistan | 3.95 | 3.17–4.81 | 1,596 | 3.4% | 1.06 |
| 5 | Indonesia | 3.12 | 2.27–4.01 | 1,109 | 2.7% | 1.56 |
| 6 | Bangladesh | 2.78 | 2.22–3.44 | 1,620 | 2.4% | 1.31 |
| 7 | United States | 2.35 | 1.55–3.18 | 698 | 2.0% | 1.43 |
| 8 | DR Congo | 2.13 | 0.83–3.56 | 2,012 | 1.8% | 1.28 |
| 9 | Egypt | 2.06 | 1.60–2.54 | 1,801 | 1.8% | 1.54 |
| 10 | Brazil | 2.00 | 1.56–2.47 | 949 | 1.7% | 1.41 |

- **Two countries carry 45.7% of the global burden** (India + China); the top five carry 57.9% and the top ten 67.6%.
- **Rates tell a different story from totals:** Niger (3,317 per 100,000), Nigeria (3,150), Chad (3,389 globally), Guinea, Bulgaria, Somalia, Ukraine and Moldova have the highest population-adjusted rates — the Sahel and parts of Eastern Europe and Central Asia stand out — while China (1,862, rank 24) and India (1,885) sit close to the middle of the 185-country distribution.
- **Men bear more of the burden everywhere:** 59.1% of global DALYs, and in China 1.70 male DALYs per female (1,171 vs 691 per 100,000).
- **WHO regions:** Western Pacific 34.2 million, South-East Asia 32.9 million, Africa 20.8 million, Eastern Mediterranean 11.5 million, Europe 9.4 million, Americas 8.0 million.

![Air pollution attributable DALYs, 2023](outputs/figures/fig6_air_pollution_dalys_2023.png)

### Repository layout

```
daly-burden-analysis/
├── R/
│   ├── 00_download_data.R        # WHO GHO + World Bank downloads -> data-raw/
│   ├── 01_daly_functions.R       # life_table, yll, yld, daly_summary, age_standardised_rate
│   ├── 02_worked_example.R       # illustrative cohort: life table, YLL/YLD, 4 scenarios
│   ├── 03_hale_disability_gap.R  # 185-country LE/HALE panel, rankings, quintiles
│   ├── 04_air_pollution_dalys.R  # AIR_7 2023 DALYs, regions, top-20, sex
│   ├── 05_figures.R              # 6 figures
│   └── run_all.R                 # one-command pipeline
├── data-raw/                     # raw API downloads (git-ignored, re-created by 00)
├── data/                         # cleaned analysis data
├── outputs/tables/               # 12 CSV tables
├── outputs/figures/              # 6 PNG figures
├── tests/check_outputs.R         # 52 automated integrity checks
└── .github/workflows/reproduce.yml
```

### Reproduce

```bash
# install dependencies (once)
install.packages(c("httr", "jsonlite", "ggplot2", "patchwork"))

Rscript R/run_all.R          # ~1-2 min; downloads raw data on first run, then builds everything
Rscript tests/check_outputs.R
```

Requires R ≥ 4.1 and internet access on first run (WHO GHO OData and World Bank API). The CI workflow runs the same two commands on every push and uploads `outputs/` as an artifact.

### Limitations

- **The worked example is illustrative.** Its mortality schedule, prevalence and disability weight were chosen for teaching, not estimated from data; all totals are labelled as such.
- **LE − HALE is an approximation.** GHE computes HALE from age-specific prevalence of disability weights and severity distributions; the difference LE − HALE is a convenient summary of "years lived with disability" but is not itself an independent YLD estimate.
- **Age-standardisation and decomposition are not applied.** Comparisons are crude (all-ages) country figures; no age-standardised rates, no decomposition of gap changes into mortality vs morbidity.
- **Air pollution covers ambient particulate matter only** (`AIR_7`), not household air pollution or other risk factors; cause-specific components were not decomposed because the GHO API does not expose readable labels for the five `GHECAUSE` codes in this indicator.
- **Uncertainty is presented but not propagated** into the derived quantities (gaps, rankings, correlations).
- **Aggregate mismatch is possible.** Country figures are rounded to 1 decimal in the WHO API; rates per 100,000 use 2023 World Bank population denominators.

### References

1. Murray CJL, Lopez AD. *The Global Burden of Disease: A Comprehensive Assessment of Mortality and Disability from Diseases, Injuries, and Risk Factors in 1990 and Projected to 2020*. Harvard University Press; 1996.
2. Murray CJL, Acharya AK. Understanding DALYs. *J Health Econ*. 1997;16(6):703–730.
3. Chiang CL. *The Life Table and Its Applications*. Krieger; 1984.
4. Murray CJL, et al. GBD 2010: design, definitions, and metrics. *Lancet*. 2012;380(9859):2063–2066.
5. World Health Organization. *Global Health Estimates 2025: Life expectancy, HALE and leading causes of death and disability, 2000–2023*. Geneva: WHO; 2025. https://www.who.int/data/global-health-estimates
6. GBD 2019 Risk Factors Collaborators. Global burden of 87 risk factors in 204 countries and territories, 1990–2019. *Lancet*. 2020;396(10258):1223–1249.
7. World Bank. World Development Indicators: Population, total (SP.POP.TOTL). https://data.worldbank.org

---

## 中文

### 项目简介

> **一个人群到底损失了多少「健康寿命」？损失又发生在哪里？**

DALY（伤残调整生命年）把**早死造成的寿命损失（YLL）**与**残疾/失能造成的健康寿命损失（YLD）**相加：

\[
\text{DALY}(x) = \text{YLL}(x) + \text{YLD}(x), \qquad
\text{YLL}(x) = d_x \cdot e_x, \qquad
\text{YLD}(x) = P_x \cdot DW \cdot D
\]

其中 \(d_x\) 为年龄 \(x\) 的死亡人数，\(e_x\) 为该年龄的余寿，\(P_x\) 为患病率，\(DW\) 为伤残权重（0 = 完全健康，1 = 死亡），\(D\) 为病程。若考虑 3% 贴现与 Murray–Lopez 年龄权重 \(w(a) = C a e^{-\beta a}\)：

\[
\text{YLL}(x) = d_x \int_0^{e_x} C\,(x+a)\,e^{-\beta(x+a)}\,e^{-ra}\,da,
\qquad r = 0.03,\ \beta = 0.04,\ C = 0.1658
\]

本仓库做三件事，全部可用 `Rscript R/run_all.R` 一键复现：

1. **从零计算 DALY** —— 对 10 万人的示意出生队列编制 Chiang 生命表，按年龄计算 YLL、YLD 与 DALY，并对比四种加权方案：无贴现无年龄权重（现行 GBD/GHE 口径）、仅 3% 贴现、仅年龄权重、两者并用。
2. **测度全球「失能缺口」** —— 基于 WHO《全球健康估计 2025》计算 **185 个国家、2000–2023 年**的预期寿命（LE）、健康预期寿命（HALE）及其差值（LE − HALE，隐含的带残存活年数）：中国与世界趋势、性别差异、排名、LE 五分位以及 LE 与缺口的相关系数。
3. **核算环境空气污染归因 DALY** —— WHO 2023 年 185 个国家的归因 DALY，含不确定性区间、WHO 区域、性别比与每 10 万人率。

### 数据来源

| 来源 | 指标 | 内容 | 用途 |
|---|---|---|---|
| WHO 全球卫生观察站（OData API） | `WHOSIS_000001` | 出生时预期寿命，2000–2023 | LE |
| WHO GHO | `WHOSIS_000002` | 出生时健康预期寿命（HALE），2000–2023 | HALE、缺口 |
| WHO GHO | `AIR_7` | 2023 年环境空气污染归因 DALY（全因；含 Low/High） | 空气污染 DALY |
| 世界银行 API | `SP.POP.TOTL` | 2023 年总人口 | 每 10 万人率、气泡大小 |

`R/00_download_data.R` 会把原始 CSV 下载到 `data-raw/`（已存在则跳过），`data/` 为清洗后的分析数据。脚本会先校验 AIR_7 的五个分因之和等于「全因」合计，再只保留合计。

### 1. 算例：从生命表到 DALY（`worked_example_scenarios.csv`）

10 万人示意队列：死亡率曲线为示意值（刻意抬高 5 岁以下死亡），患病率随年龄线性上升（2% → 100 岁 18%），统一伤残权重 0.25；出生时预期寿命 \(e_0 = 77.0\) 岁。**参数仅作示意，不代表任何真实国家。**

| 情景 | YLL | YLD | DALY | YLL 相对基准变化 |
|---|---:|---:|---:|---:|
| 无贴现、无年龄权重（GBD/GHE 口径） | 1,717,146 | 163,359 | 1,880,505 | — |
| 仅 3% 年贴现 | 1,262,314 | 163,359 | 1,425,673 | −26.5% |
| 仅年龄权重（\(K = 1,\ \beta = 0.04,\ C = 0.1658\)） | 1,056,301 | 163,359 | 1,219,660 | −38.5% |
| 3% 贴现 + 年龄权重 | 759,517 | 163,359 | 922,876 | −55.8% |

- **贴现压低「远期」避免死亡的价值，年龄权重压低老年阶段的价值**：二者叠加使 YLL 减少一半以上（本队列约 75.5 万年）。这正是 GBD 2010 取消两者的原因。
- 本算例中 YLL 占 DALY 的 **91.3%** —— 单一 0.25 的中度伤残权重下，死亡主导总负担；真实疾病负担研究中 YLD 也通常只占少数。
- 从「每例死亡」看：仅贴现使 0 岁死亡的 YLL 从 77.0 年降到 30.0 年；仅年龄权重呈现经典的**幼儿期高峰**（3 岁约 85 年）；叠加贴现后高峰移到儿童晚期（约 10 岁）。

![示意队列各年龄组 YLL 与 YLD](outputs/figures/fig1_worked_example_age_profile.png)

![四种加权方案下各年龄每例死亡的 YLL](outputs/figures/fig2_age_weighting_yll_by_age.png)

### 2. 预期寿命、HALE 与失能缺口（`hale_china_trend.csv`、`hale_country_ranking_2023.csv`）

WHO GHE 2025 版，男女合计。LE − HALE 差值按 GHE 口径理解为**隐含的带残存活年数**。

| 年份 | 中国 LE | 中国 HALE | 中国缺口 | 中国健康占比 | 世界 LE | 世界 HALE | 世界缺口 |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 2000 | 72.1 | 63.2 | 8.9 | 87.7% | 67.1 | 57.9 | 9.2 |
| 2005 | 74.0 | 64.9 | 9.1 | 87.7% | 68.9 | 59.4 | 9.5 |
| 2010 | 76.5 | 66.6 | 9.9 | 87.1% | 71.0 | 61.1 | 9.9 |
| 2015 | 77.8 | 67.6 | 10.2 | 86.9% | 72.5 | 62.3 | 10.2 |
| 2019 | 78.5 | 68.4 | 10.1 | 87.1% | 73.4 | 63.2 | 10.2 |
| 2020 | 78.6 | 68.6 | 10.0 | 87.3% | 72.7 | 62.4 | 10.3 |
| 2022 | 78.2 | 68.2 | 10.0 | 87.2% | 72.7 | 62.3 | 10.4 |
| 2023 | **77.9** | **68.0** | **9.9** | 87.3% | **73.3** | **62.8** | **10.5** |

- 2000–2023 年中国**预期寿命增加 5.8 年，但健康预期寿命只增加 4.8 年**：失能缺口由 8.9 年扩大至 9.9 年（+1.0），2015 年见顶 10.2 年后略有回落。
- **性别**：2023 年中国女性活得更长（LE 81.1 对男性 75.0），失能缺口也更大（11.2 对 8.8 年）；与 2000 年相比，女性缺口 +1.2 年、男性 +0.7 年。
- **2023 年 185 国横截面**：缺口从 7.0 年（索马里）到 13.9 年（美国），与预期寿命高度正相关：**r = 0.87**，斜率约 0.18 —— 预期寿命每多 1 年，带残存活年数平均多 0.18 年。
- **按 LE 五分位**：从最低到最高五分位，平均缺口单调上升 8.67 → 9.34 → 10.27 → 11.19 → 12.17 年，健康占比则由 86.19% 降到 85.16%。
- **缺口最大的国家**多为高收入国家（美国 13.9，澳大利亚、加拿大 13.5，科威特 12.8，荷兰 12.8，新西兰 12.7，哥斯达黎加 12.7，瑞士 12.6，巴林 12.6，阿联酋 12.5；英国、法国 12.5）。**中国缺口 9.9 年，排 185 国第 108 位**，处于中位偏下 —— 部分原因是中国的 HALE 改善快于多数国家。
- **全球缺口由 9.2 年升至 10.5 年**；2020–2021 年大流行使 LE 降幅大于 HALE，缺口一度收窄，随后再度扩大。

![中国与世界 LE、HALE 及失能缺口趋势](outputs/figures/fig3_china_le_hale_gap_trend.png)

![2023 年 185 国 LE 与失能缺口散点](outputs/figures/fig4_le_vs_disability_gap.png)

![2023 年失能缺口最大的国家](outputs/figures/fig5_largest_disability_gap_2023.png)

### 3. 环境空气污染归因 DALY（2023，`air_pollution_top20_2023.csv`）

WHO GHE 对环境（室外）颗粒物污染的估计，全因、男女合计，附 95% 不确定性区间。

**全球 1.168 亿 DALY（UI 0.865–1.498 亿）** —— 男性 6,905 万、女性 4,780 万，男女比 1.44。

| 排名 | 国家 | DALY（百万） | 95% UI（百万） | 每 10 万 | 占全球 | 男女比 |
|---:|---|---:|---:|---:|---:|---:|
| 1 | 印度 | 27.11 | 21.56–33.50 | 1,885 | 23.2% | 1.48 |
| 2 | 中国 | 26.27 | 20.32–32.58 | 1,862 | 22.5% | 1.70 |
| 3 | 尼日利亚 | 7.18 | 5.42–9.09 | 3,150 | 6.1% | 1.19 |
| 4 | 巴基斯坦 | 3.95 | 3.17–4.81 | 1,596 | 3.4% | 1.06 |
| 5 | 印度尼西亚 | 3.12 | 2.27–4.01 | 1,109 | 2.7% | 1.56 |
| 6 | 孟加拉国 | 2.78 | 2.22–3.44 | 1,620 | 2.4% | 1.31 |
| 7 | 美国 | 2.35 | 1.55–3.18 | 698 | 2.0% | 1.43 |
| 8 | 刚果（金） | 2.13 | 0.83–3.56 | 2,012 | 1.8% | 1.28 |
| 9 | 埃及 | 2.06 | 1.60–2.54 | 1,801 | 1.8% | 1.54 |
| 10 | 巴西 | 2.00 | 1.56–2.47 | 949 | 1.7% | 1.41 |

- **两国占全球 45.7%**（印度 + 中国）；前五国 57.9%，前十国 67.6%。
- **看率则完全不同**：尼日尔（每 10 万 3,317）、尼日利亚（3,150）、乍得（3,389，全球最高）、几内亚、保加利亚、索马里、乌克兰、摩尔多瓦等人均负担最高 —— 萨赫勒地带及东欧、中亚部分地区突出；中国（1,862，第 24 位）与印度（1,885）在 185 国中处于中游。
- **男性负担处处高于女性**：占全球 59.1%；中国男性每 10 万 1,171、女性 691，男女比 1.70。
- **WHO 区域**：西太平洋 3,420 万、东南亚 3,290 万、非洲 2,080 万、东地中海 1,150 万、欧洲 940 万、美洲 800 万。

![2023 年环境空气污染归因 DALY](outputs/figures/fig6_air_pollution_dalys_2023.png)

### 目录结构

```
daly-burden-analysis/
├── R/
│   ├── 00_download_data.R        # 下载 WHO GHO 与世行数据 -> data-raw/
│   ├── 01_daly_functions.R       # life_table、yll、yld、daly_summary、age_standardised_rate
│   ├── 02_worked_example.R       # 示意队列：生命表、YLL/YLD、四种情景
│   ├── 03_hale_disability_gap.R  # 185 国 LE/HALE 面板、排名、五分位
│   ├── 04_air_pollution_dalys.R  # AIR_7 2023 DALY、区域、前 20、性别
│   ├── 05_figures.R              # 6 张图
│   └── run_all.R                 # 一键运行
├── data-raw/                     # API 原始下载（git 忽略，由 00 重建）
├── data/                         # 清洗后的分析数据
├── outputs/tables/               # 12 张 CSV 表
├── outputs/figures/              # 6 张 PNG 图
├── tests/check_outputs.R         # 52 项自动完整性检查
└── .github/workflows/reproduce.yml
```

### 复现

```bash
# 一次性安装依赖
install.packages(c("httr", "jsonlite", "ggplot2", "patchwork"))

Rscript R/run_all.R          # 约 1–2 分钟；首次运行会下载原始数据，随后重建全部结果
Rscript tests/check_outputs.R
```

需要 R ≥ 4.1，首次运行需要联网（WHO GHO OData 与世界银行 API）。CI 工作流在每次推送时执行同样两条命令，并把 `outputs/` 作为 artifact 上传。

### 局限性

- **算例为示意。** 其死亡曲线、患病率与伤残权重均为教学而设，并非来自数据；所有合计值均已标注为示意。
- **LE − HALE 只是近似。** GHE 的 HALE 由分年龄失能患病率与严重度分布计算；LE − HALE 是「带残存活年数」的便捷概括，本身并不是独立的 YLD 估计。
- **未做年龄标化与分解。** 国家比较为粗率（全年龄）；没有年龄标化率，也没有把缺口变化分解为死亡与失能两部分。
- **空气污染仅含室外颗粒物**（`AIR_7`），不含室内空气污染或其他危险因素；GHO API 未给出该指标下 5 个 `GHECAUSE` 分因代码的可读标签，故未做分因分解。
- **不确定性仅展示、未传播**到派生量（缺口、排名、相关系数）。
- **汇总可能略有出入。** WHO API 国家数值保留 1 位小数；每 10 万人率使用 2023 年世界银行人口作分母。

### 参考文献

1. Murray CJL, Lopez AD. *The Global Burden of Disease: A Comprehensive Assessment of Mortality and Disability from Diseases, Injuries, and Risk Factors in 1990 and Projected to 2020*. Harvard University Press; 1996.
2. Murray CJL, Acharya AK. Understanding DALYs. *J Health Econ*. 1997;16(6):703–730.
3. Chiang CL. *The Life Table and Its Applications*. Krieger; 1984.
4. Murray CJL, et al. GBD 2010: design, definitions, and metrics. *Lancet*. 2012;380(9859):2063–2066.
5. World Health Organization. *Global Health Estimates 2025: Life expectancy, HALE and leading causes of death and disability, 2000–2023*. Geneva: WHO; 2025. https://www.who.int/data/global-health-estimates
6. GBD 2019 Risk Factors Collaborators. Global burden of 87 risk factors in 204 countries and territories, 1990–2019. *Lancet*. 2020;396(10258):1223–1249.
7. World Bank. World Development Indicators: Population, total (SP.POP.TOTL). https://data.worldbank.org

---

### Related projects

- [`ldct-lung-screening-cea`](https://github.com/renguangxi202-glitch/ldct-lung-screening-cea) — cost-effectiveness of annual low-dose CT lung-cancer screening.
- [`partitioned-survival-cea`](https://github.com/renguangxi202-glitch/partitioned-survival-cea) — partitioned survival model for adjuvant colon-cancer therapy.
- [`seir-vaccination-sim`](https://github.com/renguangxi202-glitch/seir-vaccination-sim) — SEIR infectious-disease dynamics with vaccination scenarios.
- [`nhefs-smoking-cessation-causal`](https://github.com/renguangxi202-glitch/nhefs-smoking-cessation-causal) — target-trial emulation with nine causal estimators.
- [`nhanes-sleep-hypertension`](https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension) — survey-weighted NHANES epidemiology.
- [`bcg-meta-analysis`](https://github.com/renguangxi202-glitch/bcg-meta-analysis) — meta-analysis of BCG vaccine efficacy.