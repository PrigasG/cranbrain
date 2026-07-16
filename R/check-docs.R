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
  }

  cb_bind(findings)
}
