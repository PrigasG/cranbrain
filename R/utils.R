`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0L || is.na(x[[1L]])) y else x
}

cb_slash <- function(path) {
  gsub("\\\\", "/", path)
}

cb_rel_path <- function(path, root) {
  path <- cb_slash(normalizePath(path, winslash = "/", mustWork = FALSE))
  root <- cb_slash(normalizePath(root, winslash = "/", mustWork = FALSE))
  sub(paste0("^", cb_regex_escape(root), "/?"), "", path)
}

cb_regex_escape <- function(x) {
  gsub("([][{}()+*^$|\\\\?.])", "\\\\\\1", x)
}

cb_read_lines <- function(path) {
  tryCatch(
    {
      lines <- suppressWarnings(readLines(
        path,
        warn = FALSE,
        encoding = "bytes",
        skipNul = TRUE
      ))
      utf8 <- suppressWarnings(iconv(
        lines,
        from = "UTF-8",
        to = "UTF-8",
        sub = NA_character_
      ))
      invalid <- is.na(utf8)
      if (any(invalid)) {
        fallback <- suppressWarnings(iconv(
          lines[invalid],
          from = "",
          to = "UTF-8",
          sub = "\uFFFD"
        ))
        still_invalid <- is.na(fallback)
        if (any(still_invalid)) {
          fallback[still_invalid] <- iconv(
            lines[invalid][still_invalid],
            from = "latin1",
            to = "UTF-8",
            sub = "\uFFFD"
          )
        }
        utf8[invalid] <- fallback
      }
      Encoding(utf8) <- "UTF-8"
      utf8
    },
    error = function(e) character()
  )
}

cb_package_files <- function(path) {
  files <- list.files(
    path,
    recursive = TRUE,
    full.names = TRUE,
    all.files = TRUE,
    no.. = TRUE
  )
  files <- files[file.info(files)$isdir %in% FALSE]
  rel <- cb_rel_path(files, path)
  ignored <- grepl(
    "(^|/)(\\.git|\\.Rproj\\.user|renv/library|packrat/lib|[^/]+\\.Rcheck)(/|$)",
    rel
  )
  files[!ignored]
}

cb_package_identity <- function(path) {
  description <- file.path(path, "DESCRIPTION")
  if (!file.exists(description)) {
    return(list(name = basename(path), version = NA_character_))
  }
  fields <- tryCatch(
    read.dcf(description, fields = c("Package", "Version")),
    error = function(e) NULL
  )
  if (is.null(fields)) {
    return(list(name = basename(path), version = NA_character_))
  }
  list(
    name = unname(fields[1L, "Package"]),
    version = unname(fields[1L, "Version"])
  )
}

cb_package_label <- function(report) {
  name <- attr(report, "package_name") %||% "package"
  version <- attr(report, "package_version")
  if (is.null(version) || length(version) == 0L ||
      is.na(version[[1L]]) || !nzchar(version[[1L]])) {
    return(name)
  }
  paste(name, version[[1L]])
}

cb_finding <- function(rule_id, file = NA_character_, line = NA_integer_,
                       evidence = NA_character_, message = NA_character_,
                       severity = NULL, mode = NULL) {
  rules <- cran_rules()
  rule <- rules[rules$id == rule_id, , drop = FALSE]
  if (!nrow(rule)) {
    stop("Unknown cranbrain rule ID: ", rule_id, call. = FALSE)
  }
  data.frame(
    rule_id = rule$id,
    severity = severity %||% rule$severity,
    category = rule$category,
    mode = mode %||% rule$mode,
    authority = rule$authority,
    title = rule$title,
    file = file,
    line = as.integer(line),
    evidence = evidence,
    message = message %||% rule$title,
    fix = rule$fix,
    source = rule$source,
    last_verified = rule$last_verified,
    stringsAsFactors = FALSE
  )
}

cb_empty_findings <- function() {
  out <- cb_finding("CB-GEN-001")
  out[0, , drop = FALSE]
}

cb_action_label <- function(severity, mode) {
  ifelse(
    mode == "checklist",
    "Checklist guidance",
    ifelse(
      severity == "error",
      "Suggested fix",
      ifelse(
        severity == "warning",
        "Recommended action",
        "Review guidance"
      )
    )
  )
}

cb_display_status <- function(severity, mode) {
  ifelse(mode == "checklist", "checklist", severity)
}

cb_report_counts <- function(report) {
  status <- cb_display_status(report$severity, report$mode)
  c(
    error = sum(status == "error"),
    warning = sum(status == "warning"),
    review = sum(status == "review"),
    checklist = sum(status == "checklist")
  )
}

cb_superassignment_target <- function(evidence) {
  match <- regexec(
    "^\\s*([.[:alpha:]_][.[:alnum:]_]*)\\s*<<-",
    evidence,
    perl = TRUE
  )
  parts <- regmatches(evidence, match)[[1L]]
  if (length(parts) < 2L) NA_character_ else parts[[2L]]
}

cb_safe_test_superassignment <- function(path, file, line, evidence) {
  if (is.na(file) || is.na(line) ||
      !grepl("(^|/)tests/(testthat/)?", cb_slash(file))) {
    return(FALSE)
  }
  target <- cb_superassignment_target(evidence)
  if (is.na(target)) return(FALSE)

  lines <- cb_read_lines(file.path(path, file))
  if (!length(lines) || line <= 1L || line > length(lines)) return(FALSE)
  before <- lines[seq_len(line - 1L)]
  test_starts <- grep("\\btest_that\\s*\\(", before, perl = TRUE)
  start <- if (length(test_starts)) max(test_starts) else 1L
  block <- before[seq.int(start, length(before))]
  assignment <- paste0(
    "^\\s*",
    cb_regex_escape(target),
    "\\s*(?:<-|=(?!=))"
  )
  any(grepl(assignment, cb_strip_r_literals(block), perl = TRUE))
}

cb_annotate_dismissals <- function(report, path) {
  if (!nrow(report)) {
    report$can_dismiss <- character()
    report$dismiss_reason <- character()
    return(report)
  }

  status <- cb_display_status(report$severity, report$mode)
  report$can_dismiss <- ifelse(
    status == "checklist",
    "After confirming",
    ifelse(status %in% c("review", "warning"), "Only if verified", "No")
  )
  report$dismiss_reason <- ifelse(
    status == "checklist",
    "This is a manual reminder, not evidence of a defect.",
    ifelse(
      status == "review",
      "Static analysis cannot prove whether this context is safe.",
      ifelse(
        status == "warning",
        "Review the evidence before deciding whether a change is necessary.",
        "This finding indicates a likely package problem."
      )
    )
  )

  superassignment <- report$rule_id == "CB-CODE-007" &
    grepl("<<-", report$evidence, fixed = TRUE)
  candidates <- which(superassignment)
  for (i in candidates) {
    if (cb_safe_test_superassignment(
      path,
      report$file[[i]],
      report$line[[i]],
      report$evidence[[i]]
    )) {
      report$can_dismiss[[i]] <- "Yes"
      report$dismiss_reason[[i]] <- paste0(
        "Test-only closure assignment targets `",
        cb_superassignment_target(report$evidence[[i]]),
        "`, which is defined earlier in the same test block."
      )
    }
  }
  report
}

