# Read a cranbrain suppression file

Reads `.cranbrain`, a Debian Control Format (DCF) file at the package
root that records reviewed, deliberately dismissed findings. Each record
is separated by a blank line:

## Usage

``` r
cran_suppressions(path = ".")
```

## Arguments

- path:

  Path to a package source directory.

## Value

A data frame with one row per suppression and columns `rule`, `file`,
`evidence`, `reason`, `expires`, `expired`, and `active`. Returns a
zero-row data frame when no suppression file exists.

## Details

    Rule: CB-CODE-003
    File: R/geocode-report.R
    Evidence: cat(title
    Reason: Output is used exclusively by print.locatr_report().
    Expires: 2027-01-01

`Rule` and `Reason` are required. `File` is an optional path glob
matched against the finding location (so `tests/testthat/*` suppresses
an idiom across all test files). `Evidence` is an optional substring
matched against the finding's evidence after collapsing whitespace,
which keeps suppressions stable across reformatting; line numbers are
deliberately not supported because they change with every edit.
`Expires` (`YYYY-MM-DD`) deactivates a suppression after the given date.

Add `^\\.cranbrain$` to `.Rbuildignore` so the file never ships in the
tarball; suppressions are applied when checking the source directory,
which is where continuous integration runs.

## Examples

``` r
suppressions <- cran_suppressions(system.file(package = "cranbrain"))
nrow(suppressions)
#> [1] 0
```
