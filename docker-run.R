port <- suppressWarnings(as.integer(Sys.getenv("PORT", "7860")))
if (is.na(port)) port <- 7860L
options(cranbrain.hosted = TRUE)

cranbrain::run_cranbrain_app(
  max_upload_mb = 200,
  host = "0.0.0.0",
  port = port,
  launch.browser = FALSE
)
