test_that("a clean package passes the CI gate", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  expect_output(
    report <- cran_check_ci(path),
    "cranbrain: 0 error"
  )
  expect_s3_class(report, "cranbrain_report")
})

test_that("errors fail the gate with a classed condition", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() assign('x', 1, envir = .GlobalEnv)",
    file.path(path, "R", "bad.R")
  )
  expect_error(
    suppressWarnings(capture.output(cran_check_ci(path))),
    class = "cranbrain_ci_failure"
  )
})

test_that("fail_on = 'never' never fails", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() assign('x', 1, envir = .GlobalEnv)",
    file.path(path, "R", "bad.R")
  )
  expect_no_error(
    capture.output(report <- cran_check_ci(path, fail_on = "never"))
  )
})

test_that("suppressed findings do not fail the gate", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() assign('x', 1, envir = .GlobalEnv)",
    file.path(path, "R", "bad.R")
  )
  writeLines(
    c(
      "Rule: CB-CODE-007",
      "Reason: Deliberate for this test fixture."
    ),
    file.path(path, ".cranbrain")
  )
  expect_no_error(
    capture.output(cran_check_ci(path))
  )
  expect_error(
    capture.output(cran_check_ci(path, include_suppressed = TRUE)),
    class = "cranbrain_ci_failure"
  )
})

test_that("stale suppressions produce a warning", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "Rule: CB-CODE-009",
      "Reason: Matches nothing."
    ),
    file.path(path, ".cranbrain")
  )
  expect_warning(
    capture.output(cran_check_ci(path)),
    "no longer match"
  )
})

test_that("github annotations are emitted and escaped", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() assign('x', 1, envir = .GlobalEnv)",
    file.path(path, "R", "bad.R")
  )
  lines <- character()
  try(
    lines <- capture.output(
      cran_check_ci(path, annotations = "github", fail_on = "never")
    ),
    silent = TRUE
  )
  annotation <- grep("^::error", lines, value = TRUE)
  expect_true(length(annotation) >= 1L)
  expect_match(annotation[[1L]], "file=R/bad.R", fixed = TRUE)
  expect_match(annotation[[1L]], "line=1", fixed = TRUE)
  expect_match(annotation[[1L]], "title=CB-CODE-007", fixed = TRUE)
})

test_that("annotation escaping handles commas, colons, and newlines", {
  finding <- cranbrain:::cb_finding(
    "CB-CODE-007",
    file = "R/a:b,c.R",
    line = 3L,
    evidence = "x <- c(1, 2)\n# 100%",
    message = "Line one.\nLine two: with colon, and comma."
  )
  annotation <- cranbrain:::cb_gh_annotation(finding)
  expect_false(grepl("\n", annotation, fixed = TRUE))
  expect_match(annotation, "file=R/a%3Ab%2Cc.R", fixed = TRUE)
  expect_match(annotation, "%0A", fixed = TRUE)
  expect_match(annotation, "%25", fixed = TRUE)
})
