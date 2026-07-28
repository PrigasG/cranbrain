# Check an R package source tarball

Extracts a package source tarball into a temporary directory, runs the
knowledge-based
[`cran_check()`](https://prigasg.github.io/cranbrain/reference/cran_check.md),
and can also execute `R CMD check --as-cran`. Formal checking executes
code contained in the package, so only run it for a tarball you trust.

## Usage

``` r
cran_check_tarball(
  tarball,
  formal = TRUE,
  as_cran = TRUE,
  include_checklist = TRUE,
  workspace = NULL,
  progress = NULL,
  suppressions_from = NULL
)
```

## Arguments

- tarball:

  Path to an R package source `.tar.gz` file.

- formal:

  If `TRUE`, also run `R CMD check`.

- as_cran:

  If `TRUE`, pass `--as-cran` to `R CMD check`.

- include_checklist:

  Include manual checklist items in the knowledge report.

- workspace:

  Optional existing directory to extract and check in. When supplied,
  the caller owns the directory and cranbrain does not delete it. Used
  by the asynchronous backend; most callers should leave it `NULL`.

- progress:

  Optional function called with a single phase string (`"extracting"`,
  `"knowledge"`, `"formal"`, `"done"`) as the check advances. Used by
  the asynchronous backend.

- suppressions_from:

  Where to find a `.cranbrain` suppression file for the knowledge
  checks, since the file is normally `.Rbuildignore`d and therefore
  absent from the tarball. Accepts a `.cranbrain` file path or a
  directory containing one. The default, `NULL`, looks for a
  `.cranbrain` file next to the tarball. A suppression file already
  inside the tarball is never overridden.

## Value

A `cranbrain_tarball_result` list containing package metadata, the
knowledge report, the formal check status, and captured check logs.

## Examples

``` r
if (interactive()) {
  tarball <- file.choose()
  result <- cran_check_tarball(tarball)
  result$formal_status
}
```
