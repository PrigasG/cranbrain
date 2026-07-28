cb_check_docs <- function(path, files) {
  findings <- list()
  rd <- files[tolower(tools::file_ext(files)) == "rd"]

  if (length(rd)) {
    missing_value <- lapply(rd, function(file) {
      lines <- cb_read_lines(file)
      text <- paste(lines, collapse = "\n")
      is_non_function <- grepl(
        "\\\\docType\\{(?:data|package)\\}",
        text,
        perl = TRUE
      )
      has_value <- grepl("\\\\value\\s*\\{", text)
      if (!is_non_function && !has_value) {
        cb_finding(
          "CB-DOC-001", cb_rel_path(file, path), NA_integer_,
          NA_character_, "Function documentation has no \\value{} section."
        )
      }
    })
    findings[[length(findings) + 1L]] <- cb_bind(missing_value)

    findings[[length(findings) + 1L]] <- cb_line_hits(
      rd, path, "\\\\dontrun\\s*\\{", "CB-GEN-002",
      "Review whether \\dontrun{} is truly necessary; use if (interactive()), \\donttest{}, or an executable toy example when appropriate."
    )

    # Informational ratio (no policy threshold exists): how many example
    # sections use \dontrun at all. High ratios attract reviewer attention
    # because wrapped examples are never executed by checks.
    with_examples <- 0L
    with_dontrun <- 0L
    for (file in rd) {
      text <- paste(cb_read_lines(file), collapse = "\n")
      if (grepl("\\\\examples\\s*\\{", text)) {
        with_examples <- with_examples + 1L
        if (grepl("\\\\dontrun\\s*\\{", text)) {
          with_dontrun <- with_dontrun + 1L
        }
      }
    }
    if (with_dontrun > 0L && with_examples > 0L) {
      findings[[length(findings) + 1L]] <- cb_finding(
        "CB-GEN-002", "man", NA_integer_,
        sprintf("%d of %d example section(s) use \\dontrun{}",
                with_dontrun, with_examples),
        "Informational ratio: reviewers look closely when many examples are wrapped, because wrapped examples are never executed during checks.",
        severity = "review",
        mode = "heuristic"
      )
    }
  }

  # POL-NET-003: plain-http links in user-facing documentation. Review only;
  # not every http:// documentation URL has an https equivalent.
  rel <- cb_slash(cb_rel_path(files, path))
  doc_files <- files[
    grepl("^DESCRIPTION$|^(README|NEWS)\\.md$|^man/.*\\.Rd$|^vignettes/", rel)
  ]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    doc_files, path,
    "http://(?!localhost|127\\.0\\.0\\.1)",
    "POL-NET-003",
    "Documentation links to a plain-http URL; switch to https:// where the site supports it."
  )

  cb_bind(findings)
}
