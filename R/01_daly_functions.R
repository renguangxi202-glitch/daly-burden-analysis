# ============================================================================
# 01_daly_functions.R
# Core functions for Disability-Adjusted Life Year (DALY) calculations.
#
#   life_table()            abridged life table from age-specific mortality rates
#   yll()                   years of life lost (YLL) from deaths and remaining
#                           life expectancy; optional discounting and the
#                           historical GBD age-weighting function
#   yld()                   years lived with disability (YLD) from prevalence,
#                           disability weight and duration
#   daly_summary()          YLL + YLD = DALY with component shares
#
# Conventions follow the Global Burden of Disease (GBD) / WHO Global Health
# Estimates (GHE): YLL = deaths x remaining life expectancy at the age of death;
# YLD = prevalence x disability weight (or incidence x duration x weight).
# Discounting (r, e.g. 3% per year) and age weighting (K, beta, C) are optional
# and OFF by default, matching current GBD/GHE practice.
# ============================================================================

## --- Abridged life table ------------------------------------------------------
# age_low, age_high: interval bounds (last interval open-ended, age_high = Inf)
# mx: age-specific mortality rate (deaths / person-years)
# nax: average years lived in the interval by those who die in it.
#      Default: a0 = 0.3 (under 1), a1 = 1.5 (1-4), a = n/2 otherwise (Chiang).
life_table <- function(age_low, age_high, mx, nax = NULL) {
  k <- length(mx)
  if (length(age_low) != k || length(age_high) != k) stop("lengths of age_low, age_high, mx must match")
  open <- is.infinite(age_high)
  if (any(open[-k])) stop("only the last interval may be open-ended")
  n <- age_high - age_low
  if (is.null(nax)) {
    nax <- ifelse(n == 1, 0.3, ifelse(n == 4, 1.5, n / 2))
    nax[open] <- NA
  }
  nqx <- rep(NA_real_, k)
  for (i in seq_len(k)) {
    if (open[i]) {
      nqx[i] <- 1
    } else if (i == 1 && age_low[i] == 0) {
      nqx[i] <- 1 - exp(-n[i] * mx[i])     # a0 = 0.3 with constant hazard in [0,1)
    } else {
      nqx[i] <- n[i] * mx[i] / (1 + (n[i] - nax[i]) * mx[i])
    }
  }
  lx <- numeric(k + 1)
  lx[1] <- 1
  for (i in seq_len(k)) lx[i + 1] <- lx[i] * (1 - nqx[i])
  dx <- lx[1:k] - lx[2:(k + 1)]
  nLx <- numeric(k)
  for (i in seq_len(k)) {
    if (open[i]) {
      nLx[i] <- if (mx[i] > 0) lx[i] / mx[i] else 0
    } else {
      nLx[i] <- n[i] * lx[i + 1] + nax[i] * dx[i]
    }
  }
  Tx <- rev(cumsum(rev(nLx)))
  ex <- Tx / lx[1:k]
  data.frame(age_low = age_low, age_high = age_high, n = n,
             mx = mx, nax = nax, nqx = nqx, lx = lx[1:k], dx = dx,
             nLx = nLx, Tx = Tx, ex = ex)
}

## --- Years of life lost (YLL) -------------------------------------------------
# deaths: number of deaths at each age (vector) or total deaths
# ex:     remaining life expectancy at that age (years)
# r:      annual discount rate (e.g. 0.03); 0 = no discounting
# K:      age-weighting modulation factor (1 = age weighting on, 0 = off)
# beta, C: age-weighting parameters of Murray & Lopez (1994): beta = 0.04, C = 0.1658
# age:    exact age at death (required only if K > 0)
yll <- function(deaths, ex, r = 0, K = 0, beta = 0.04, C = 0.1658, age = NULL) {
  if (length(ex) == 1) ex <- rep(ex, length(deaths))
  if (any(deaths < 0)) stop("deaths must be non-negative")
  if (r == 0) {
    base <- deaths * ex
  } else {
    base <- deaths * (1 - exp(-r * ex)) / r       # continuous discounting
  }
  if (K == 0) return(base)
  if (is.null(age)) stop("age is required when age weighting is used (K > 0)")
  if (length(age) == 1) age <- rep(age, length(deaths))
  g <- beta + r
  int_term <- age * (1 - exp(-g * ex)) / g + (1 - exp(-g * ex) * (1 + g * ex)) / g^2
  deaths * K * C * exp(-beta * age) * int_term
}

## --- Years lived with disability (YLD) ---------------------------------------
# prevalence: cases at a point in time; dw: disability weight in (0, 1];
# duration: average years lived with the condition (use 1 for point prevalence
#           in a one-year period; incidence * duration gives the same result)
yld <- function(prevalence, dw, duration = 1) {
  if (any(dw < 0 | dw > 1)) stop("disability weights must lie in [0, 1]")
  prevalence * dw * duration
}

## --- DALY = YLL + YLD ---------------------------------------------------------
daly_summary <- function(yll, yld) {
  daly <- yll + yld
  data.frame(YLL = sum(yll), YLD = sum(yld), DALY = sum(daly),
             YLL_share = if (sum(daly) > 0) sum(yll) / sum(daly) else NA_real_,
             YLD_share = if (sum(daly) > 0) sum(yld) / sum(daly) else NA_real_) |>
    as.list() |> as.data.frame()
}

## --- Convenience: age-standardised rate --------------------------------------
# Age-standardised rate per 100,000 using a standard population weights vector
age_standardised_rate <- function(rate, std_pop) {
  if (length(rate) != length(std_pop)) stop("rate and std_pop must have the same length")
  sum(rate * std_pop) / sum(std_pop)
}