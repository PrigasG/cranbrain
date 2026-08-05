# Run knowledge-based CRAN preflight checks

Scans an R package for common submission issues described in the CRAN
Cookbook and CRAN Repository Policy. This complements, rather than
replaces, `R CMD check`, win-builder, and human review.

## Usage

``` r
cran_check(path = ".", include_checklist = FALSE, suppressions = TRUE)

# S3 method for class 'cranbrain_report'
print(x, ...)
```

## Arguments

- path:

  Path to an R package source directory.

- include_checklist:

  If `TRUE`, append checklist-only rules that require human review.

- suppressions:

  If `TRUE`, apply the `.cranbrain` suppression file at the package root
  (see
  [`cran_suppressions()`](https://prigasg.github.io/cranbrain/reference/cran_suppressions.md)).
  Suppressed findings stay in the report with `suppressed = TRUE` so
  callers can decide how to treat them.

- x:

  A report returned by `cran_check()`.

- ...:

  Reserved for future use.

## Value

A `cranbrain_report` data frame. Each row contains a rule ID, severity,
source location, evidence, explanation, suggested fix, source URL, and
the date on which the rule was last verified.

`x`, invisibly.

## Examples

``` r
pkg <- tempfile("demo-pkg-")
dir.create(file.path(pkg, "R"), recursive = TRUE)
writeLines(
  c(
    "Package: demo",
    "Title: A Demonstration Package",
    "Version: 0.0.1",
    "Authors@R: person('A', 'B', email = 'a@example.com',",
    "    role = c('aut', 'cre'))",
    "Description: Shows a cranbrain report. Nothing more.",
    "License: MIT + file LICENSE"
  ),
  file.path(pkg, "DESCRIPTION")
)
writeLines("f <- function() print('hi')", file.path(pkg, "R", "f.R"))
report <- cran_check(pkg)
print(report)
#> cranbrain preflight: demo 0.0.1 
#> 2 findings: 0 error, 1 warning, 1 review, 0 checklist
#> 
#> [WARNING] CB-DESC-003
#>   License references a file, but LICENSE/LICENCE is missing.
#>     DESCRIPTION  MIT + file LICENSE
#>   Can dismiss: Only if verified
#>   Reason: Review the evidence before deciding whether a change is necessary.
#>   Recommended action: Use '+ file LICENSE' only when the license template or additional restrictions require the file.
#> 
#> [REVIEW] CB-CODE-003
#>   Review whether this console output is suppressible or belongs in a print/summary/interactive method.
#>     R/f.R:1  f <- function() print('hi')
#>   Can dismiss: Only if verified
#>   Reason: Static analysis cannot prove whether this context is safe.
#>   Review guidance: Return an object, use message()/warning()/stop(), or add a verbose argument.
#> 
unlink(pkg, recursive = TRUE)
```
