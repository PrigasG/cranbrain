#' Launch the cranbrain Shiny app
#'
#' Opens a local Shiny interface for uploading or selecting an R package source
#' tarball or directory, reviewing knowledge-based findings, and running
#' `R CMD check` in a cancellable background process with a live log.
#'
#' Requires the suggested \pkg{shiny} and \pkg{callr} packages.
#'
#' @param max_upload_mb Maximum Shiny upload size in megabytes. The previous
#'   `shiny.maxRequestSize` option is restored when the app exits.
#' @param ... Arguments passed to [shiny::runApp()].
#'
#' @return No return value. The function is called for its side effect of
#' launching a Shiny application.
#' @examples
#' if (interactive()) {
#'   run_cranbrain_app()
#' }
#' @export
run_cranbrain_app <- function(max_upload_mb = 200, ...) {
  for (needed in c("shiny", "callr")) {
    if (!requireNamespace(needed, quietly = TRUE)) {
      stop(
        "The cranbrain app requires the '", needed, "' package. ",
        "Install it with install.packages(\"", needed, "\").",
        call. = FALSE
      )
    }
  }
  app_dir <- system.file("cranbrain-app", package = "cranbrain")
  if (!nzchar(app_dir)) {
    stop("Could not find the bundled cranbrain Shiny app.", call. = FALSE)
  }
  if (length(max_upload_mb) != 1L || is.na(max_upload_mb) ||
      !is.numeric(max_upload_mb) || max_upload_mb <= 0) {
    stop("`max_upload_mb` must be one positive number.", call. = FALSE)
  }
  old <- options(shiny.maxRequestSize = max_upload_mb * 1024^2)
  on.exit(options(old), add = TRUE)
  shiny::runApp(app_dir, ...)
}
