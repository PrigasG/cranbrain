# cranbrain

[![R-CMD-check](https://github.com/PrigasG/cranbrain/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/PrigasG/cranbrain/actions/workflows/R-CMD-check.yaml)

`cranbrain` is a local, transparent preflight checker for R packages. It
turns guidance from the [CRAN
Cookbook](https://contributor.r-project.org/cran-cookbook/), the [CRAN
Repository
Policy](https://cran.r-project.org/web/packages/policies.html), and
[Writing R
Extensions](https://cran.r-project.org/doc/manuals/R-exts.html) into
evidence-based findings before you submit a package.

It is designed to complement—not replace—`R CMD check`, win-builder,
R-hub, spelling review, and the CRAN policies.

This is a GitHub-hosted personal tool. It is not currently planned for
CRAN release, does not certify acceptance, and intentionally stays
focused on preflight checking.

## Installation

Install the development version from GitHub:

``` r

install.packages("pak")
pak::pak("PrigasG/cranbrain")
```

The Shiny app and background checks use optional packages. Install them
when needed:

``` r

install.packages(c("callr", "shiny"))
```

## Simple user flow

1.  Build your package tarball.
2.  Run `cranbrain` on the source directory or tarball.
3.  Fix errors and investigate warnings.
4.  Confirm review/checklist items; record accepted findings in
    `.cranbrain`.
5.  Run the formal `R CMD check --as-cran`.
6.  Submit only when every remaining item is understood.

``` r

# Fast source-directory preflight while developing
report <- cranbrain::cran_check(".", include_checklist = TRUE)
report

# Full background check of a built tarball
job <- cranbrain::cran_start_check("mypackage_0.1.0.tar.gz")
cranbrain::cran_poll_check(job)
result <- cranbrain::cran_collect_check(job, wait = TRUE)
result$formal_status
```

`cranbrain` is a checker and preflight assistant. It does not certify a
package, replace CRAN, or make submission decisions for you.

## Reports

``` r

report <- cranbrain::cran_check("path/to/package", include_checklist = TRUE)
report

cranbrain::write_cran_report(report, "cranbrain-report.md")   # Markdown
cranbrain::write_cran_report(report, "cranbrain-report.json") # JSON, schema v2
```

Every finding includes:

- a stable rule ID with an authority prefix (`CB-` CRAN Cookbook, `POL-`
  CRAN Repository Policy, `WRE-` Writing R Extensions);
- severity and checking mode;
- file, line, and matching evidence where available;
- an explanation, a suggested fix, and dismissal guidance;
- a link to the source of the rule.

Finding language reflects confidence:

- **Error**: a likely problem that generally needs a fix.
- **Warning**: an issue that deserves attention and may need a change.
- **Review**: inspect the context; no change is required when the use is
  safe and intentional.
- **Checklist**: confirm the item manually; it is not evidence of a
  defect.

## Suppressing reviewed findings

Record decisions once in a `.cranbrain` file (DCF format) at the package
root, with a required reason:

    Rule: CB-CODE-007
    File: tests/testthat/*
    Reason: Mock counters target variables defined in the same test block.

    Rule: CB-CODE-003
    File: R/geocode-report.R
    Evidence: cat(title
    Reason: Output belongs to print.locatr_report(), a display-only method.
    Expires: 2027-01-01

Matching uses rule ID, an optional file glob, and optional
whitespace-normalized evidence—never line numbers, which change with
every edit. Suppressed findings stay in the report (marked, hidden from
the default printout) so dismissals remain auditable, and suppressions
that no longer match anything are reported as stale. Add `^\.cranbrain$`
to `.Rbuildignore`.

## Continuous integration

``` r

cranbrain::cran_check_ci(fail_on = "error", annotations = "github")
```

Prints a summary, emits GitHub Actions annotations so findings appear
inline on pull requests, and signals a classed error when the threshold
is reached, giving `Rscript` a non-zero exit status. A minimal workflow
step:

``` yaml
- name: cranbrain preflight
  run: Rscript -e 'cranbrain::cran_check_ci(fail_on = "error", annotations = "github")'
```

## Background checking with a live log

The full tarball workflow (extract or build, knowledge checks,
`R CMD check --as-cran`) can run in a background process:

``` r

handle <- cranbrain::cran_start_check("mypackage_0.1.0.tar.gz")
cranbrain::cran_poll_check(handle)    # status, phase, elapsed, live log tail
cranbrain::cran_cancel_check(handle)  # kills the process tree
result <- cranbrain::cran_collect_check(handle, wait = TRUE)
```

## Shiny app

``` r

cranbrain::run_cranbrain_app()  # requires the suggested shiny and callr
```

The app accepts an uploaded `.tar.gz` (up to 200 MB), a local tarball
path, or a package source directory (built in the background first).
Checks run asynchronously with a live `R CMD check` log and a cancel
button. Findings are grouped by rule with expandable evidence, colored
severities, links to each rule’s source, and a separate section for
suppressed findings. Reports download as Markdown or JSON. Formal
checking executes package code, so only check sources you trust.

When run locally, the default upload allowance is 200 MB and formal
`R CMD check` is available. Public hosted deployments are deliberately
different: they accept tarballs up to 25 MB, run static knowledge checks
only, hide server-local paths, reject oversized or link-bearing
archives, and stop checks after two minutes.

## Knowledge base

Use
[`cranbrain::cran_rules()`](https://prigasg.github.io/cranbrain/reference/cran_rules.md)
to inspect the registry: CRAN Cookbook guidance (General, Documentation,
Code, and DESCRIPTION issues) plus policy-backed rules such as graceful
failure for internet resources, startup messages via
[`packageStartupMessage()`](https://rdrr.io/r/base/message.html),
[`library()`](https://rdrr.io/r/base/library.html)/[`require()`](https://rdrr.io/r/base/library.html)
inside package functions, and commented-out code in Rd examples. Rules
marked `checklist` are knowledge that still needs human judgment. Rules
marked `heuristic` intentionally ask for review because static text
matching cannot prove whether surrounding code is safe.

Every rule links to the exact authoritative section and carries a
`last_verified` date. The packaged coverage matrix is installed at
`coverage/cran-cookbook.csv` and `coverage/cran-policy.csv`. JSON
reports conform to the versioned schema at
`schema/cranbrain-report-v2.schema.json`.

## How cranbrain differs from other check tools

`goodpractice`, `checkhelper`, `riskmetric`, and `urlchecker` are all
worth running; cranbrain’s niche is different. It cites the
reviewer-facing guidance behind every finding, shows the exact evidence
it matched, states explicitly whether a finding may be dismissed and
why, and lets you record that dismissal once, with a reason, in a
reviewable file. The stable rule registry
([`cran_rules()`](https://prigasg.github.io/cranbrain/reference/cran_rules.md))
makes new rules easy to contribute—see
[CONTRIBUTING.md](https://prigasg.github.io/cranbrain/CONTRIBUTING.md).

## Hosted app

The repository includes deployment files for Posit Connect Cloud
(`app.R` and `manifest.json`) and a Dockerfile suitable for a Hugging
Face Docker Space on port 7860.

Hosted instances do not install dependencies required by arbitrary
uploaded packages and never run their code. Formal checks and
server-local paths are disabled in hosted mode. Uploaded files and
temporary results are deleted when the Shiny session ends. Run cranbrain
locally for a formal check in the package’s intended development
environment.

## Important limitations

Static checks can produce false positives and cannot certify CRAN
acceptance. Always inspect the evidence and run the official package
checks. The source directory size is only a pre-build estimate; CRAN
applies size guidance to the built source tarball.
