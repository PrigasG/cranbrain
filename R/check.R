#' Run knowledge-based CRAN preflight checks
#'
#' Scans an R package for common submission issues described in the CRAN
#' Cookbook and CRAN Repository Policy. This complements, rather than replaces,
#' `R CMD check`, win-builder, and human review.
#'
#' @param path Path to an R package source directory.
#' @param include_checklist If `TRUE`, append checklist-only rules that require
#'   human review.
#' @param suppressions If `TRUE`, apply the `.cranbrain` suppression file at
#'   the package root (see [cran_suppressions()]). Suppressed findings stay in
#'   the report with `suppressed = TRUE` so callers can decide how to treat
#'   them.
#'
#' @return A `cranbrain_report` data frame. Each row contains a rule ID,
#' severity, source location, evidence, explanation, suggested fix, source
#' URL, and the date on which the rule was last verified.
#' @examples
#' pkg <- tempfile("demo-pkg-")
#' dir.create(file.path(pkg, "R"), recursive = TRUE)
#' writeLines(
#'   c(
#'     "Package: demo",
#'     "Title: A Demonstration Package",
#'     "Version: 0.0.1",
#'     "Authors@R: person('A', 'B', email = 'a@example.com',",
#'     "    role = c('aut', 'cre'))",
#'     "Description: Shows a cranbrain report. Nothing more.",
#'     "License: MIT + file LICENSE"
#'   ),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' writeLines("f <- function() print('hi')", file.path(pkg, "R", "f.R"))
#' report <- cran_check(pkg)
#' print(report)
#' unlink(pkg, recursive = TRUE)
#' @export
cran_check <- function(path = ".", include_checklist = FALSE,
                       suppressions = TRUE) {
  if (length(path) != 1L || is.na(path) || !dir.exists(path)) {
    stop("`path` must name an existing package directory.", call. = FALSE)
  }
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  identity <- cb_package_identity(path)
  files <- cb_package_files(path)

  findings <- cb_bind(list(
    cb_check_description(path),
    cb_check_docs(path, files),
    cb_check_code(path, files),
    cb_check_policy(path, files),
    cb_check_size(path, files)
  ))

  if (isTRUE(include_checklist)) {
    rules <- cran_rules()
    checklist <- rules[rules$mode == "checklist", , drop = FALSE]
    checklist_findings <- lapply(seq_len(nrow(checklist)), function(i) {
      cb_finding(
        checklist$id[[i]], NA_character_, NA_integer_, NA_character_,
        paste0("Manual checklist: ", checklist$title[[i]])
      )
    })
    findings <- cb_bind(c(list(findings), checklist_findings))
  }

  findings <- cb_annotate_dismissals(findings, path)

  if (nrow(findings)) {
    order_key <- match(findings$severity, c("error", "warning", "review"))
    findings <- findings[order(order_key, findings$rule_id, findings$file,
                               findings$line, na.last = TRUE), , drop = FALSE]
    rownames(findings) <- NULL
  }

  # Applied after row ordering because data frame subsetting drops the
  # suppression attributes this step attaches.
  if (isTRUE(suppressions)) {
    findings <- cb_apply_suppressions(findings, path)
  } else {
    findings$suppressed <- rep(FALSE, nrow(findings))
    findings$suppression_reason <- rep(NA_character_, nrow(findings))
  }
  class(findings) <- c("cranbrain_report", "data.frame")
  attr(findings, "package_path") <- path
  attr(findings, "package_name") <- identity$name
  attr(findings, "package_version") <- identity$version
  attr(findings, "checked_at") <- Sys.time()
  findings
}

cb_check_size <- function(path, files) {
  bytes <- sum(file.info(files)$size, na.rm = TRUE)
  mb <- bytes / 1024^2
  if (mb <= 5) return(cb_empty_findings())
  severity_message <- if (mb > 10) {
    "Package source is above 10 MB, the usual tarball upper limit."
  } else {
    "Package source is above the recommended 5 MB threshold."
  }
  cb_finding(
    "CB-GEN-003", ".", NA_integer_,
    sprintf("%.2f MB before building the source tarball", mb),
    severity_message
  )
}

#' Print a cranbrain report
#'
#' @param x A report returned by [cran_check()].
#' @param ... Reserved for future use.
#' @return `x`, invisibly.
#' @rdname cran_check
#' @export
print.cranbrain_report <- function(x, ...) {
  required <- c(
    "severity", "mode", "rule_id", "file", "line", "message", "fix",
    "can_dismiss", "dismiss_reason"
  )
  if (!all(required %in% names(x))) {
    return(NextMethod("print"))
  }
  cat("cranbrain preflight:", cb_package_label(x), "\n")
  suppressed_count <- 0L
  full <- x
  if ("suppressed" %in% names(x)) {
    suppressed_count <- sum(x$suppressed, na.rm = TRUE)
    x <- x[!x$suppressed %in% TRUE, , drop = FALSE]
  }
  if (!nrow(x)) {
    cat("No findings from the enabled checks.\n")
    if (suppressed_count > 0L) {
      cat(suppressed_count,
          "finding(s) suppressed by .cranbrain are hidden.\n")
    }
    return(invisible(full))
  }
  counts <- cb_report_counts(x)
  cat(sprintf(
    "%d finding%s: %d error, %d warning, %d review, %d checklist\n",
    nrow(x), if (nrow(x) == 1L) "" else "s",
    counts[["error"]], counts[["warning"]], counts[["review"]],
    counts[["checklist"]]
  ))
  if (suppressed_count > 0L) {
    cat(suppressed_count, "finding(s) suppressed by .cranbrain are hidden.\n")
  }
  cat("\n")

  # Group findings by rule, status, and dismissal guidance so a repeated
  # idiom (say, 16 test-file superassignments) prints as one block with a
  # count, while rows of the same rule with different severity or dismissal
  # (e.g. CB-CODE-007 errors vs review flags) stay separate.
  shown_locations <- 3L
  group_key <- paste(
    x$rule_id,
    cb_display_status(x$severity, x$mode),
    x$can_dismiss,
    sep = "\r"
  )
  order_first <- tapply(seq_len(nrow(x)), group_key, min)
  keys <- names(sort(order_first))
  for (key in keys) {
    group <- x[group_key == key, , drop = FALSE]
    first <- group[1L, , drop = FALSE]
    status <- toupper(cb_display_status(first$severity, first$mode))
    header <- sprintf("[%s] %s", status, first$rule_id)
    if (nrow(group) > 1L) {
      header <- sprintf("%s (%d locations)", header, nrow(group))
    }
    cat(header, "\n  ", first$message, "\n", sep = "")
    show <- utils::head(seq_len(nrow(group)), shown_locations)
    for (i in show) {
      location <- group$file[[i]]
      if (!is.na(group$line[[i]])) {
        location <- paste0(location, ":", group$line[[i]])
      }
      if (is.na(location) || !nzchar(location)) location <- "package"
      evidence <- group$evidence[[i]]
      cat("    ", location, sep = "")
      if (!is.na(evidence) && nzchar(evidence)) {
        cat("  ", evidence, sep = "")
      }
      cat("\n")
    }
    if (nrow(group) > shown_locations) {
      cat(sprintf("    ... and %d more\n", nrow(group) - shown_locations))
    }
    cat(sprintf(
      "  Can dismiss: %s\n  Reason: %s\n  %s: %s\n\n",
      first$can_dismiss,
      first$dismiss_reason,
      cb_action_label(first$severity, first$mode),
      first$fix
    ))
  }
  invisible(full)
}
