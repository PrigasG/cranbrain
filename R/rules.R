cb_rule <- function(id, category, title, severity, mode, authority, source,
                    fix, last_verified = "2026-07-27") {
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
