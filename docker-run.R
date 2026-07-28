port <- suppressWarnings(as.integer(Sys.getenv("PORT", "7860")))
if (is.na(port)) port <- 7860L
options(cranbrain.hosted = TRUE)

cranbrain::run_cranbrain_app(
  max_upload_mb = 25,
  max_check_seconds = 120,
  max_archive_entries = 5000,
  max_extracted_mb = 100,
  host = "0.0.0.0",
  port = port,
  launch.browser = FALSE
)
