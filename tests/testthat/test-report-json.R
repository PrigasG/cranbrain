test_that("json reports are written with schema and findings", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() print('hi')",
    file.path(path, "R", "bad.R")
  )
  report <- cran_check(path, include_checklist = TRUE)
  output <- tempfile(fileext = ".json")
  on.exit(unlink(output), add = TRUE)

  expect_true(file.exists(write_cran_report(report, output)))
  contents <- paste(readLines(output, warn = FALSE), collapse = "\n")
  expect_match(contents, "\"generator\": \"cranbrain\"", fixed = TRUE)
  expect_match(contents, "\"schema_version\": 1", fixed = TRUE)
  expect_match(contents, "\"package\": \"examplepkg\"", fixed = TRUE)
  expect_match(contents, "\"rule_id\": \"CB-CODE-003\"", fixed = TRUE)
  expect_match(contents, "\"suppressed\": false", fixed = TRUE)

  if (requireNamespace("jsonlite", quietly = TRUE)) {
    parsed <- jsonlite::fromJSON(contents)
    expect_identical(parsed$package, "examplepkg")
    expect_true(nrow(parsed$findings) == nrow(report))
  }
})

test_that("format is inferred from the file extension", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  report <- cran_check(path)

  md <- tempfile(fileext = ".md")
  json <- tempfile(fileext = ".json")
  on.exit(unlink(c(md, json)), add = TRUE)
  write_cran_report(report, md)
  write_cran_report(report, json)
  expect_match(readLines(md, warn = FALSE)[[1L]], "^# cranbrain")
  expect_match(readLines(json, warn = FALSE)[[1L]], "^\\{")
})

test_that("json strings escape control characters and quotes", {
  escaped <- cranbrain:::cb_json_scalar("a\"b\\c\nd\te")
  expect_identical(escaped, "\"a\\\"b\\\\c\\nd\\te\"")
  expect_identical(cranbrain:::cb_json_scalar(NA_character_), "null")
  expect_identical(cranbrain:::cb_json_scalar(TRUE), "true")
  expect_identical(cranbrain:::cb_json_scalar(3L), "3")
})
