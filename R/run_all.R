# ============================================================================
# run_all.R — reproduce the whole DALY project from raw downloads to figures
#
# Run from the repository root:   Rscript R/run_all.R
# Each step runs in a fresh R process so that steps cannot leak objects.
# Raw data are downloaded into data-raw/ on first run (skipped if present).
# ============================================================================

scripts <- sort(list.files("R", pattern = "^[0-9]{2}_.*\\.R$", full.names = TRUE))
if (length(scripts) == 0) stop("No R scripts found in R/ — run this from the repository root.")

rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")

for (script_path in scripts) {
  cat("\n====================", script_path, "====================\n")
  status <- system2(rscript, shQuote(script_path))
  if (!identical(as.integer(status), 0L)) {
    stop("Step failed (exit code ", status, "): ", script_path)
  }
}

cat("\nAll steps completed.\n")