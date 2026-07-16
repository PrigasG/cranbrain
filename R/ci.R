# GitHub workflow commands require message bodies to escape %, CR, and LF;
# property values additionally escape : and , (see the GitHub workflow-command
# documentation). Evidence strings routinely contain all of these.
cb_gh_escape_message <- function(x) {
  x <- gsub("%", "%25", x, fixed = TRUE)
  x <- gsub("\r", "%0D", x, fixed = TRUE)
  gsub("\n", "%0A", x, fixed = TRUE)
}

cb_gh_escape_property <- function(x) {
  x <- cb_gh_escape_message(x)
  x <- gsub(":", "%3A", x, fixed = TRUE)
  gsub(",", "%2C", x, fixed = TRUE)
}

cb_gh_annotation <- function(finding) {
  status <- cb_display_status(finding$severity, finding$mode)
  level <- switch(
    status,
    error = "error",
    warning = "warning",
    "notice"
  )
  properties <- character()
  if (!is.na(finding$file) && nzchar(finding$file) && finding$file != ".") {
    properties <- c(properties,
                    paste0("file=", cb_gh_escape_property(finding$file)))
    if (!is.na(finding$line)) {
      properties <- c(properties, paste0("line=", finding$line))
    }
  }
  properties <- c(
    properties,
    paste0("title=", cb_gh_escape_property(finding$rule_id))
  )
  message <- finding$message
  if (!is.na(finding$evidence) && nzchar(finding$evidence)) {
    message <- paste0(message, " Evidence: ", finding$evidence)
  }
  paste0(
    "::", level, " ",
    paste(properties, collapse = ","),
    "::", cb_gh_escape_message(message)
  )
}

#' Run cranbrain as a continuous integration gate
#'
#' Runs [cran_check()], prints a compact summary, optionally emits GitHub
#' Actions annotations, and signals an error when findings reach the configured
#' threshold. Because failure is signalled as an R error rather than a call to
#' `quit()`, `Rscript -e 'cranbrain::cran_check_ci()'` exits non-zero on
#' failure while the function itself remains testable.
#'
#' Suppressed findings (see [cran_suppressions()]) are excluded unless
#' `include_suppressed = TRUE`. Active suppressions that no longer match any
#' finding are reported as stale so the `.cranbrain` file stays clean.
#'
#' @param path Path to an R package source directory.
#' @param fail_on Findings at or above this level cause failure: `"error"`
#'   fails on errors, `"warning"` also on warnings, `"review"` also on review
#'   flags, and `"never"` never fails.
#' @param include_checklist Include manual checklist rules in the report.
#'   Checklist items never cause failure.
#' @param include_suppressed Count suppressed findings toward the threshold.
#' @param annotations `"github"` to emit GitHub Actions workflow-command
#'   annotations on standard output, `"none"` for summary text only.
#'
#' @return The `cranbrain_report`, invisibly. An error of class
#'   `cranbrain_ci_failure` is signalled when the threshold is exceeded.
#' @examples
#' pkg <- tempfile("ci-pkg-")
#' dir.create(pkg, recursive = TRUE)
#' writeLines(
#'   c(
#'     "Package: demo",
#'     "Title: A Demonstration Package",
#'     "Version: 0.0.1",
#'     "Authors@R: person('A', 'B', email = 'a@example.com',",
#'     "    role = c('aut', 'cre'))",
#'     "Description: Shows the CI gate. Nothing more.",
#'     "License: MIT + file LICENSE"
#'   ),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' report <- cran_check_ci(pkg, fail_on = "never")
#' unlink(pkg, recursive = TRUE)
#' @export
cran_check_ci <- function(path = ".",
                          fail_on = c("error", "warning", "review", "never"),
                          include_checklist = FALSE,
                          include_suppressed = FALSE,
                          annotations = c("none", "github")) {
  fail_on <- match.arg(fail_on)
  annotations <- match.arg(annotations)

  report <- cran_check(path, include_checklist = include_checklist)

  stale <- attr(report, "stale_suppressions")
  if (!is.null(stale) && nrow(stale)) {
    warning(
      nrow(stale), " suppression(s) in .cranbrain no longer match any ",
      "finding and can be removed: ",
      paste(stale$rule, collapse = ", "),
      call. = FALSE
    )
  }

  active <- report
  if (!isTRUE(include_suppressed) && "suppressed" %in% names(report)) {
    active <- report[!report$suppressed %in% TRUE, , drop = FALSE]
  }

  if (identical(annotations, "github") && nrow(active)) {
    for (i in seq_len(nrow(active))) {
      cat(cb_gh_annotation(active[i, , drop = FALSE]), "\n", sep = "")
    }
  }

  counts <- cb_report_counts(active)
  suppressed_count <- if ("suppressed" %in% names(report)) {
    sum(report$suppressed, na.rm = TRUE)
  } else {
    0L
  }
  cat(sprintf(
    "cranbrain: %d error, %d warning, %d review, %d checklist (%d suppressed)\n",
    counts[["error"]], counts[["warning"]], counts[["review"]],
    counts[["checklist"]], suppressed_count
  ))

  failing <- switch(
    fail_on,
    never = 0L,
    error = counts[["error"]],
    warning = counts[["error"]] + counts[["warning"]],
    review = counts[["error"]] + counts[["warning"]] + counts[["review"]]
  )
  if (failing > 0L) {
    stop(
      errorCondition(
        sprintf(
          "cranbrain found %d finding(s) at or above the '%s' threshold.",
          failing, fail_on
        ),
        class = c("cranbrain_ci_failure", "error", "condition")
      )
    )
  }
  invisible(report)
}
