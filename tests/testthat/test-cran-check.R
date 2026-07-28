test_that("clean minimal package has no deterministic findings", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  report <- cran_check(path)
  expect_s3_class(report, "cranbrain_report")
  expect_false(any(report$severity == "error"))
})

test_that("global environment and installation calls are detected", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "bad <- function() {",
      "  assign('x', 1, envir = .GlobalEnv)",
      "  install.packages('example')",
      "}"
    ),
    file.path(path, "R", "bad.R")
  )
  report <- cran_check(path)
  expect_true("CB-CODE-007" %in% report$rule_id)
  expect_true("CB-CODE-010" %in% report$rule_id)
})

test_that("missing Rd value is detected", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "man"))
  writeLines(
    c("\\name{thing}", "\\alias{thing}", "\\title{Thing}"),
    file.path(path, "man", "thing.Rd")
  )
  report <- cran_check(path)
  expect_true("CB-DOC-001" %in% report$rule_id)
})

test_that("package-level Rd files do not require a value section", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "man"))
  writeLines(
    c(
      "\\name{examplepkg-package}",
      "\\alias{examplepkg-package}",
      "\\docType{package}",
      "\\title{Example package}"
    ),
    file.path(path, "man", "examplepkg-package.Rd")
  )
  report <- cran_check(path)
  expect_false("CB-DOC-001" %in% report$rule_id)
})

test_that("superassignment is a review flag rather than an error", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "tests", "testthat"), recursive = TRUE)
  writeLines(
    c(
      "testthat::test_that('counter is captured locally', {",
      "  n <- 0L",
      "  counter <- function() {",
      "    n <<- n + 1L",
      "  }",
      "  counter()",
      "})"
    ),
    file.path(path, "tests", "testthat", "test-counter.R")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "CB-CODE-007", , drop = FALSE]
  expect_true(nrow(finding) == 1L)
  expect_identical(finding$severity, "review")
  expect_identical(finding$can_dismiss, "Yes")
  expect_match(finding$dismiss_reason, "defined earlier in the same test block")
})

test_that("print groups repeated findings for one rule", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "a <- function() print('one')",
      "b <- function() print('two')",
      "c <- function() print('three')",
      "d <- function() print('four')",
      "e <- function() print('five')"
    ),
    file.path(path, "R", "noisy.R")
  )
  report <- cran_check(path)
  printed <- paste(capture.output(print(report)), collapse = "\n")
  expect_match(printed, "CB-CODE-003 (5 locations)", fixed = TRUE)
  expect_match(printed, "... and 2 more", fixed = TRUE)
  expect_identical(
    lengths(regmatches(printed, gregexpr("CB-CODE-003", printed))),
    1L
  )
})

test_that("legacy encoded source lines do not produce grep warnings", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  source_file <- file.path(path, "R", "legacy.R")
  connection <- file(source_file, open = "wb")
  writeBin(
    as.raw(c(
      charToRaw("legacy <- function() TRUE # "),
      0x96,
      charToRaw("\n")
    )),
    connection
  )
  close(connection)

  expect_warning(
    report <- cran_check(path),
    NA
  )
  expect_s3_class(report, "cranbrain_report")
})

test_that("markdown reports can be written", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  report <- cran_check(path, include_checklist = TRUE)
  output <- tempfile(fileext = ".md")
  on.exit(unlink(output), add = TRUE)
  expect_true(file.exists(write_cran_report(report, output)))
  contents <- paste(readLines(output), collapse = "\n")
  expect_match(contents, "CRAN preflight")
  expect_match(contents, "Package: `examplepkg 0.0.1`")
  expect_false(grepl("cranbrain-pkg-", contents, fixed = TRUE))
  expect_match(contents, "do not automatically require code changes")
  expect_match(contents, "Checklist guidance")
})

test_that("source tarballs can be checked without a formal check", {
  path <- make_package()
  parent <- dirname(path)
  tarball <- tempfile(fileext = ".tar.gz")
  old <- setwd(parent)
  on.exit(setwd(old), add = TRUE)
  utils::tar(
    tarball,
    files = basename(path),
    compression = "gzip",
    compression_level = 6
  )
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  result <- cran_check_tarball(
    tarball,
    formal = FALSE,
    include_checklist = FALSE
  )
  expect_s3_class(result, "cranbrain_tarball_result")
  expect_identical(result$package, "examplepkg")
  expect_identical(result$formal_status, "Not run")
  expect_s3_class(result$knowledge, "cranbrain_report")
})

test_that("archive entry and extracted-size limits are enforced", {
  path <- make_package()
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  old <- options(
    cranbrain.max_archive_mb = 500,
    cranbrain.max_archive_entries = 1,
    cranbrain.max_extracted_mb = 1000
  )
  on.exit(options(old), add = TRUE)

  expect_error(
    cran_check_tarball(tarball, formal = FALSE),
    "configured limit"
  )

  options(
    cranbrain.max_archive_entries = 20000,
    cranbrain.max_extracted_mb = 0.000001
  )
  expect_error(
    cran_check_tarball(tarball, formal = FALSE),
    "extracted tarball"
  )
})

test_that("invalid archive limit options fail clearly", {
  path <- make_package()
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  old <- options(cranbrain.max_archive_entries = 0)
  on.exit(options(old), add = TRUE)
  expect_error(
    cran_check_tarball(tarball, formal = FALSE),
    "must be one positive number"
  )
})
