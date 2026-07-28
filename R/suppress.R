cb_normalize_ws <- function(x) {
  gsub("\\s+", " ", trimws(x))
}

#' Read a cranbrain suppression file
#'
#' Reads `.cranbrain`, a Debian Control Format (DCF) file at the package root
#' that records reviewed, deliberately dismissed findings. Each record is
#' separated by a blank line:
#'
#' ```
#' Rule: CB-CODE-003
#' File: R/geocode-report.R
#' Evidence: cat(title
#' Reason: Output is used exclusively by print.locatr_report().
#' Expires: 2027-01-01
#' ```
#'
#' `Rule` and `Reason` are required. `File` is an optional path glob matched
#' against the finding location (so `tests/testthat/*` suppresses an idiom
#' across all test files). `Evidence` is an optional substring matched against
#' the finding's evidence after collapsing whitespace, which keeps suppressions
#' stable across reformatting; line numbers are deliberately not supported
#' because they change with every edit. `Expires` (`YYYY-MM-DD`) deactivates a
#' suppression after the given date.
#'
#' Add `^\\.cranbrain$` to `.Rbuildignore` so the file never ships in the
#' tarball; suppressions are applied when checking the source directory, which
#' is where continuous integration runs.
#'
#' @param path Path to a package source directory.
#' @return A data frame with one row per suppression and columns `rule`,
#'   `file`, `evidence`, `reason`, `expires`, `expired`, and `active`. Returns
#'   a zero-row data frame when no suppression file exists.
#' @examples
#' suppressions <- cran_suppressions(system.file(package = "cranbrain"))
#' nrow(suppressions)
#' @export
cran_suppressions <- function(path = ".") {
  empty <- data.frame(
    rule = character(),
    file = character(),
    evidence = character(),
    reason = character(),
    expires = character(),
    expired = logical(),
    active = logical(),
    stringsAsFactors = FALSE
  )
  file <- file.path(path, ".cranbrain")
  if (!file.exists(file)) return(empty)

  records <- tryCatch(
    read.dcf(file, all = TRUE),
    error = function(e) {
      warning("The .cranbrain suppression file could not be parsed: ",
              conditionMessage(e), call. = FALSE)
      NULL
    }
  )
  if (is.null(records) || !nrow(records)) return(empty)

  field <- function(name) {
    if (name %in% names(records)) {
      trimws(as.character(records[[name]]))
    } else {
      rep(NA_character_, nrow(records))
    }
  }

  out <- data.frame(
    rule = field("Rule"),
    file = field("File"),
    evidence = field("Evidence"),
    reason = field("Reason"),
    expires = field("Expires"),
    stringsAsFactors = FALSE
  )

  invalid <- is.na(out$rule) | !nzchar(out$rule) |
    is.na(out$reason) | !nzchar(out$reason)
  if (any(invalid)) {
    warning(
      sum(invalid), " suppression record(s) in .cranbrain are missing the ",
      "required Rule or Reason field and were ignored.",
      call. = FALSE
    )
  }

  expired <- rep(FALSE, nrow(out))
  has_expiry <- !is.na(out$expires) & nzchar(out$expires)
  if (any(has_expiry)) {
    parsed <- as.Date(out$expires[has_expiry], format = "%Y-%m-%d")
    bad_date <- is.na(parsed)
    if (any(bad_date)) {
      warning("Some .cranbrain Expires values are not valid YYYY-MM-DD dates ",
              "and were treated as unexpired.", call. = FALSE)
    }
    expired[has_expiry][!bad_date] <- parsed[!bad_date] < Sys.Date()
  }
  if (any(expired)) {
    warning(
      sum(expired), " suppression record(s) in .cranbrain have expired and ",
      "no longer apply. Re-verify or remove them.",
      call. = FALSE
    )
  }

  out$expired <- expired
  out$active <- !invalid & !expired
  out
}

cb_suppression_matches <- function(report, suppression) {
  matches <- report$rule_id == suppression$rule

  file <- suppression$file
  if (!is.na(file) && nzchar(file)) {
    pattern <- utils::glob2rx(cb_slash(file))
    matches <- matches & !is.na(report$file) &
      grepl(pattern, cb_slash(report$file))
  }

  evidence <- suppression$evidence
  if (!is.na(evidence) && nzchar(evidence)) {
    needle <- cb_normalize_ws(evidence)
    matches <- matches & !is.na(report$evidence) &
      vapply(
        cb_normalize_ws(report$evidence),
        function(hay) grepl(needle, hay, fixed = TRUE),
        logical(1L),
        USE.NAMES = FALSE
      )
  }

  matches
}

cb_apply_suppressions <- function(report, path) {
  report$suppressed <- rep(FALSE, nrow(report))
  report$suppression_reason <- rep(NA_character_, nrow(report))

  suppressions <- cran_suppressions(path)
  attr(report, "suppressions") <- suppressions
  active <- suppressions[suppressions$active, , drop = FALSE]
  if (!nrow(active)) {
    attr(report, "stale_suppressions") <- active
    return(report)
  }
  if (!nrow(report)) {
    attr(report, "stale_suppressions") <- active
    return(report)
  }

  matched_any <- rep(FALSE, nrow(active))
  for (i in seq_len(nrow(active))) {
    hits <- cb_suppression_matches(report, active[i, , drop = FALSE])
    matched_any[[i]] <- any(hits)
    newly <- hits & !report$suppressed
    report$suppressed[newly] <- TRUE
    report$suppression_reason[newly] <- active$reason[[i]]
  }

  attr(report, "stale_suppressions") <-
    active[!matched_any, , drop = FALSE]
  report
}
