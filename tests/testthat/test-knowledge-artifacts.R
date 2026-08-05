test_that("Cookbook coverage maps every packaged Cookbook rule", {
  coverage_path <- system.file(
    "coverage", "cran-cookbook.csv", package = "cranbrain"
  )
  expect_true(nzchar(coverage_path))
  coverage <- utils::read.csv(
    coverage_path,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  expect_named(
    coverage,
    c("chapter", "section", "rule_ids", "implementation")
  )
  expect_identical(
    anyDuplicated(paste(coverage$chapter, coverage$section)),
    0L
  )

  mapped <- unlist(strsplit(coverage$rule_ids, "|", fixed = TRUE))
  cookbook <- cran_rules()
  cookbook <- cookbook$id[cookbook$authority == "cookbook"]
  expect_setequal(mapped, cookbook)
})

test_that("Repository Policy coverage maps every packaged policy rule", {
  coverage_path <- system.file(
    "coverage", "cran-policy.csv", package = "cranbrain"
  )
  expect_true(nzchar(coverage_path))
  coverage <- utils::read.csv(
    coverage_path,
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
  expect_named(
    coverage,
    c("section", "requirement", "rule_ids", "implementation")
  )
  expect_identical(
    anyDuplicated(paste(coverage$section, coverage$requirement)),
    0L
  )
  expect_true(all(coverage$implementation %in%
                    c("automated", "heuristic", "checklist")))

  mapped <- unique(unlist(strsplit(coverage$rule_ids, "|", fixed = TRUE)))
  rules <- cran_rules()
  policy <- rules$id[rules$authority == "cran-policy"]
  expect_setequal(intersect(mapped, policy), policy)
  expect_true(all(mapped %in% rules$id))
})

test_that("report schema v2 is valid JSON and matches report metadata", {
  skip_if_not_installed("jsonlite")
  schema_path <- system.file(
    "schema", "cranbrain-report-v2.schema.json", package = "cranbrain"
  )
  expect_true(nzchar(schema_path))
  schema_text <- paste(readLines(schema_path, warn = FALSE), collapse = "\n")
  expect_true(jsonlite::validate(schema_text))
  schema <- jsonlite::fromJSON(schema_path, simplifyVector = FALSE)
  expect_identical(schema$properties$schema_version$const, 2L)

  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  report <- cran_check(path)
  output <- tempfile(fileext = ".json")
  on.exit(unlink(output), add = TRUE)
  write_cran_report(report, output)
  parsed <- jsonlite::fromJSON(output, simplifyVector = FALSE)
  expect_identical(parsed$schema_version, 2L)
  if (length(parsed$findings)) {
    expect_true(nzchar(parsed$findings[[1L]]$last_verified))
  }
})
