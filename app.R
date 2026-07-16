options(
  shiny.maxRequestSize = 200 * 1024^2,
  cranbrain.source_root = normalizePath(".", winslash = "/", mustWork = TRUE),
  cranbrain.hosted = TRUE
)

if (!requireNamespace("pkgload", quietly = TRUE)) {
  stop("The hosted app requires the 'pkgload' package.", call. = FALSE)
}

pkgload::load_all(".", quiet = TRUE)
source("inst/cranbrain-app/app.R", local = TRUE)$value