cb_bind <- function(x) {
  x <- Filter(function(item) !is.null(item) && nrow(item) > 0L, x)
  if (!length(x)) return(cb_empty_findings())
  x <- do.call(rbind, x)
  rownames(x) <- NULL
  x
}

cb_strip_r_literals <- function(lines) {
  vapply(lines, function(line) {
    chars <- strsplit(line, "", fixed = TRUE)[[1L]]
    if (!length(chars)) return("")
    out <- chars
    quote <- ""
    escaped <- FALSE
    for (i in seq_along(chars)) {
      ch <- chars[[i]]
      if (nzchar(quote)) {
        out[[i]] <- " "
        if (escaped) {
          escaped <- FALSE
        } else if (identical(ch, "\\")) {
          escaped <- TRUE
        } else if (identical(ch, quote)) {
          quote <- ""
        }
      } else if (ch %in% c("\"", "'")) {
        quote <- ch
        out[[i]] <- " "
      } else if (identical(ch, "#")) {
        out[i:length(out)] <- " "
        break
      }
    }
    paste0(out, collapse = "")
  }, character(1L), USE.NAMES = FALSE)
}

# Returns the line numbers belonging to function definitions whose start line
# matches `start_pattern`, using brace balancing to find the end of each body.
cb_function_block_lines <- function(lines, start_pattern) {
  starts <- grep(start_pattern, lines, perl = TRUE)
  if (!length(starts)) return(integer())
  unique(unlist(lapply(starts, function(start) {
    balance <- 0L
    opened <- FALSE
    end <- length(lines)
    for (i in start:length(lines)) {
      opens <- lengths(regmatches(lines[[i]], gregexpr("\\{", lines[[i]])))
      closes <- lengths(regmatches(lines[[i]], gregexpr("\\}", lines[[i]])))
      if (opens > 0L) opened <- TRUE
      balance <- balance + opens - closes
      if (opened && balance <= 0L) {
        end <- i
        break
      }
    }
    seq.int(start, end)
  })))
}

