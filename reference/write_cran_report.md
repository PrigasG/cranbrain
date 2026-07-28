# Write a CRAN preflight report

Writes a Markdown or JSON report suitable for local review or inclusion
in continuous integration artifacts. The JSON output uses a stable
`schema_version` and includes each finding's dismissal guidance and
suppression disposition, so downstream tooling can distinguish active
findings from reviewed ones. The packaged JSON Schema is available from
`system.file("schema", "cranbrain-report-v2.schema.json", package = "cranbrain")`.

## Usage

``` r
write_cran_report(report, file = "cranbrain-report.md", format = NULL)
```

## Arguments

- report:

  A report returned by
  [`cran_check()`](https://prigasg.github.io/cranbrain/reference/cran_check.md).

- file:

  Output file path.

- format:

  `"markdown"` or `"json"`. Defaults to `"json"` when `file` ends in
  `.json`, otherwise `"markdown"`.

## Value

The normalized output path, invisibly.

## Examples

``` r
pkg <- tempfile("report-pkg-")
dir.create(pkg, recursive = TRUE)
writeLines(
  c(
    "Package: demo",
    "Title: A Demonstration Package",
    "Version: 0.0.1",
    "Authors@R: person('A', 'B', email = 'a@example.com',",
    "    role = c('aut', 'cre'))",
    "Description: Shows report output. Nothing more.",
    "License: MIT + file LICENSE"
  ),
  file.path(pkg, "DESCRIPTION")
)
report <- cran_check(pkg)
output <- tempfile(fileext = ".json")
write_cran_report(report, output)
unlink(c(output, pkg), recursive = TRUE)
```
