write_bad_code <- function(path) {
  writeLines(
    c(
      "bad <- function() {",
      "  print('progress')",
      "}"
    ),
    file.path(path, "R", "bad.R")
  )
}

test_that("packages without a suppression file report nothing suppressed", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  report <- cran_check(path)
  expect_true("suppressed" %in% names(report))
  expect_false(any(report$suppressed))
})

test_that("a matching suppression marks the finding without removing it", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "File: R/bad.R",
      "Evidence: print('progress')",
      "Reason: Reviewed; output is intentional in this demo."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_true(nrow(finding) >= 1L)
  expect_true(all(finding$suppressed))
  expect_match(finding$suppression_reason[[1L]], "Reviewed")
})

test_that("evidence matching survives whitespace changes", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Evidence: print(  'progress'  )",
      "Reason: Whitespace should not matter."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_false(any(finding$suppressed))

  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Evidence: print('progress')",
      "Reason: Exact normalized evidence."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_true(all(finding$suppressed))
})

test_that("file globs suppress an idiom across files", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "tests", "testthat"), recursive = TRUE)
  for (name in c("test-a.R", "test-b.R")) {
    writeLines(
      c(
        "testthat::test_that('x', {",
        "  calls <- 0L",
        "  f <- function() calls <<- calls + 1L",
        "  f()",
        "})"
      ),
      file.path(path, "tests", "testthat", name)
    )
  }
  writeLines(
    c(
      "Rule: CB-CODE-007",
      "File: tests/testthat/*",
      "Reason: Mock counters target test-local variables."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "CB-CODE-007", , drop = FALSE]
  expect_identical(nrow(finding), 2L)
  expect_true(all(finding$suppressed))
})

test_that("expired suppressions warn and stop applying", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Reason: This verification has lapsed.",
      "Expires: 2020-01-01"
    ),
    file.path(path, ".cranbrain")
  )
  expect_warning(report <- cran_check(path), "expired")
  finding <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_false(any(finding$suppressed))
})

test_that("records without a reason are rejected with a warning", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  writeLines(
    c("Rule: CB-CODE-003"),
    file.path(path, ".cranbrain")
  )
  expect_warning(report <- cran_check(path), "Reason")
  finding <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_false(any(finding$suppressed))
})

test_that("stale suppressions are reported via an attribute", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "Rule: CB-CODE-009",
      "Reason: Nothing in this package matches this rule."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  stale <- attr(report, "stale_suppressions")
  expect_identical(nrow(stale), 1L)
  expect_identical(stale$rule, "CB-CODE-009")
})

test_that("tarball checks pick up a .cranbrain file beside the tarball", {
  path <- make_package()
  writeLines(
    "bad <- function() print('progress')",
    file.path(path, "R", "bad.R")
  )
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Reason: Reviewed; sits beside the tarball."
    ),
    file.path(dirname(tarball), ".cranbrain")
  )
  on.exit(unlink(file.path(dirname(tarball), ".cranbrain")), add = TRUE)

  result <- cran_check_tarball(tarball, formal = FALSE,
                               include_checklist = FALSE)
  finding <- result$knowledge[
    result$knowledge$rule_id == "CB-CODE-003", , drop = FALSE
  ]
  expect_true(nrow(finding) >= 1L)
  expect_true(all(finding$suppressed))
})

test_that("suppressions_from accepts a file or directory and validates", {
  path <- make_package()
  writeLines(
    "bad <- function() print('progress')",
    file.path(path, "R", "bad.R")
  )
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  store <- tempfile("suppressions-")
  dir.create(store)
  on.exit(unlink(store, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Reason: Reviewed; stored in a separate directory."
    ),
    file.path(store, ".cranbrain")
  )

  for (from in list(store, file.path(store, ".cranbrain"))) {
    result <- cran_check_tarball(
      tarball,
      formal = FALSE,
      include_checklist = FALSE,
      suppressions_from = from
    )
    finding <- result$knowledge[
      result$knowledge$rule_id == "CB-CODE-003", , drop = FALSE
    ]
    expect_true(all(finding$suppressed))
  }

  expect_error(
    cran_check_tarball(
      tarball,
      formal = FALSE,
      suppressions_from = file.path(store, "missing")
    ),
    "No .cranbrain"
  )
})

test_that("print hides suppressed findings but reports their count", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  write_bad_code(path)
  writeLines(
    c(
      "Rule: CB-CODE-003",
      "Reason: Reviewed and intentional."
    ),
    file.path(path, ".cranbrain")
  )
  report <- cran_check(path)
  printed <- paste(capture.output(print(report)), collapse = "\n")
  expect_match(printed, "suppressed by .cranbrain", fixed = TRUE)
  expect_false(grepl("CB-CODE-003", printed, fixed = TRUE))
})
