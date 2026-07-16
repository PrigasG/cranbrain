cb_check_description <- function(path) {
  desc_path <- file.path(path, "DESCRIPTION")
  if (!file.exists(desc_path)) {
    return(cb_finding(
      "CB-DESC-005", "DESCRIPTION", NA_integer_, NA_character_,
      "No DESCRIPTION file was found; this does not appear to be an R package."
    ))
  }

  desc <- tryCatch(
    read.dcf(desc_path),
    error = function(e) NULL
  )
  if (is.null(desc)) {
    return(cb_finding(
      "CB-DESC-005", "DESCRIPTION", NA_integer_, NA_character_,
      "DESCRIPTION could not be parsed as Debian Control Format."
    ))
  }

  value <- function(field) {
    if (field %in% colnames(desc)) trimws(desc[1L, field]) else ""
  }
  findings <- list()

  description <- value("Description")
  sentences <- gregexpr("[.!?](?:\\s|$)", description, perl = TRUE)[[1L]]
  sentence_count <- if (identical(sentences, -1L)) 0L else length(sentences)
  if (!nzchar(description) || sentence_count < 2L) {
    findings[[length(findings) + 1L]] <- cb_finding(
      "CB-GEN-001", "DESCRIPTION", NA_integer_, description,
      "The Description field appears to contain fewer than two sentences."
    )
  }

  title <- value("Title")
  suggested_title <- unname(tools::toTitleCase(title))
  if (nzchar(title) && !isTRUE(title == suggested_title)) {
    findings[[length(findings) + 1L]] <- cb_finding(
      "CB-DESC-004", "DESCRIPTION", NA_integer_, title,
      paste0("Title may not be in title case. Suggested starting point: ",
             suggested_title)
    )
  }

  if (!nzchar(value("Authors@R"))) {
    findings[[length(findings) + 1L]] <- cb_finding(
      "CB-DESC-005", "DESCRIPTION", NA_integer_, NA_character_,
      "DESCRIPTION does not declare Authors@R."
    )
  }

  license <- value("License")
  license_file <- file.exists(file.path(path, "LICENSE")) ||
    file.exists(file.path(path, "LICENCE"))
  references_file <- grepl("\\+\\s*file\\s+LICEN[CS]E", license, ignore.case = TRUE)
  if (references_file && !license_file) {
    findings[[length(findings) + 1L]] <- cb_finding(
      "CB-DESC-003", "DESCRIPTION", NA_integer_, license,
      "License references a file, but LICENSE/LICENCE is missing."
    )
  }
  if (!references_file && license_file) {
    findings[[length(findings) + 1L]] <- cb_finding(
      "CB-DESC-003", "LICENSE", NA_integer_, license,
      "A LICENSE/LICENCE file exists but the License field does not reference it; confirm that the file is required."
    )
  }

  cb_bind(findings)
}
