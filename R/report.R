cb_json_string <- function(x) {
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  x <- gsub("\"", "\\\"", x, fixed = TRUE)
  x <- gsub("\r", "\\r", x, fixed = TRUE)
  x <- gsub("\n", "\\n", x, fixed = TRUE)
  x <- gsub("\t", "\\t", x, fixed = TRUE)
  # Remaining control characters (U+0000..U+001F) must be \uXXXX escaped.
  vapply(x, function(s) {
    chars <- strsplit(s, "", fixed = TRUE)[[1L]]
    if (!length(chars)) return("")
    codes <- utf8ToInt(enc2utf8(s))
    control <- which(codes < 32L)
    for (i in control) {
      chars[[i]] <- sprintf("\\u%04x", codes[[i]])
    }
    paste0(chars, collapse = "")
  }, character(1L), USE.NAMES = FALSE)
}

cb_json_scalar <- function(value) {
  if (length(value) != 1L || is.na(value)) return("null")
  if (is.logical(value)) return(if (value) "true" else "false")
  if (is.numeric(value)) return(as.character(value))
  paste0("\"", cb_json_string(as.character(value)), "\"")
}

cb_json_object <- function(fields, indent = "") {
  body <- vapply(seq_along(fields), function(i) {
    paste0(
      indent, "  \"", names(fields)[[i]], "\": ",
      fields[[i]]
    )
  }, character(1L))
  paste0(indent, "{\n", paste(body, collapse = ",\n"), "\n", indent, "}")
}

cb_report_json <- function(report) {
  counts <- cb_report_counts(report)
  suppressed_count <- if ("suppressed" %in% names(report)) {
    sum(report$suppressed, na.rm = TRUE)
  } else {
    0L
  }

  finding_json <- vapply(seq_len(nrow(report)), function(i) {
    row <- report[i, , drop = FALSE]
    fields <- c(
      rule_id = cb_json_scalar(row$rule_id),
      status = cb_json_scalar(cb_display_status(row$severity, row$mode)),
      severity = cb_json_scalar(row$severity),
      mode = cb_json_scalar(row$mode),
      category = cb_json_scalar(row$category),
      title = cb_json_scalar(row$title),
      file = cb_json_scalar(row$file),
      line = cb_json_scalar(row$line),
      evidence = cb_json_scalar(row$evidence),
      message = cb_json_scalar(row$message),
      fix = cb_json_scalar(row$fix),
      source = cb_json_scalar(row$source)
    )
    if ("last_verified" %in% names(row)) {
      fields <- c(
        fields,
        last_verified = cb_json_scalar(row$last_verified)
      )
    }
    if ("authority" %in% names(row)) {
      fields <- c(fields, authority = cb_json_scalar(row$authority))
    }
    if ("can_dismiss" %in% names(row)) {
      fields <- c(
        fields,
        can_dismiss = cb_json_scalar(row$can_dismiss),
        dismiss_reason = cb_json_scalar(row$dismiss_reason)
      )
    }
    if ("suppressed" %in% names(row)) {
      fields <- c(
        fields,
        suppressed = cb_json_scalar(row$suppressed),
        suppression_reason = cb_json_scalar(row$suppression_reason)
      )
    }
    cb_json_object(fields, indent = "    ")
  }, character(1L))

  findings_array <- if (length(finding_json)) {
    paste0("[\n", paste(finding_json, collapse = ",\n"), "\n  ]")
  } else {
    "[]"
  }

  counts_object <- cb_json_object(
    c(
      error = cb_json_scalar(counts[["error"]]),
      warning = cb_json_scalar(counts[["warning"]]),
      review = cb_json_scalar(counts[["review"]]),
      checklist = cb_json_scalar(counts[["checklist"]]),
      suppressed = cb_json_scalar(suppressed_count)
    ),
    indent = "  "
  )

  # Schema v2: the suppression table (active, expired/invalid, and stale
  # entries) ships with the report so the audit trail is machine-readable.
  suppressions <- attr(report, "suppressions")
  stale <- attr(report, "stale_suppressions")
  suppression_json <- if (is.null(suppressions) || !nrow(suppressions)) {
    "[]"
  } else {
    is_stale <- rep(FALSE, nrow(suppressions))
    if (!is.null(stale) && nrow(stale)) {
      key <- function(d) {
        paste(d$rule, d$file, d$evidence, d$reason, sep = "\r")
      }
      is_stale <- key(suppressions) %in% key(stale) & suppressions$active
    }
    rows <- vapply(seq_len(nrow(suppressions)), function(i) {
      row <- suppressions[i, , drop = FALSE]
      cb_json_object(
        c(
          rule = cb_json_scalar(row$rule),
          file = cb_json_scalar(row$file),
          evidence = cb_json_scalar(row$evidence),
          reason = cb_json_scalar(row$reason),
          expires = cb_json_scalar(row$expires),
          expired = cb_json_scalar(row$expired %||% FALSE),
          active = cb_json_scalar(row$active),
          stale = cb_json_scalar(is_stale[[i]])
        ),
        indent = "    "
      )
    }, character(1L))
    paste0("[\n", paste(rows, collapse = ",\n"), "\n  ]")
  }

  checked_at <- attr(report, "checked_at")
  paste0(
    "{\n",
    "  \"generator\": \"cranbrain\",\n",
    "  \"schema_version\": 2,\n",
    "  \"package\": ", cb_json_scalar(attr(report, "package_name") %||% NA), ",\n",
    "  \"version\": ", cb_json_scalar(attr(report, "package_version") %||% NA), ",\n",
    "  \"checked_at\": ",
    cb_json_scalar(
      if (is.null(checked_at)) NA else format(checked_at, "%Y-%m-%dT%H:%M:%S%z")
    ), ",\n",
    "  \"counts\": ", sub("^\\s+", "", counts_object), ",\n",
    "  \"suppressions\": ", suppression_json, ",\n",
    "  \"findings\": ", findings_array, "\n",
    "}"
  )
}

