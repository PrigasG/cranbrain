#' Launch the cranbrain Shiny app
#'
#' Opens a local Shiny interface for uploading or selecting an R package source
#' tarball or directory, reviewing knowledge-based findings, and running
#' `R CMD check` in a cancellable background process with a live log.
#'
#' Requires the suggested \pkg{shiny} and \pkg{callr} packages.
#' When `options(cranbrain.hosted = TRUE)` is set, the interface accepts
#' uploaded tarballs for static knowledge checks only; formal checks and
#' server-local paths are disabled.
#'
#' @param max_upload_mb Maximum Shiny upload size in megabytes. The previous
#'   `shiny.maxRequestSize` option is restored when the app exits.
#' @param max_check_seconds Maximum elapsed time for one hosted check. Use
#'   `Inf` for no automatic timeout.
#' @param max_archive_entries Maximum number of entries accepted in an
#'   uploaded source archive.
#' @param max_extracted_mb Maximum total extracted archive size in megabytes.
#' @param ... Arguments passed to [shiny::runApp()].
#'
#' @return No return value. The function is called for its side effect of
#' launching a Shiny application.
#' @examples
#' if (interactive()) {
#'   run_cranbrain_app()
#' }
#' @export
run_cranbrain_app <- function(max_upload_mb = 200,
                              max_check_seconds = Inf,
                              max_archive_entries = 20000,
                              max_extracted_mb = 1000,
                              ...) {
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
  limits <- list(
    max_check_seconds = max_check_seconds,
    max_archive_entries = max_archive_entries,
    max_extracted_mb = max_extracted_mb
  )
  invalid <- vapply(limits, function(value) {
    length(value) != 1L || is.na(value) || !is.numeric(value) || value <= 0
  }, logical(1L))
  if (any(invalid)) {
    stop(
      "`max_check_seconds`, `max_archive_entries`, and `max_extracted_mb` ",
      "must each be one positive number.",
      call. = FALSE
    )
  }
  old <- options(
    shiny.maxRequestSize = max_upload_mb * 1024^2,
    cranbrain.max_archive_mb = max_upload_mb,
    cranbrain.max_archive_entries = max_archive_entries,
    cranbrain.max_extracted_mb = max_extracted_mb,
    cranbrain.max_check_seconds = max_check_seconds
  )
  on.exit(options(old), add = TRUE)
  shiny::runApp(app_dir, ...)
}
