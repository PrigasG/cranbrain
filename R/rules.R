cb_rule <- function(id, category, title, severity, mode, authority, source,
                    fix, last_verified = "2026-08-05") {
  data.frame(
    id = id,
    category = category,
    title = title,
    severity = severity,
    mode = mode,
    authority = authority,
    source = source,
    last_verified = last_verified,
    fix = fix,
    stringsAsFactors = FALSE
  )
}

cb_cookbook <- function(page) {
  paste0("https://contributor.r-project.org/cran-cookbook/", page)
}

#' List the rules known to cranbrain
#'
#' Returns the rule registry used by [cran_check()]. The `mode` column
#' distinguishes automated checks, heuristic review flags, and checklist-only
#' guidance. The `authority` column records where each rule comes from:
#' `"cookbook"` for the CRAN Cookbook, `"cran-policy"` for the CRAN Repository
#' Policy, and `"wre"` for Writing R Extensions. Rule IDs are stable and carry
#' a matching prefix (`CB-`, `POL-`, `WRE-`). `last_verified` records the date
#' on which the packaged interpretation was last compared with its authority.
#'
#' @return A data frame with one row per rule and columns describing its ID,
#' category, severity, checking mode, authority, source, verification date,
#' and recommended action.
#' @examples
#' rules <- cran_rules()
#' subset(rules, authority != "cookbook")
#' @export
cran_rules <- function() {
  general <- cb_cookbook("general_issues.html")
  docs <- cb_cookbook("docs_issues.html")
  code <- cb_cookbook("code_issues.html")
  description <- cb_cookbook("description_issues.html")
  policy <- "https://cran.r-project.org/web/packages/policies.html#Source-packages"
  policy_top <- "https://cran.r-project.org/web/packages/policies.html#Preamble"
  policy_binary <- "https://cran.r-project.org/web/packages/policies.html#Binary-packages"
  policy_submission <- "https://cran.r-project.org/web/packages/policies.html#Submission"
  policy_resubmission <- "https://cran.r-project.org/web/packages/policies.html#Re_002dsubmission"
  wre <- "https://cran.r-project.org/doc/manuals/R-exts.html"

  rules <- list(
    cb_rule(
      "CB-GEN-001", "general",
      "DESCRIPTION should explain purpose and usefulness",
      "warning", "automated", "cookbook",
      paste0(general, "#description-length"),
      "Use one short paragraph of at least two sentences describing what the package does and why it is useful."
    ),
    cb_rule(
      "CB-GEN-002", "general",
      "Examples should use the appropriate wrapper",
      "warning", "automated", "cookbook",
      paste0(general, "#structuring-of-examples"),
      "Keep fast examples unwrapped; use \\donttest{} for slow/download examples, \\dontrun{} only when execution is impossible, and if (interactive()) for interactive code."
    ),
    cb_rule(
      "CB-GEN-003", "general",
      "Package source should ideally be under 5 MB",
      "warning", "automated", "cookbook",
      paste0(general, "#package-size"),
      "Reduce bundled data and artifacts or explain an unavoidable size in cran-comments.md."
    ),
    cb_rule(
      "CB-GEN-004", "general",
      "Provide useful context when communicating with CRAN",
      "review", "checklist", "cookbook",
      paste0(general, "#communicating-with-cran"),
      "Put relevant explanations in submission comments and copy cran-submissions@r-project.org when emailing about a submission."
    ),
    cb_rule(
      "CB-GEN-005", "documentation",
      "Examples should not contain commented-out code",
      "review", "heuristic", "cookbook",
      paste0(general, "#structuring-of-examples"),
      "Remove disabled code from examples. Replace it with a small executable toy example; use \\donttest{} only when an example takes more than about five seconds."
    ),
    cb_rule(
      "CB-DOC-001", "documentation",
      "Function manuals require a value section",
      "error", "automated", "cookbook",
      paste0(docs, "#missing-value-tags-in-.rd-files"),
      "Add \\value{} to generated Rd files, normally by adding @return to the roxygen source."
    ),
    cb_rule(
      "CB-DOC-002", "documentation",
      "Roxygen documentation should be regenerated",
      "warning", "heuristic", "cookbook",
      paste0(
        docs,
        "#repeated-rejections-of-issues-in-manuals-if-using-roxygen2"
      ),
      "Run roxygen2::roxygenize() or devtools::document() before submission."
    ),
    cb_rule(
      "CB-DOC-003", "documentation",
      "Overall check time should remain under 10 minutes",
      "warning", "checklist", "cookbook",
      paste0(docs, "#overall-checktime"),
      "Use toy data, fewer iterations, or precomputed results while retaining meaningful tests."
    ),
    cb_rule(
      "CB-CODE-001", "code",
      "Use TRUE and FALSE instead of T and F",
      "warning", "automated", "cookbook",
      paste0(code, "#tf-instead-of-truefalse"),
      "Replace T/F with the reserved constants TRUE/FALSE and avoid T/F as names."
    ),
    cb_rule(
      "CB-CODE-002", "code",
      "Do not force a fixed random seed in package functions",
      "warning", "automated", "cookbook",
      paste0(code, "#setting-a-specific-seed"),
      "Remove a forced numeric set.seed() call or expose a seed = NULL argument controlled by the user."
    ),
    cb_rule(
      "CB-CODE-003", "code",
      "Console output should be suppressible",
      "review", "heuristic", "cookbook",
      paste0(code, "#using-printcat"),
      "Return an object, use message()/warning()/stop(), or add a verbose argument."
    ),
    cb_rule(
      "CB-CODE-004", "code",
      "Restore changed options, graphics parameters, and working directory",
      "review", "heuristic", "cookbook",
      paste0(
        code,
        "#change-of-options-graphical-parameters-and-working-directory"
      ),
      "Avoid persistent changes or restore state immediately, using on.exit() inside functions."
    ),
    cb_rule(
      "CB-CODE-005", "code",
      "Do not write to the user's filespace by default",
      "review", "heuristic", "cookbook",
      paste0(code, "#writing-files-and-directories-to-the-home-filespace"),
      "Require an explicit path or default to a temporary/cache location; use tempdir() in examples and tests."
    ),
    cb_rule(
      "CB-CODE-006", "code",
      "Clean up temporary files created by examples and tests",
      "review", "checklist", "cookbook",
      paste0(code, "#leaving-files-in-the-temporary-directory"),
      "Remove created temporary files, for example with unlink() or self-cleaning withr helpers."
    ),
    cb_rule(
      "CB-CODE-007", "code",
      "Do not modify the global environment",
      "error", "automated", "cookbook",
      paste0(code, "#writing-to-the-.globalenv"),
      "Keep state in a function, closure, package environment, R6 object, or Shiny session rather than .GlobalEnv."
    ),
    cb_rule(
      "CB-CODE-008", "code",
      "Do not use installed.packages() as an availability check",
      "warning", "automated", "cookbook",
      paste0(code, "#calling-installed.packages"),
      "Use requireNamespace(), require(), find.package(), system.file(), or packageDescription()."
    ),
    cb_rule(
      "CB-CODE-009", "code",
      "Do not set options(warn = -1)",
      "error", "automated", "cookbook",
      paste0(code, "#setting-optionswarn--1"),
      "Use suppressWarnings() around only the expression whose warning is intentionally suppressed."
    ),
    cb_rule(
      "CB-CODE-010", "code",
      "Do not install software from normal functions, examples, or vignettes",
      "error", "automated", "cookbook",
      paste0(code, "#installing-software"),
      "Declare dependencies in DESCRIPTION. Keep explicit installer helpers separate and never call them in examples, tests, or vignettes."
    ),
    cb_rule(
      "CB-CODE-011", "code",
      "Use no more than two cores during checks",
      "warning", "heuristic", "cookbook",
      paste0(code, "#using-more-than-2-cores"),
      "Expose a cores/workers argument and use at most two cores in examples, tests, vignettes, and installation."
    ),
    cb_rule(
      "CB-DESC-001", "description",
      "Quote software and package names in DESCRIPTION",
      "review", "checklist", "cookbook",
      paste0(description, "#formatting-software-names"),
      "Review the Title and Description and place software, package, and API names in single quotes."
    ),
    cb_rule(
      "CB-DESC-002", "description",
      "Explain non-obvious acronyms",
      "review", "checklist", "cookbook",
      paste0(description, "#explaining-acronyms"),
      "Expand non-obvious acronyms in DESCRIPTION or explain them in cran-comments.md."
    ),
    cb_rule(
      "CB-DESC-003", "description",
      "Use an appropriate LICENSE file",
      "warning", "automated", "cookbook",
      paste0(description, "#license-files"),
      "Use '+ file LICENSE' only when the license template or additional restrictions require the file."
    ),
    cb_rule(
      "CB-DESC-004", "description",
      "Write the package title in title case",
      "warning", "automated", "cookbook",
      paste0(description, "#title-case"),
      "Use tools::toTitleCase() as a starting point, then review domain-specific capitalization."
    ),
    cb_rule(
      "CB-DESC-005", "description",
      "Declare contributors with Authors@R",
      "error", "automated", "cookbook",
      paste0(description, "#using-authorsr"),
      "Add Authors@R with author, creator, monitored email, and other relevant roles."
    ),
    cb_rule(
      "CB-DESC-006", "description",
      "Format references as clickable links",
      "review", "checklist", "cookbook",
      paste0(description, "#references"),
      "Use forms such as Authors (year) <doi:10...> or <https://...> with no space after the scheme."
    ),
    cb_rule(
      "POL-NET-001", "network",
      "Fail gracefully when internet resources are unavailable",
      "review", "heuristic", "cran-policy", policy,
      "Wrap internet access so functions, examples, tests, and vignettes degrade with an informative message (not an error or check failure) when the resource is unavailable."
    ),
    cb_rule(
      "POL-CODE-001", "code",
      "Restore environment variables changed with Sys.setenv()",
      "review", "heuristic", "cran-policy", policy,
      "Restore the previous value with on.exit() or withr::local_envvar(); do not leave the user's environment modified."
    ),
    cb_rule(
      "POL-GEN-001", "general",
      "CRAN packages must be non-trivial and publication quality",
      "review", "checklist", "cran-policy", policy_top,
      "Confirm the package has a clear, useful purpose and is ready for distribution; CRAN is not a development platform."
    ),
    cb_rule(
      "POL-COMM-001", "submission",
      "Correspond with CRAN through the designated channels in plain ASCII text",
      "review", "checklist", "cran-policy", policy_top,
      "Use the submission form or the designated CRAN addresses, write plain-text ASCII correspondence, and do not contact individual maintainers."
    ),
    cb_rule(
      "POL-IP-001", "licensing",
      "Copyright, authorship, licenses, and trademarks must be clear",
      "review", "checklist", "cran-policy", policy,
      "Audit every bundled component, preserve upstream notices, record contributors/copyright holders in Authors@R or COPYRIGHTS, and confirm trademark use."
    ),
    cb_rule(
      "POL-DESC-001", "description",
      "DESCRIPTION must identify one human maintainer with a working email",
      "error", "automated", "cran-policy", policy,
      "Declare exactly one creator ('cre') in Authors@R with a monitored personal email address."
    ),
    cb_rule(
      "POL-DESC-002", "description",
      "DESCRIPTION citations should use author-year plus DOI, ISBN, or URL",
      "review", "checklist", "cran-policy", policy,
      "Review citations in Description: use author-year style followed by a DOI/ISBN, or a URL for unpublished material."
    ),
    cb_rule(
      "POL-CODE-002", "code",
      "Source packages must not contain binary executable code",
      "error", "automated", "cran-policy", policy,
      "Remove compiled executables and objects from the source tarball; build them from included source during installation."
    ),
    cb_rule(
      "POL-LIC-001", "licensing",
      "CRAN must be able to distribute every component in perpetuity",
      "review", "checklist", "cran-policy", policy,
      "Use an accepted open-source license, include convertible source for every component, and disclose license changes in submission comments."
    ),
    cb_rule(
      "POL-PORT-001", "portability",
      "Packages should run on at least two major R platforms",
      "review", "checklist", "cran-policy", policy,
      "Test portable behavior on multiple CRAN platforms and explain any unavoidable platform restriction."
    ),
    cb_rule(
      "POL-NAME-001", "submission",
      "Package names must not conflict with current or archived packages",
      "review", "checklist", "cran-policy", policy,
      "Search current and archived CRAN plus Bioconductor for case-insensitive name conflicts before the first submission."
    ),
    cb_rule(
      "POL-DEP-001", "dependencies",
      "Dependencies must come from standard repositories and optional packages must be conditional",
      "review", "checklist", "cran-policy", policy,
      "Verify strong dependencies are on CRAN/Bioconductor, declare other optional repositories, and guard Suggests/Enhances usage with requireNamespace()."
    ),
    cb_rule(
      "POL-DEP-002", "dependencies",
      "Use released dependency versions and avoid strict orphaned dependencies",
      "review", "checklist", "cran-policy", policy,
      "Check against current CRAN/Bioconductor releases; do not require development versions or orphaned packages."
    ),
    cb_rule(
      "POL-CODE-003", "code",
      "Package code must not terminate the R process",
      "error", "automated", "cran-policy", policy,
      "Remove q()/quit() and compiled-code abort/exit/STOP calls; signal an R condition or return an error code instead."
    ),
    cb_rule(
      "POL-CODE-004", "code",
      "Do not tamper with loaded code or another package namespace",
      "error", "automated", "cran-policy", policy,
      "Remove assignInNamespace(), unlockBinding(), or similar namespace mutation unless explicit maintainer agreement applies."
    ),
    cb_rule(
      "POL-CODE-005", "code",
      "Examples and tests must not leave external software running",
      "review", "heuristic", "cran-policy", policy,
      "Avoid launching browsers, viewers, or other programs during checks; if unavoidable, explicitly close the exact process."
    ),
    cb_rule(
      "POL-PRIV-001", "privacy",
      "Do not transmit session information without user confirmation",
      "review", "checklist", "cran-policy", policy,
      "Document all telemetry or diagnostics uploads and obtain explicit user confirmation before transmitting session information."
    ),
    cb_rule(
      "POL-CONTENT-001", "content",
      "Package content should remain professional and non-divisive",
      "review", "checklist", "cran-policy", policy,
      "Review bundled code, data, examples, and displayed text for avoidable offensive or divisive material."
    ),
    cb_rule(
      "POL-CODE-006", "code",
      "Use only documented public APIs",
      "error", "automated", "cran-policy", policy,
      "Remove .Internal() and access to undocumented objects through :::; use documented exported APIs instead."
    ),
    cb_rule(
      "POL-CODE-007", "compiled-code",
      "Do not disable stack checks or compiler diagnostics",
      "review", "checklist", "cran-policy", policy,
      "Review compiled-code flags and build scripts; retain stack checking, warnings, diagnostics, and symbols required by CRAN."
    ),
    cb_rule(
      "POL-SEC-001", "security",
      "Do not disable SSL or TLS certificate verification",
      "error", "automated", "cran-policy", policy,
      "Keep peer and host verification enabled; install or select a valid trust store instead of bypassing certificate checks."
    ),
    cb_rule(
      "POL-NET-004", "network",
      "Minimize external requests and avoid rate-limit failures",
      "review", "checklist", "cran-policy", policy,
      "Cache responsibly, minimize requests, respect service limits, and make HTTP 403/429 responses non-fatal during checks."
    ),
    cb_rule(
      "POL-NET-005", "network",
      "Installation downloads must be fixed-version and adequately timed",
      "review", "checklist", "cran-policy", policy,
      "Avoid installation downloads where possible; otherwise pin the exact source version, use a secure mechanism, and set a sufficient timeout for downloads larger than a few MB."
    ),
    cb_rule(
      "POL-CHANGE-001", "maintenance",
      "Coordinate changes that could disrupt other CRAN packages",
      "review", "checklist", "cran-policy", policy,
      "Assess downstream impact and agree significant ecosystem disruption with CRAN maintainers before publicity or submission."
    ),
    cb_rule(
      "POL-BIN-001", "binary-packages",
      "CRAN builds binary packages from accepted source packages",
      "review", "checklist", "cran-policy", policy_binary,
      "Submit only the source tarball; verify dependencies and external software are available across target binary platforms."
    ),
    cb_rule(
      "POL-SUB-001", "submission",
      "Submit a correctly named source tarball built with current R",
      "review", "checklist", "cran-policy", policy_submission,
      "Upload only an R CMD build tarball named PACKAGE_VERSION.tar.gz using the current R release or R-patched."
    ),
    cb_rule(
      "POL-SUB-002", "submission",
      "Run R CMD check --as-cran on the tarball with R-devel",
      "review", "checklist", "cran-policy", policy_submission,
      "Check the exact upload tarball with current R-devel where possible, plus relevant Windows/macOS services and URL checks."
    ),
    cb_rule(
      "POL-SUB-003", "submission",
      "Explain unavoidable warnings, notes, and special treatment",
      "review", "checklist", "cran-policy", policy_submission,
      "Eliminate warnings and significant notes or explain each unavoidable result and any special build/vignette treatment in the submission form."
    ),
    cb_rule(
      "POL-SUB-004", "submission",
      "Check reverse dependencies before package updates",
      "review", "checklist", "cran-policy", policy_submission,
      "Run reverse-dependency checks, especially for your own packages and strong reverse dependencies, and analyze changes in check status."
    ),
    cb_rule(
      "POL-SUB-005", "submission",
      "Explain a changed maintainer or submitter identity",
      "review", "checklist", "cran-policy", policy_submission,
      "Explain submissions by a non-maintainer and maintainer email changes; provide confirmation from the designated or previous maintainer when possible."
    ),
    cb_rule(
      "POL-SUB-006", "submission",
      "Do not submit another tarball while one is pending",
      "review", "checklist", "cran-policy", policy_submission,
      "Wait for CRAN's response to the current upload before making another submission of the package."
    ),
    cb_rule(
      "POL-SUB-007", "submission",
      "Use the CRAN submission form and accept its confirmation email",
      "review", "checklist", "cran-policy", policy_submission,
      "Submit through CRAN's web form, accept the confirmation email, and do not email the package tarball."
    ),
    cb_rule(
      "POL-RESUB-001", "resubmission",
      "Address prior feedback and increase the version for resubmission",
      "review", "checklist", "cran-policy", policy_resubmission,
      "Use the submission form comment to explain every correction and preferably increase the version for each resubmission."
    ),
    cb_rule(
      "POL-RESUB-002", "resubmission",
      "Space routine updates and wait for CRAN check results",
      "review", "checklist", "cran-policy", policy_resubmission,
      "Avoid unnecessary frequent updates and wait until the published check page is fully updated before submitting corrections."
    ),
    cb_rule(
      "POL-RESUB-003", "resubmission",
      "Investigate macOS arm64 issues before resubmission",
      "review", "checklist", "cran-policy", policy_resubmission,
      "Use macbuilder when the CRAN results show macOS arm64 or M1mac issues."
    ),
    cb_rule(
      "POL-RESUB-004", "resubmission",
      "Give downstream maintainers notice of breaking API changes",
      "review", "checklist", "cran-policy", policy_resubmission,
      "Contact affected reverse-dependency maintainers at least two weeks before submitting a breaking API change and disclose the coordination to CRAN."
    ),
    cb_rule(
      "WRE-CODE-001", "code",
      "Use packageStartupMessage() in .onLoad and .onAttach",
      "warning", "automated", "wre",
      paste0(wre, "#Load-hooks"),
      "Replace cat(), print(), writeLines(), or message() in startup hooks with packageStartupMessage() so startup output can be suppressed."
    ),
    cb_rule(
      "WRE-CODE-002", "code",
      "Do not call library() or require() inside package functions",
      "warning", "automated", "wre",
      paste0(wre, "#Suggested-packages"),
      "Declare hard dependencies in Imports and use requireNamespace() for optional ones; library()/require() inside functions alters the user's search path."
    ),
    cb_rule(
      "CB-DESC-007", "description",
      "MIT LICENSE file must contain only the two-line template",
      "warning", "automated", "cookbook",
      paste0(description, "#license-files"),
      "With 'MIT + file LICENSE', the LICENSE file must contain only the YEAR and COPYRIGHT HOLDER lines of the CRAN template, not the full license text."
    ),
    cb_rule(
      "POL-NET-002", "network",
      "Download software and data over secure connections",
      "warning", "automated", "cran-policy", policy,
      "Use https:// (or another secure mechanism) for downloads; CRAN policy requires secure download mechanisms for software and data."
    ),
    cb_rule(
      "POL-NET-003", "network",
      "Prefer https:// for documentation links",
      "review", "heuristic", "cran-policy", policy,
      "Switch http:// links in DESCRIPTION, Rd files, README, and vignettes to https:// where the site supports it; plain-http links draw reviewer attention and may redirect."
    ),
    cb_rule(
      "WRE-CODE-003", "code",
      "Avoid hard-coded absolute paths in package code",
      "review", "heuristic", "wre",
      paste0(wre, "#Writing-portable-packages"),
      "Replace absolute or user-specific paths with system.file(), tempdir(), tools::R_user_dir(), or a user-supplied argument so the code is portable."
    )
  )
  out <- do.call(rbind, rules)
  rownames(out) <- NULL
  out
}
