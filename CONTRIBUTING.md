# Contributing to cranbrain

Thank you for helping make CRAN submissions less surprising. The most
valuable contribution is usually a new rule, and the registry is
designed so that adding one is a small, reviewable change.

## Adding a rule

1.  **Find the authority.** Every rule must cite public, reviewer-facing
    guidance: the CRAN Cookbook (`CB-`), the CRAN Repository Policy
    (`POL-`), or Writing R Extensions (`WRE-`). If you cannot link to
    the guidance, it is not a rule.
2.  **Register it** in `R/rules.R` with one `cb_rule()` entry: a stable
    ID with the right prefix, category, title, severity, mode,
    authority, source URL anchored to the exact section, verification
    date, and a fix written as advice to a maintainer.
3.  **Choose severity and mode honestly.** `automated`/`error` is
    reserved for patterns that are nearly always a problem. If static
    matching cannot prove the context is unsafe, the rule is `heuristic`
    with severity `review`. If it cannot be detected at all, it is a
    `checklist` rule and needs no detection code.
4.  **Implement detection** (not needed for checklist rules), usually
    one `cb_line_hits()` call in the matching `R/check-*.R` file. Strip
    literals with `strip_r_literals = TRUE` so strings and comments do
    not create false positives, and scope the file set carefully (`R/`
    only, tests only, and so on).
5.  **Add tests** covering at least one true positive and one legitimate
    usage that must NOT be flagged. The false-positive test matters more
    than the detection test.
6.  **Update coverage** in `inst/coverage/cran-cookbook.csv` or
    `inst/coverage/cran-policy.csv` for the relevant authority. The
    tables must continue to cover every `CB-` and `POL-` rule.

## Ground rules

- Findings must carry evidence. A rule that cannot point to a file and
  line should be a checklist rule instead.
- Never overstate confidence: language, severity, and `can_dismiss`
  guidance must match what static analysis can actually know.
- Keep dependencies at zero for the core package. `shiny` and `callr`
  are optional (Suggests) and guarded at runtime.
- Run `devtools::document()`, `devtools::test()`, and
  `R CMD check --as-cran` before opening a pull request. Running
  `cranbrain::cran_check(".")` on cranbrain itself is encouraged and
  should come back clean or explained.
- When report JSON changes, update
  `inst/schema/cranbrain-report-v2.schema.json` or introduce a new
  schema version rather than silently changing the existing contract.

## Reporting problems

False positives are bugs. Open an issue with the rule ID, the matched
evidence, and why the code is legitimate; that usually becomes either a
detection refinement or a documented suppression example.