cb_report_markdown <- function(report) {
  counts <- cb_report_counts(report)
  suppressed_count <- if ("suppressed" %in% names(report)) {
    sum(report$suppressed, na.rm = TRUE)
  } else {
    0L
  }
  lines <- c(
    "# cranbrain CRAN preflight report",
    "",
    paste0("- Package: `", cb_package_label(report), "`"),
    paste0("- Findings: ", nrow(report)),
    paste0("- Errors: ", counts[["error"]]),
    paste0("- Warnings: ", counts[["warning"]]),
    paste0("- Review flags: ", counts[["review"]]),
    paste0("- Checklist items: ", counts[["checklist"]]),
    paste0("- Suppressed: ", suppressed_count),
    "",
    "> Errors indicate likely changes. Warnings recommend attention. Review and checklist items require confirmation but do not automatically require code changes.",
    ""
  )

  if (!nrow(report)) {
    return(c(lines, "No findings from the enabled checks.", ""))
  }

  for (i in seq_len(nrow(report))) {
    location <- report$file[[i]]
    if (!is.na(report$line[[i]])) {
      location <- paste0(location, ":", report$line[[i]])
    }
    if (is.na(location) || !nzchar(location)) location <- "package"
    evidence <- report$evidence[[i]]
    suppressed <- "suppressed" %in% names(report) &&
      isTRUE(report$suppressed[[i]])
    lines <- c(
      lines,
      paste0(
        "## ", report$rule_id[[i]], " - ", report$title[[i]],
        if (suppressed) " (suppressed)" else ""
      ),
      "",
      paste0(
        "- Status: **",
        cb_display_status(report$severity[[i]], report$mode[[i]]),
        "**"
      ),
      paste0("- Location: `", location, "`"),
      paste0("- Mode: ", report$mode[[i]]),
      if ("can_dismiss" %in% names(report)) {
        c(
          paste0("- Can dismiss: **", report$can_dismiss[[i]], "**"),
          paste0("- Dismissal reason: ", report$dismiss_reason[[i]])
        )
      } else {
        NULL
      },
      if (suppressed) {
        paste0("- Suppressed by .cranbrain: ",
               report$suppression_reason[[i]])
      } else {
        NULL
      },
      "",
      report$message[[i]],
      "",
      if (!is.na(evidence) && nzchar(evidence)) {
        paste0("Evidence: `", gsub("`", "'", evidence, fixed = TRUE), "`")
      } else {
        NULL
      },
      "",
      paste0(
        cb_action_label(report$severity[[i]], report$mode[[i]]),
        ": ",
        report$fix[[i]]
      ),
      "",
      paste0("Source: ", report$source[[i]]),
      if ("last_verified" %in% names(report)) {
        paste0("Source last verified: ", report$last_verified[[i]])
      } else {
        NULL
      },
      ""
    )
  }
  lines
}

#' Write a CRAN preflight report
#'
#' Writes a Markdown or JSON report suitable for local review or inclusion in
#' continuous integration artifacts. The JSON output uses a stable
#' `schema_version` and includes each finding's dismissal guidance and
#' suppression disposition, so downstream tooling can distinguish active
#' findings from reviewed ones. The packaged JSON Schema is available from
#' `system.file("schema", "cranbrain-report-v2.schema.json",
#' package = "cranbrain")`.
#'
#' @param report A report returned by [cran_check()].
#' @param file Output file path.
#' @param format `"markdown"` or `"json"`. Defaults to `"json"` when `file`
#'   ends in `.json`, otherwise `"markdown"`.
#'
#' @return The normalized output path, invisibly.
#' @examples
#' pkg <- tempfile("report-pkg-")
#' dir.create(pkg, recursive = TRUE)
#' writeLines(
#'   c(
#'     "Package: demo",
#'     "Title: A Demonstration Package",
#'     "Version: 0.0.1",
#'     "Authors@R: person('A', 'B', email = 'a@example.com',",
#'     "    role = c('aut', 'cre'))",
#'     "Description: Shows report output. Nothing more.",
#'     "License: MIT + file LICENSE"
#'   ),
#'   file.path(pkg, "DESCRIPTION")
#' )
#' report <- cran_check(pkg)
#' output <- tempfile(fileext = ".json")
#' write_cran_report(report, output)
#' unlink(c(output, pkg), recursive = TRUE)
#' @export
write_cran_report <- function(report, file = "cranbrain-report.md",
                              format = NULL) {
  if (!inherits(report, "cranbrain_report")) {
    stop("`report` must be returned by cran_check().", call. = FALSE)
  }
  if (length(file) != 1L || is.na(file) || !nzchar(file)) {
    stop("`file` must be a non-empty path.", call. = FALSE)
  }
  if (is.null(format)) {
    format <- if (grepl("\\.json$", file, ignore.case = TRUE)) {
      "json"
    } else {
      "markdown"
    }
  }
  format <- match.arg(format, c("markdown", "json"))

  lines <- if (identical(format, "json")) {
    cb_report_json(report)
  } else {
    cb_report_markdown(report)
  }
  writeLines(lines, file, useBytes = TRUE)
  invisible(normalizePath(file, winslash = "/", mustWork = TRUE))
}
