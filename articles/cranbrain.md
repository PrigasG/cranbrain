# Preparing a package for CRAN with cranbrain

`cranbrain` runs transparent, knowledge-based preflight checks for
common issues raised during CRAN package review. Every finding carries a
stable rule ID, a severity, the matched evidence with its file and line,
a suggested fix, and a link to the authority it comes from (the CRAN
Cookbook, the CRAN Repository Policy, or Writing R Extensions). It
complements `R CMD check`, win-builder, and human review; it never
replaces them.

This vignette walks through the workflow used to prepare a real
geocoding package (called `locatr` here) for submission.

## A first report

``` r

report <- cranbrain::cran_check("path/to/locatr", include_checklist = TRUE)
report
```

The first run on `locatr` produced 24 findings: 0 errors, 0 warnings, 19
review flags, and 5 checklist items. That sounds alarming until you read
the report the way it is meant to be read: review flags are places where
static analysis cannot prove the code is safe, so a human confirms them
once.

Three findings pointed at real questions. `R/geocode-report.R` used
[`cat()`](https://rdrr.io/r/base/cat.html) in a display helper:

    [REVIEW] CB-CODE-003 R/geocode-report.R:244
      Review whether this console output is suppressible or belongs in a
      print/summary/interactive method.
      Evidence: cat(title, ":\n", sep = "")

Because that helper’s only purpose is display, the accepted fix was
making it the [`print()`](https://rdrr.io/r/base/print.html) method of a
report class, which the CRAN Cookbook explicitly allows.

The other 16 flags were all the same testthat idiom, a mock counter
assigned with `<<-` inside a `test_that()` block. cranbrain recognizes
this pattern: when the assigned variable is defined earlier in the same
test block, the finding is annotated “Can dismiss: Yes” with the
explanation that the assignment cannot fall through to the global
environment.

## Recording decisions with a suppression file

Reviewing the same 16 findings on every run would make the tool
unusable, so decisions are recorded once, in a `.cranbrain` file at the
package root. It uses Debian Control Format: one record per decision,
blank lines between records, and a required reason.

    Rule: CB-CODE-007
    File: tests/testthat/*
    Reason: Mock counters target variables defined in the same test block;
      they cannot reach .GlobalEnv.

    Rule: CB-CODE-003
    File: R/geocode-report.R
    Evidence: cat(title
    Reason: Output belongs to print.locatr_report(), a display-only method.

Matching deliberately avoids line numbers, which change with every edit.
`File` accepts a glob, and `Evidence` is compared after collapsing
whitespace, so reformatting does not invalidate a decision. An optional
`Expires: 2027-01-01` field forces a re-review later. Add
`^\.cranbrain$` to `.Rbuildignore`; the file is for your repository, not
the tarball.

Suppressed findings are not deleted. They stay in the report marked
`suppressed`, are hidden from the default printout, and are listed
separately so a reviewer can always audit what was dismissed and why. If
a suppression stops matching anything, cranbrain reports it as stale so
the file cleans up over time.

## Gating continuous integration

[`cran_check_ci()`](https://prigasg.github.io/cranbrain/reference/cran_check_ci.md)
turns the report into a build gate:

``` r

cranbrain::cran_check_ci(
  path = ".",
  fail_on = "error",
  annotations = "github"
)
```

It prints a one-line summary, emits GitHub Actions annotations so
findings appear inline on pull requests, and signals a classed R error
when findings reach the `fail_on` threshold, which gives `Rscript` a
non-zero exit status without calling
[`quit()`](https://rdrr.io/r/base/quit.html). A minimal workflow step:

``` yaml
- name: cranbrain preflight
  run: Rscript -e 'cranbrain::cran_check_ci(fail_on = "error", annotations = "github")'
```

Machine-readable output for other tooling comes from the JSON report,
which includes each finding’s suppression disposition:

``` r

report <- cranbrain::cran_check(".")
cranbrain::write_cran_report(report, "cranbrain-report.json")
```

## The formal check, without freezing your session

The full workflow, extracting a tarball (or building a source
directory), running the knowledge checks, and executing
`R CMD check --as-cran`, can take minutes. The asynchronous backend runs
it in a background process:

``` r

handle <- cranbrain::cran_start_check("locatr_0.1.0.tar.gz")

cranbrain::cran_poll_check(handle)   # status, phase, elapsed, live log tail
cranbrain::cran_cancel_check(handle) # kills the process tree, if needed

result <- cranbrain::cran_collect_check(handle, wait = TRUE)
result$formal_status
result$knowledge
```

The bundled Shiny app
([`cranbrain::run_cranbrain_app()`](https://prigasg.github.io/cranbrain/reference/run_cranbrain_app.md))
wraps the same four functions: upload a tarball or point at a source
directory, watch the live `R CMD check` log stream, cancel a run, and
download the combined Markdown or JSON report. Formal checking executes
package code, so only check sources you trust.

## Reading the outcome honestly

For `locatr`, the final preflight produced a short, truthful summary:
one design decision to make (the
[`cat()`](https://rdrr.io/r/base/cat.html) helper), sixteen findings
dismissed once with a recorded reason, five checklist reminders
confirmed by hand, and an `R CMD check` status containing the expected
“new submission” note (plus a local clock-verification note on the
development machine). That is the goal of cranbrain: not a green light,
which no static tool can honestly give, but a short list of decisions,
each with evidence, so the submission contains no surprises you did not
already understand.
