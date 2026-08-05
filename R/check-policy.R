cb_check_policy <- function(path, files) {
  rel <- cb_slash(cb_rel_path(files, path))
  r_files <- files[grepl("\\.[Rr]$", files)]
  package_r <- files[grepl("(^|/)R/.*\\.[Rr]$", rel)]
  check_context <- files[grepl("(^|/)(tests|vignettes|demo|man)/", rel)]

  findings <- list(cb_check_policy_maintainer(path))

  # Source packages must not ship compiled output. Static libraries and
  # object files are included because CRAN expects them to be built from the
  # corresponding source during installation.
  binary <- grepl(
    "\\.(?:exe|dll|so|dylib|o|obj|a|lib)$",
    rel,
    ignore.case = TRUE,
    perl = TRUE
  )
  if (any(binary)) {
    findings[[length(findings) + 1L]] <- cb_bind(lapply(rel[binary], function(file) {
      cb_finding(
        "POL-CODE-002", file, NA_integer_, file,
        "A compiled executable, library, or object file is bundled in the source package."
      )
    }))
  }

  java_binary <- grepl("\\.(?:class|jar)$", rel, ignore.case = TRUE)
  has_java_source <- any(grepl("^java/.*\\.java$", rel, ignore.case = TRUE))
  if (any(java_binary) && !has_java_source) {
    findings[[length(findings) + 1L]] <- cb_bind(lapply(
      rel[java_binary],
      function(file) cb_finding(
        "POL-CODE-002", file, NA_integer_, file,
        "Bundled Java bytecode has no Java source in the top-level java directory; verify that convertible source is supplied.",
        severity = "review", mode = "heuristic"
      )
    ))
  }

  findings[[length(findings) + 1L]] <- cb_line_hits(
    r_files, path,
    "(?<![[:alnum:]_.])(?:q|quit)\\s*\\(",
    "POL-CODE-003",
    "Package R code calls q()/quit(), which can terminate the hosting R process.",
    strip_r_literals = TRUE
  )

  compiled <- files[grepl("\\.(?:c|cc|cpp|cxx|h|hh|hpp|hxx)$", rel,
                          ignore.case = TRUE)]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    compiled, path,
    "\\b(?:assert|abort|exit|_Exit|quick_exit|std::terminate)\\s*\\(",
    "POL-CODE-003",
    "Compiled code appears able to terminate the R process; return an error to R instead."
  )
  fortran <- files[grepl("\\.(?:f|for|f77|f90|f95|f03|f08)$", rel,
                         ignore.case = TRUE)]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    fortran, path,
    "^\\s*(?:error\\s+)?stop\\b",
    "POL-CODE-003",
    "Fortran STOP can terminate the R process; return control and report the error to R instead.",
    ignore_case = TRUE
  )

  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r, path,
    "\\b(?:assignInNamespace|unlockBinding)\\s*\\(",
    "POL-CODE-004",
    "Package code appears to alter a loaded namespace or locked binding.",
    strip_r_literals = TRUE
  )

  findings[[length(findings) + 1L]] <- cb_line_hits(
    check_context, path,
    "\\b(?:browseURL|shell\\.exec)\\s*\\(",
    "POL-CODE-005",
    "Check-time content appears to launch a browser, viewer, or external application; verify that it is interactive-only or explicitly closed.",
    strip_r_literals = TRUE
  )

  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r, path,
    "\\.Internal\\s*\\(",
    "POL-CODE-006",
    ".Internal() accesses an unsupported internal R API. Use a documented public API.",
    strip_r_literals = TRUE
  )
  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r, path,
    "[[:alnum:]_.]+:::[[:alnum:]_.]+",
    "POL-CODE-006",
    "Triple-colon access targets an undocumented object; replace it with a public API or document explicit maintainer agreement.",
    strip_r_literals = TRUE,
    severity = "review", mode = "heuristic"
  )

  # Common curl/httr-style spellings for disabling certificate or hostname
  # verification. This deliberately targets explicit false/zero values.
  findings[[length(findings) + 1L]] <- cb_line_hits(
    r_files, path,
    "\\b(?:ssl_verifypeer|ssl_verifyhost|ssl_verify_peer|ssl_verify_host|verify_peer|verify_host)\\s*=\\s*(?:FALSE|0L?)\\b",
    "POL-SEC-001",
    "SSL/TLS peer or hostname verification is explicitly disabled.",
    strip_r_literals = TRUE,
    ignore_case = TRUE
  )

  cb_bind(findings)
}

cb_check_policy_maintainer <- function(path) {
  desc_path <- file.path(path, "DESCRIPTION")
  if (!file.exists(desc_path)) return(cb_empty_findings())
  desc <- tryCatch(read.dcf(desc_path), error = function(e) NULL)
  if (is.null(desc)) return(cb_empty_findings())
  value <- function(field) {
    if (field %in% colnames(desc)) trimws(desc[1L, field]) else ""
  }

  authors <- value("Authors@R")
  if (nzchar(authors)) {
    creators <- gregexpr("['\"]cre['\"]", authors, perl = TRUE)[[1L]]
    creator_count <- if (identical(creators, -1L)) 0L else length(creators)
    has_email <- grepl(
      "[[:alnum:]._%+-]+@[[:alnum:].-]+\\.[[:alpha:]]{2,}",
      authors,
      perl = TRUE
    )
    if (creator_count == 1L && has_email) return(cb_empty_findings())
    return(cb_finding(
      "POL-DESC-001", "DESCRIPTION", NA_integer_, authors,
      paste0(
        "Authors@R should identify exactly one creator ('cre') and include ",
        "a working email address; detected ", creator_count,
        " creator role(s) and email=", has_email, "."
      )
    ))
  }

  maintainer <- value("Maintainer")
  valid_legacy <- grepl("^.+<[^<>[:space:]]+@[^<>[:space:]]+>$", maintainer)
  if (valid_legacy) return(cb_empty_findings())
  cb_finding(
    "POL-DESC-001", "DESCRIPTION", NA_integer_, maintainer,
    "DESCRIPTION does not identify one human maintainer with a valid email address."
  )
}
