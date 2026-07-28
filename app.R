options(
  shiny.maxRequestSize = 25 * 1024^2,
  cranbrain.source_root = normalizePath(".", winslash = "/", mustWork = TRUE),
  cranbrain.hosted = TRUE,
  cranbrain.max_archive_mb = 25,
  cranbrain.max_archive_entries = 5000,
  cranbrain.max_extracted_mb = 100,
  cranbrain.max_check_seconds = 120
)

if (!requireNamespace("pkgload", quietly = TRUE)) {
  stop("The hosted app requires the 'pkgload' package.", call. = FALSE)
}

pkgload::load_all(".", quiet = TRUE)
source("inst/cranbrain-app/app.R", local = TRUE)$value
