# Launch the cranbrain Shiny app

Opens a local Shiny interface for uploading or selecting an R package
source tarball or directory, reviewing knowledge-based findings, and
running `R CMD check` in a cancellable background process with a live
log.

## Usage

``` r
run_cranbrain_app(max_upload_mb = 200, ...)
```

## Arguments

- max_upload_mb:

  Maximum Shiny upload size in megabytes. The previous
  `shiny.maxRequestSize` option is restored when the app exits.

- ...:

  Arguments passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

## Value

No return value. The function is called for its side effect of launching
a Shiny application.

## Details

Requires the suggested shiny and callr packages.

## Examples

``` r
if (interactive()) {
  run_cranbrain_app()
}
```
