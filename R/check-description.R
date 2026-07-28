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

  findings[[length(findings) + 1L]] <- cb_check_mit_license(path, license)

  cb_bind(findings)
}

# CB-DESC-007: with 'MIT + file LICENSE', CRAN expects the LICENSE file to
# hold only the two template fields, not the full license text.
cb_check_mit_license <- function(path, license) {
  if (!grepl("^MIT\\s*\\+\\s*file\\s+LICEN[CS]E$", license, ignore.case = TRUE)) {
    return(cb_empty_findings())
  }
  license_path <- Find(
    file.exists,
    file.path(path, c("LICENSE", "LICENCE"))
  )
  if (is.null(license_path)) return(cb_empty_findings())

  lines <- cb_read_lines(license_path)
  content <- lines[nzchar(trimws(lines))]
  conforming <- length(content) == 2L &&
    grepl("^YEAR:\\s*[0-9]{4}", content[[1L]]) &&
    grepl("^COPYRIGHT HOLDER:\\s*\\S", content[[2L]])
  if (conforming) return(cb_empty_findings())

  cb_finding(
    "CB-DESC-007", basename(license_path), NA_integer_,
    paste(utils::head(content, 2L), collapse = " | "),
    paste0(
      "The LICENSE file should contain exactly two lines, 'YEAR:' and ",
      "'COPYRIGHT HOLDER:'; a full license text here is a common ",
      "submission problem."
    )
  )
}
