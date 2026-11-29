# Changelog

## cranbrain 0.1.0

First feature-complete preview release.

### Knowledge checks

- Rule registry with stable, authority-prefixed IDs: `CB-` (CRAN
  Cookbook), `POL-` (CRAN Repository Policy), and `WRE-` (Writing R
  Extensions), exposed through
  [`cran_rules()`](https://prigasg.github.io/cranbrain/reference/cran_rules.md)
  with an `authority` column.
- New policy-backed rules: graceful failure for internet resources
  (`POL-NET-001`), secure download mechanisms (`POL-NET-002`),
  plain-http documentation links (`POL-NET-003`), environment-variable
  restoration (`POL-CODE-001`),
  [`packageStartupMessage()`](https://rdrr.io/r/base/message.html) in
  startup hooks (`WRE-CODE-001`),
  [`library()`](https://rdrr.io/r/base/library.html)/[`require()`](https://rdrr.io/r/base/library.html)
  inside package functions (`WRE-CODE-002`), hard-coded absolute paths
  in package code (`WRE-CODE-003`), and MIT LICENSE template validation
  (`CB-DESC-007`).
- An informational `\dontrun{}` usage ratio accompanies per-line example
  findings; no policy threshold is asserted.
- Commented-out R code inside Rd `\examples{}` blocks is flagged for
  review, while explanatory prose comments remain allowed.
- Fewer false positives: literals and comments are stripped before
  matching, [`print()`](https://rdrr.io/r/base/print.html) methods and
  startup hooks are excluded from console-output checks, state changes
  restored with an adjacent
  [`on.exit()`](https://rdrr.io/r/base/on.exit.html) are not flagged,
  `min(2, detectCores())` is recognized, and test-block superassignments
  that cannot reach the global environment are annotated as dismissible.

### Suppressions

- `.cranbrain`, a DCF file at the package root, records reviewed
  findings with a required reason; matching uses rule IDs, file globs,
  and whitespace-normalized evidence (never line numbers), with optional
  expiry dates. Suppressed findings stay in reports, marked and
  auditable; stale suppressions are reported. See
  [`cran_suppressions()`](https://prigasg.github.io/cranbrain/reference/cran_suppressions.md).
- [`cran_check_tarball()`](https://prigasg.github.io/cranbrain/reference/cran_check_tarball.md)
  and
  [`cran_start_check()`](https://prigasg.github.io/cranbrain/reference/cran_start_check.md)
  gain `suppressions_from`, and by default pick up a `.cranbrain` file
  beside the tarball, since the file is `.Rbuildignore`d and absent from
  built tarballs.

### Continuous integration

- [`cran_check_ci()`](https://prigasg.github.io/cranbrain/reference/cran_check_ci.md)
  prints a summary, emits escaped GitHub Actions annotations, warns
  about stale suppressions, and signals a classed `cranbrain_ci_failure`
  error at the configured threshold, giving `Rscript` a non-zero exit
  status without [`quit()`](https://rdrr.io/r/base/quit.html).

### Reports

- [`write_cran_report()`](https://prigasg.github.io/cranbrain/reference/write_cran_report.md)
  writes Markdown or JSON (inferred from the file extension). JSON
  schema v2 includes per-finding dismissal and suppression disposition
  plus the full suppression table (active, expired, stale).

### Background checking and Shiny app

- [`cran_start_check()`](https://prigasg.github.io/cranbrain/reference/cran_start_check.md)
  /
  [`cran_poll_check()`](https://prigasg.github.io/cranbrain/reference/cran_start_check.md)
  /
  [`cran_cancel_check()`](https://prigasg.github.io/cranbrain/reference/cran_start_check.md)
  /
  [`cran_collect_check()`](https://prigasg.github.io/cranbrain/reference/cran_start_check.md)
  run the full workflow (build a source directory, extract, knowledge
  checks, `R CMD check --as-cran`) in a background process with phase
  reporting, a live check log, process-tree cancellation, and workspace
  cleanup.
- The bundled Shiny app
  ([`run_cranbrain_app()`](https://prigasg.github.io/cranbrain/reference/run_cranbrain_app.md))
  runs checks asynchronously with a live log and cancel button, groups
  findings by rule with evidence and source links, separates suppressed
  findings, supports tarball uploads and source directories, and
  downloads Markdown or JSON reports. A hosted mode
  (`options(cranbrain.hosted = TRUE)`) documents the limits of checking
  arbitrary uploads on a shared host.
- Hosted mode is static-analysis only: formal checks and server-local
  paths are disabled, with compressed-size, entry-count, extracted-size,
  and elapsed time limits for untrusted uploads.

### Knowledge provenance

- Every rule links to an exact source section and records
  `last_verified`.
- A packaged CRAN Cookbook coverage matrix and JSON Schema for report
  schema v2 make the knowledge and machine-readable output auditable.
- The complete CRAN Repository Policy is now represented by a separate
  coverage matrix. Directly testable requirements cover maintainer
  identity, bundled binaries, process termination, namespace mutation,
  unsupported APIs, external viewers, and disabled TLS verification;
  contextual submission, licensing, dependency, reverse-dependency, and
  resubmission duties remain explicitly labelled reviewer checklists.
