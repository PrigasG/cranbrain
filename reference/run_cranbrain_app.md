# Launch the cranbrain Shiny app

Opens a local Shiny interface for uploading or selecting an R package
source tarball or directory, reviewing knowledge-based findings, and
running `R CMD check` in a cancellable background process with a live
log.

## Usage

``` r
run_cranbrain_app(
  max_upload_mb = 200,
  max_check_seconds = Inf,
  max_archive_entries = 20000,
  max_extracted_mb = 1000,
  ...
)
```

## Arguments

- max_upload_mb:

  Maximum Shiny upload size in megabytes. The previous
  `shiny.maxRequestSize` option is restored when the app exits.

- max_check_seconds:

  Maximum elapsed time for one hosted check. Use `Inf` for no automatic
  timeout.

- max_archive_entries:

  Maximum number of entries accepted in an uploaded source archive.

- max_extracted_mb:

  Maximum total extracted archive size in megabytes.

- ...:

  Arguments passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

## Value

No return value. The function is called for its side effect of launching
a Shiny application.

## Details

Requires the suggested shiny and callr packages. When
`options(cranbrain.hosted = TRUE)` is set, the interface accepts
uploaded tarballs for static knowledge checks only; formal checks and
server-local paths are disabled.

## Examples

``` r
if (interactive()) {
  run_cranbrain_app()
}
```
