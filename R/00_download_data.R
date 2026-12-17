# ============================================================================
# 00_download_data.R
# Download the public data used in this project (skips files that already exist):
#   - WHO Global Health Observatory (GHO) OData API:
#       WHOSIS_000001  Life expectancy at birth (years), 2000-2023
#       WHOSIS_000002  Healthy life expectancy (HALE) at birth (years), 2000-2023
#       AIR_7          Ambient air pollution attributable DALYs, 2023
#   - World Bank API: SP.POP.TOTL, total population 2023
# Files are written to data-raw/ (not tracked by git; re-created on demand).
# Run from the repository root:   Rscript R/00_download_data.R
# ============================================================================

suppressPackageStartupMessages({
  library(httr)
  library(jsonlite)
})

raw_dir <- "data-raw"
dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)

## --- GHO OData helper ---------------------------------------------------------
get_gho <- function(code, select = NULL, filt = NULL) {
  q <- list()
  if (!is.null(filt))   q[["$filter"]] <- filt
  if (!is.null(select)) q[["$select"]] <- select
  r <- httr::GET(paste0("https://ghoapi.azureedge.net/api/", code), query = q,
                 httr::timeout(180))
  httr::stop_for_status(r)
  js <- jsonlite::fromJSON(httr::content(r, "text", encoding = "UTF-8"),
                           simplifyDataFrame = TRUE)
  js$value
}

gho_file <- function(code, target, select) {
  path <- file.path(raw_dir, target)
  if (file.exists(path)) {
    message("Already present: ", path)
    return(invisible(FALSE))
  }
  message("Downloading ", code, " ...")
  d <- get_gho(code, select = select)
  write.csv(d, path, row.names = FALSE)
  message("  saved ", nrow(d), " rows -> ", path)
  invisible(TRUE)
}

sel_le <- "SpatialDim,SpatialDimType,ParentLocationCode,TimeDim,Dim1,NumericValue"
gho_file("WHOSIS_000001", "whosis_life_expectancy.csv", sel_le)
gho_file("WHOSIS_000002", "whosis_hale.csv", sel_le)
gho_file("AIR_7", "air_7_ambient_air_pollution_dalys.csv",
         "SpatialDim,SpatialDimType,ParentLocationCode,TimeDim,Dim1,Dim2,NumericValue,Low,High")

## --- World Bank population 2023 ----------------------------------------------
wb_path <- file.path(raw_dir, "wb_population_2023.csv")
if (file.exists(wb_path)) {
  message("Already present: ", wb_path)
} else {
  message("Downloading World Bank SP.POP.TOTL 2023 ...")
  rows <- list()
  page <- 1
  repeat {
    u <- sprintf("https://api.worldbank.org/v2/country/all/indicator/SP.POP.TOTL?date=2023&format=json&per_page=300&page=%d", page)
    js <- jsonlite::fromJSON(httr::content(httr::GET(u, httr::timeout(120)), "text", encoding = "UTF-8"),
                             simplifyDataFrame = TRUE)
    d <- js[[2]]
    rows[[page]] <- data.frame(iso3 = d$countryiso3code, name = d$country$value,
                               pop = d$value, stringsAsFactors = FALSE)
    if (page >= as.integer(js[[1]]$pages)) break
    page <- page + 1
  }
  wb <- do.call(rbind, rows)
  # World Bank "country" metadata: region id is "NA" for aggregates -> keep economies only
  meta_url <- "https://api.worldbank.org/v2/country?format=json&per_page=400"
  meta <- jsonlite::fromJSON(httr::content(httr::GET(meta_url, httr::timeout(120)), "text", encoding = "UTF-8"),
                             simplifyDataFrame = TRUE)[[2]]
  reg <- data.frame(iso3 = meta$id, region_id = meta$region$id, stringsAsFactors = FALSE)
  wb <- merge(wb, reg, by = "iso3", all.x = TRUE)
  wb <- wb[!is.na(wb$region_id) & wb$region_id != "NA" & !is.na(wb$pop), c("iso3", "name", "pop")]
  write.csv(wb, wb_path, row.names = FALSE)
  message("  saved ", nrow(wb), " economies -> ", wb_path)
}

message("Raw data ready in ", raw_dir, "/")