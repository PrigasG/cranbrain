skip_if_no_async <- function() {
  skip_if_not_installed("callr")
  # The background process loads the installed package; skip when cranbrain
  # is only load_all()-ed during development.
  if (!nzchar(system.file("DESCRIPTION", package = "cranbrain"))) {
    skip("cranbrain is not installed; the async worker cannot load it.")
  }
}

test_that("handles are validated", {
  expect_error(cran_poll_check(list()), "cran_start_check")
  expect_error(cran_cancel_check(42), "cran_start_check")
  expect_error(cran_collect_check("x"), "cran_start_check")
})

test_that("a background knowledge check completes and is collectable", {
  skip_if_no_async()
  path <- make_package()
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  handle <- cran_start_check(tarball, formal = FALSE,
                             include_checklist = FALSE)
  expect_s3_class(handle, "cranbrain_async_check")
  expect_true(dir.exists(handle$workspace))

  deadline <- Sys.time() + 120
  info <- cran_poll_check(handle)
  while (identical(info$status, "running") && Sys.time() < deadline) {
    Sys.sleep(0.25)
    info <- cran_poll_check(handle)
  }
  expect_identical(info$status, "done")

  result <- cran_collect_check(handle)
  expect_s3_class(result, "cranbrain_tarball_result")
  expect_identical(result$package, "examplepkg")
  expect_identical(result$formal_status, "Not run")
  expect_false(dir.exists(handle$workspace))
})

test_that("directories are built before checking", {
  skip_if_no_async()
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)

  handle <- cran_start_check(path, formal = FALSE, include_checklist = FALSE)
  deadline <- Sys.time() + 300
  info <- cran_poll_check(handle)
  while (identical(info$status, "running") && Sys.time() < deadline) {
    Sys.sleep(0.25)
    info <- cran_poll_check(handle)
  }
  expect_identical(info$status, "done")
  result <- cran_collect_check(handle)
  expect_identical(result$package, "examplepkg")
})

test_that("directory checks preserve source suppressions", {
  skip_if_no_async()
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    "bad <- function() assign('x', 1, envir = .GlobalEnv)",
    file.path(path, "R", "bad.R")
  )
  writeLines(
    c(
      "Rule: CB-CODE-007",
      "Reason: Deliberate test fixture."
    ),
    file.path(path, ".cranbrain")
  )

  handle <- cran_start_check(path, formal = FALSE, include_checklist = FALSE)
  deadline <- Sys.time() + 300
  info <- cran_poll_check(handle)
  while (identical(info$status, "running") && Sys.time() < deadline) {
    Sys.sleep(0.25)
    info <- cran_poll_check(handle)
  }
  expect_identical(info$status, "done")
  result <- cran_collect_check(handle)
  finding <- result$knowledge[
    result$knowledge$rule_id == "CB-CODE-007",
    ,
    drop = FALSE
  ]
  expect_true(nrow(finding) == 1L)
  expect_true(finding$suppressed)
})

test_that("cancellation stops the worker and cleans up", {
  skip_if_no_async()
  path <- make_package()
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)

  handle <- cran_start_check(tarball, formal = FALSE)
  cran_cancel_check(handle)
  # Give the OS a moment to reap the process tree.
  deadline <- Sys.time() + 10
  while (handle$process$is_alive() && Sys.time() < deadline) {
    Sys.sleep(0.1)
  }
  expect_false(handle$process$is_alive())
  info <- cran_poll_check(handle)
  expect_true(info$status %in% c("cancelled", "done"))
  if (identical(info$status, "cancelled")) {
    expect_error(cran_collect_check(handle), "cancelled")
    expect_false(dir.exists(handle$workspace))
  }
})

test_that("worker failures surface an error message", {
  skip_if_no_async()
  bogus <- tempfile(fileext = ".tar.gz")
  writeLines("not a tarball", bogus)
  on.exit(unlink(bogus), add = TRUE)

  handle <- cran_start_check(bogus, formal = FALSE)
  deadline <- Sys.time() + 60
  info <- cran_poll_check(handle)
  while (identical(info$status, "running") && Sys.time() < deadline) {
    Sys.sleep(0.25)
    info <- cran_poll_check(handle)
  }
  expect_identical(info$status, "failed")
  expect_match(info$error, "tarball")
  expect_error(cran_collect_check(handle), "failed")
})

test_that("archive limits propagate to the background worker", {
  skip_if_no_async()
  path <- make_package()
  tarball <- make_tarball(path)
  on.exit(unlink(c(path, tarball), recursive = TRUE), add = TRUE)
  old <- options(cranbrain.max_archive_entries = 1)
  on.exit(options(old), add = TRUE)

  handle <- cran_start_check(
    tarball,
    formal = FALSE,
    include_checklist = FALSE
  )
  deadline <- Sys.time() + 60
  info <- cran_poll_check(handle)
  while (identical(info$status, "running") && Sys.time() < deadline) {
    Sys.sleep(0.25)
    info <- cran_poll_check(handle)
  }
  expect_identical(info$status, "failed")
  expect_match(info$error, "configured limit")
  expect_error(cran_collect_check(handle), "configured limit")
})
