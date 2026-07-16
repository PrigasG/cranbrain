test_that("the registry carries authority metadata and stable prefixes", {
  rules <- cran_rules()
  expect_true("authority" %in% names(rules))
  expect_true(all(rules$authority %in% c("cookbook", "cran-policy", "wre")))
  expect_true(all(grepl("^CB-", rules$id[rules$authority == "cookbook"])))
  expect_true(all(grepl("^POL-", rules$id[rules$authority == "cran-policy"])))
  expect_true(all(grepl("^WRE-", rules$id[rules$authority == "wre"])))
  expect_false(any(duplicated(rules$id)))
})

test_that("cat in startup hooks is flagged once, as WRE-CODE-001", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      ".onAttach <- function(libname, pkgname) {",
      "  cat('welcome to examplepkg\\n')",
      "}",
      "elsewhere <- function() {",
      "  cat('progress\\n')",
      "}"
    ),
    file.path(path, "R", "zzz.R")
  )
  report <- cran_check(path)
  hook <- report[report$rule_id == "WRE-CODE-001", , drop = FALSE]
  expect_identical(nrow(hook), 1L)
  expect_identical(hook$line, 2L)
  console <- report[report$rule_id == "CB-CODE-003", , drop = FALSE]
  expect_identical(nrow(console), 1L)
  expect_identical(console$line, 5L)
})

test_that("packageStartupMessage in hooks is not flagged", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      ".onAttach <- function(libname, pkgname) {",
      "  packageStartupMessage('welcome')",
      "}"
    ),
    file.path(path, "R", "zzz.R")
  )
  report <- cran_check(path)
  expect_false("WRE-CODE-001" %in% report$rule_id)
})

test_that("library and require inside R/ are flagged, requireNamespace is not", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "f <- function() {",
      "  library(stats)",
      "  require(utils)",
      "  requireNamespace('tools', quietly = TRUE)",
      "}"
    ),
    file.path(path, "R", "deps.R")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "WRE-CODE-002", , drop = FALSE]
  expect_identical(nrow(finding), 2L)
  expect_identical(finding$line, c(2L, 3L))
})

test_that("library in tests is not flagged by WRE-CODE-002", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  dir.create(file.path(path, "tests"), recursive = TRUE)
  writeLines("library(testthat)", file.path(path, "tests", "testthat.R"))
  report <- cran_check(path)
  expect_false("WRE-CODE-002" %in% report$rule_id)
})

test_that("Sys.setenv without restoration is a review flag", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "f <- function() {",
      "  Sys.setenv(MY_FLAG = 'on')",
      "}",
      "g <- function() {",
      "  withr::local_envvar(MY_FLAG = 'on')",
      "}"
    ),
    file.path(path, "R", "env.R")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "POL-CODE-001", , drop = FALSE]
  expect_identical(nrow(finding), 1L)
  expect_identical(finding$line, 2L)
  expect_identical(finding$severity, "review")
})

test_that("network access is flagged for graceful-failure review", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "fetch <- function(target) {",
      "  download.file(target, tempfile())",
      "}"
    ),
    file.path(path, "R", "net.R")
  )
  report <- cran_check(path)
  finding <- report[report$rule_id == "POL-NET-001", , drop = FALSE]
  expect_identical(nrow(finding), 1L)
  expect_identical(finding$mode, "heuristic")
  expect_identical(finding$authority, "cran-policy")
})

test_that("state changes restored immediately with on.exit are not flagged", {
  path <- make_package()
  on.exit(unlink(path, recursive = TRUE), add = TRUE)
  writeLines(
    c(
      "f <- function() {",
      "  old <- options(example.option = TRUE)",
      "  on.exit(options(old), add = TRUE)",
      "}",
      "g <- function() {",
      "  old <- getwd()",
      "  setwd(tempdir())",
      "  on.exit(setwd(old), add = TRUE)",
      "}"
    ),
    file.path(path, "R", "state.R")
  )
  report <- cran_check(path)
  expect_false("CB-CODE-004" %in% report$rule_id)
})
