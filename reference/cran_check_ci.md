# Run cranbrain as a continuous integration gate

Runs
[`cran_check()`](https://prigasg.github.io/cranbrain/reference/cran_check.md),
prints a compact summary, optionally emits GitHub Actions annotations,
and signals an error when findings reach the configured threshold.
Because failure is signalled as an R error rather than a call to
[`quit()`](https://rdrr.io/r/base/quit.html),
`Rscript -e 'cranbrain::cran_check_ci()'` exits non-zero on failure
while the function itself remains testable.

## Usage

``` r
cran_check_ci(
  path = ".",
  fail_on = c("error", "warning", "review", "never"),
  include_checklist = FALSE,
  include_suppressed = FALSE,
  annotations = c("none", "github")
)
```

## Arguments

- path:

  Path to an R package source directory.

- fail_on:

  Findings at or above this level cause failure: `"error"` fails on
  errors, `"warning"` also on warnings, `"review"` also on review flags,
  and `"never"` never fails.

- include_checklist:

  Include manual checklist rules in the report. Checklist items never
  cause failure.

- include_suppressed:

  Count suppressed findings toward the threshold.

- annotations:

  `"github"` to emit GitHub Actions workflow-command annotations on
  standard output, `"none"` for summary text only.

## Value

The `cranbrain_report`, invisibly. An error of class
`cranbrain_ci_failure` is signalled when the threshold is exceeded.

## Details

Suppressed findings (see
[`cran_suppressions()`](https://prigasg.github.io/cranbrain/reference/cran_suppressions.md))
are excluded unless `include_suppressed = TRUE`. Active suppressions
that no longer match any finding are reported as stale so the
`.cranbrain` file stays clean.

## Examples

``` r
pkg <- tempfile("ci-pkg-")
dir.create(pkg, recursive = TRUE)
writeLines(
  c(
    "Package: demo",
    "Title: A Demonstration Package",
    "Version: 0.0.1",
    "Authors@R: person('A', 'B', email = 'a@example.com',",
    "    role = c('aut', 'cre'))",
    "Description: Shows the CI gate. Nothing more.",
    "License: MIT + file LICENSE"
  ),
  file.path(pkg, "DESCRIPTION")
)
report <- cran_check_ci(pkg, fail_on = "never")
#> cranbrain: 0 error, 1 warning, 0 review, 0 checklist (0 suppressed)
unlink(pkg, recursive = TRUE)
```
