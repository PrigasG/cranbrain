test_that("Repository Policy process-termination calls are detected", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "stop_r <- function() q(save = 'no')",
      "text <- \"quit() is documentation\"",
      "# q() in a comment"
    ),
    file.path(path, "R", "terminate.R")
  )

  report <- cran_check(path)
  finding <- report[report$rule_id == "POL-CODE-003", , drop = FALSE]
  expect_equal(nrow(finding), 1L)
  expect_match(finding$evidence, "q\\(")
})

test_that("Repository Policy namespace and internal API calls are detected", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "mutate <- function() assignInNamespace('x', 1, ns = 'stats')",
      "internal <- function(x) .Internal(inspect(x))",
      "hidden <- function() stats:::C_ApproxTest"
    ),
    file.path(path, "R", "internal.R")
  )

  report <- cran_check(path)
  expect_true("POL-CODE-004" %in% report$rule_id)
  public_api <- report[report$rule_id == "POL-CODE-006", , drop = FALSE]
  expect_equal(nrow(public_api), 2L)
  expect_setequal(public_api$mode, c("automated", "heuristic"))
})

test_that("Repository Policy detects bundled compiled output", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "src"))
  writeBin(as.raw(c(0L, 1L, 2L)), file.path(path, "src", "stale.o"))

  report <- cran_check(path)
  finding <- report[report$rule_id == "POL-CODE-002", , drop = FALSE]
  expect_equal(nrow(finding), 1L)
  expect_identical(finding$file, "src/stale.o")
})

test_that("Repository Policy detects disabled TLS verification", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "unsafe <- function() curl::new_handle(ssl_verifypeer = FALSE)",
    file.path(path, "R", "tls.R")
  )

  report <- cran_check(path)
  expect_true("POL-SEC-001" %in% report$rule_id)
})

test_that("Repository Policy validates the designated maintainer", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  report <- cran_check(path)
  expect_false("POL-DESC-001" %in% report$rule_id)

  desc <- readLines(file.path(path, "DESCRIPTION"), warn = FALSE)
  desc <- sub("email = 'a@example.com', ", "", desc, fixed = TRUE)
  writeLines(desc, file.path(path, "DESCRIPTION"))
  report <- cran_check(path)
  expect_true("POL-DESC-001" %in% report$rule_id)
})

test_that("Repository Policy checklist is available without being forced", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  ordinary <- cran_check(path)
  reviewed <- cran_check(path, include_checklist = TRUE)

  expect_false("POL-SUB-004" %in% ordinary$rule_id)
  expect_true("POL-SUB-004" %in% reviewed$rule_id)
  finding <- reviewed[reviewed$rule_id == "POL-SUB-004", , drop = FALSE]
  expect_identical(finding$mode, "checklist")
  expect_identical(finding$can_dismiss, "After confirming")
})