cb_print_method_lines <- function(lines) {
  cb_function_block_lines(
    lines,
    "^\\s*print\\.[[:alnum:]_.]+\\s*<-\\s*function\\b"
  )
}

cb_startup_hook_lines <- function(lines) {
  cb_function_block_lines(
    lines,
    "^\\s*\\.on(?:Load|Attach)\\s*(?:<-|=)\\s*function\\b"
  )
}

cb_restored_state_lines <- function(lines) {
  state_call <- "\\b(?:options|par|setwd|Sys\\.setLanguage)\\s*\\("
  restoration <- grep(
    paste0("\\bon\\.exit\\s*\\([^\\n]*", state_call),
    lines,
    perl = TRUE
  )
  if (!length(restoration)) return(integer())
  restored <- restoration
  for (line in restoration) {
    if (line <= 1L) next
    balance <- 0L
    candidates <- rev(seq.int(max(1L, line - 50L), line - 1L))
    for (candidate in candidates) {
      text <- lines[[candidate]]
      if (!nzchar(trimws(text)) || grepl("^\\s*#", text)) next
      opens <- gregexpr("(", text, fixed = TRUE)[[1L]]
      closes <- gregexpr(")", text, fixed = TRUE)[[1L]]
      n_open <- if (opens[[1L]] == -1L) 0L else length(opens)
      n_close <- if (closes[[1L]] == -1L) 0L else length(closes)
      balance <- balance + n_close - n_open
      if (grepl(state_call, text, perl = TRUE) && balance <= 0L) {
        restored <- c(restored, candidate)
        break
      }
      # Once the immediately preceding complete expression is reached, do
      # not exempt an older, unrelated state change.
      if (balance <= 0L) break
    }
  }
  unique(restored)
}

cb_line_hits <- function(files, root, pattern, rule_id, message,
                         perl = TRUE, ignore_case = FALSE,
                         strip_r_literals = FALSE,
                         exclude_print_methods = FALSE,
                         exclude_pattern = NULL,
                         restrict_lines_fn = NULL,
                         exclude_lines_fn = NULL,
                         severity = NULL, mode = NULL) {
  hits <- lapply(files, function(file) {
    lines <- cb_read_lines(file)
    searched <- lines
    if (isTRUE(strip_r_literals) &&
        tolower(tools::file_ext(file)) == "r") {
      searched <- cb_strip_r_literals(lines)
    }
    idx <- grep(pattern, searched, perl = perl, ignore.case = ignore_case)
    if (is.function(restrict_lines_fn)) {
      idx <- intersect(idx, restrict_lines_fn(searched))
    }
    if (is.function(exclude_lines_fn)) {
      idx <- setdiff(idx, exclude_lines_fn(searched))
    }
    if (isTRUE(exclude_print_methods)) {
      idx <- setdiff(idx, cb_print_method_lines(searched))
    }
    if (!is.null(exclude_pattern)) {
      idx <- idx[!grepl(exclude_pattern, searched[idx], perl = TRUE)]
    }
    if (!length(idx)) return(NULL)
    do.call(rbind, lapply(idx, function(i) {
      cb_finding(
        rule_id,
        cb_rel_path(file, root),
        i,
        trimws(lines[[i]]),
        message,
        severity = severity,
        mode = mode
      )
    }))
  })
  cb_bind(hits)
}
