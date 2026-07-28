cb_require_callr <- function() {
  if (!requireNamespace("callr", quietly = TRUE)) {
    stop(
      "The asynchronous check backend requires the 'callr' package. ",
      "Install it with install.packages(\"callr\").",
      call. = FALSE
    )
  }
}

cb_async_paths <- function(workspace) {
  list(
    phase = file.path(workspace, "phase"),
    result = file.path(workspace, "result.rds"),
    error = file.path(workspace, "error"),
    stdout = file.path(workspace, "worker-stdout.log"),
    stderr = file.path(workspace, "worker-stderr.log")
  )
}

cb_write_phase <- function(workspace, phase) {
  writeLines(phase, file.path(workspace, "phase"), useBytes = TRUE)
}

cb_read_phase <- function(workspace) {
  path <- file.path(workspace, "phase")
  if (!file.exists(path)) return(NA_character_)
  lines <- cb_read_lines(path)
  if (length(lines)) lines[[1L]] else NA_character_
}

# Runs in the background R process. Everything it needs must arrive through
# arguments; results and errors are written to files because process pipes can
# fill and block the child.
cb_async_worker <- function(target, formal, as_cran, include_checklist,
                            workspace, suppressions_from = NULL,
                            archive_limits = NULL) {
  if (length(archive_limits)) {
    old_limits <- options(archive_limits)
    on.exit(options(old_limits), add = TRUE)
  }
  writeLines("starting", file.path(workspace, "phase"), useBytes = TRUE)
  notify <- function(phase) {
    writeLines(phase, file.path(workspace, "phase"), useBytes = TRUE)
  }
  result <- tryCatch(
    {
      tarball <- target
      source_knowledge <- NULL
      if (dir.exists(target)) {
        notify("knowledge")
        source_knowledge <- cranbrain::cran_check(
          target,
          include_checklist = include_checklist
        )
        notify("building")
        # getFromNamespace avoids a check NOTE for :::-calls to our own
        # namespace; this runs in the child process where cranbrain is loaded.
        build <- utils::getFromNamespace("cb_r_cmd_build", "cranbrain")
        tarball <- build(target, file.path(workspace, "build"))
      }
      checked <- cranbrain::cran_check_tarball(
        tarball,
        formal = formal,
        as_cran = as_cran,
        include_checklist = include_checklist,
        workspace = workspace,
        progress = notify,
        suppressions_from = suppressions_from
      )
      if (!is.null(source_knowledge)) {
        checked$knowledge <- source_knowledge
        checked$tarball <- basename(target)
      }
      checked
    },
    error = function(e) {
      writeLines(
        conditionMessage(e),
        file.path(workspace, "error"),
        useBytes = TRUE
      )
      notify("failed")
      NULL
    }
  )
  if (!is.null(result)) {
    saveRDS(result, file.path(workspace, "result.rds"))
    notify("done")
  }
  invisible(NULL)
}

cb_async_launcher <- function(target, formal, as_cran, include_checklist,
                              workspace, source_root = NULL,
                              suppressions_from = NULL,
                              archive_limits = NULL) {
  if (!is.null(source_root)) {
    pkgload::load_all(source_root, quiet = TRUE)
  } else if (!requireNamespace("cranbrain", quietly = TRUE)) {
    stop("The cranbrain package is not available in the background process.")
  }
  worker <- utils::getFromNamespace("cb_async_worker", "cranbrain")
  worker(
    target = target,
    formal = formal,
    as_cran = as_cran,
    include_checklist = include_checklist,
    workspace = workspace,
    suppressions_from = suppressions_from,
    archive_limits = archive_limits
  )
}

#' Run a package check in a background process
#'
#' Starts [cran_check_tarball()] in a separate R process via
#' \pkg{callr} and returns immediately with a handle. Poll the handle with
#' [cran_poll_check()] for phase, elapsed time, and a live check log; stop it
#' with [cran_cancel_check()]; retrieve the finished result with
#' [cran_collect_check()]. Formal checking executes package code, so only
#' check sources you trust.
#'
#' @param target Path to a package source `.tar.gz` file, or a package source
#'   directory. Directories are first built with `R CMD build` in the
#'   background process.
#' @inheritParams cran_check_tarball
#'
#' @return A `cranbrain_async_check` handle: a list with the background
#'   `process`, the `workspace` directory owned by the caller, the `target`
#'   path, and `started_at`.
#' @examples
#' if (interactive() && requireNamespace("callr", quietly = TRUE)) {
#'   handle <- cran_start_check("mypackage_0.1.0.tar.gz")
#'   cran_poll_check(handle)
#'   result <- cran_collect_check(handle, wait = TRUE)
#' }
#' @seealso [cran_poll_check()], [cran_cancel_check()], [cran_collect_check()]
#' @export
cran_start_check <- function(target, formal = TRUE, as_cran = TRUE,
                             include_checklist = TRUE,
                             suppressions_from = NULL) {
  cb_require_callr()
  if (length(target) != 1L || is.na(target) ||
      (!file.exists(target) && !dir.exists(target))) {
    stop("`target` must name an existing tarball or package directory.",
         call. = FALSE)
  }
  target <- normalizePath(target, winslash = "/", mustWork = TRUE)

  workspace <- tempfile("cranbrain-async-")
  dir.create(workspace)
  paths <- cb_async_paths(workspace)
  cb_write_phase(workspace, "starting")

  source_root <- getOption("cranbrain.source_root")
  if (is.null(source_root)) {
    namespace_path <- getNamespaceInfo(asNamespace("cranbrain"), "path")
    if (file.exists(file.path(namespace_path, "R", "async.R"))) {
      source_root <- namespace_path
    }
  }
  if (!is.null(source_root)) {
    source_root <- normalizePath(source_root, winslash = "/", mustWork = TRUE)
    if (!requireNamespace("pkgload", quietly = TRUE)) {
      stop(
        "Background checks from a source checkout require the 'pkgload' ",
        "package. Install it with install.packages(\"pkgload\").",
        call. = FALSE
      )
    }
  }
  archive_limits <- list(
    cranbrain.max_archive_mb = cb_archive_limit(
      "cranbrain.max_archive_mb", 500
    ),
    cranbrain.max_archive_entries = cb_archive_limit(
      "cranbrain.max_archive_entries", 20000
    ),
    cranbrain.max_extracted_mb = cb_archive_limit(
      "cranbrain.max_extracted_mb", 1000
    )
  )

  process <- tryCatch(
    callr::r_bg(
      cb_async_launcher,
      args = list(
        target = target,
        formal = isTRUE(formal),
        as_cran = isTRUE(as_cran),
        include_checklist = isTRUE(include_checklist),
        workspace = workspace,
        source_root = source_root,
        suppressions_from = suppressions_from,
        archive_limits = archive_limits
      ),
      stdout = paths$stdout,
      stderr = paths$stderr,
      supervise = TRUE
    ),
    error = function(e) {
      unlink(workspace, recursive = TRUE, force = TRUE)
      stop("Could not start the background check: ",
           conditionMessage(e), call. = FALSE)
    }
  )

  handle <- list(
    process = process,
    workspace = workspace,
    target = target,
    started_at = Sys.time()
  )
  class(handle) <- "cranbrain_async_check"
  handle
}

cb_assert_handle <- function(handle) {
  if (!inherits(handle, "cranbrain_async_check")) {
    stop("`handle` must be created by cran_start_check().", call. = FALSE)
  }
}

cb_async_log <- function(workspace, lines = 50L) {
  check_logs <- list.files(
    file.path(workspace, "formal-check"),
    pattern = "^00check\\.log$",
    recursive = TRUE,
    full.names = TRUE
  )
  candidates <- c(
    check_logs,
    file.path(workspace, "formal-check", "r-cmd-check-console.log"),
    file.path(workspace, "build", "r-cmd-build-console.log")
  )
  for (candidate in candidates) {
    if (file.exists(candidate)) {
      return(utils::tail(cb_read_lines(candidate), lines))
    }
  }
  character()
}

#' Poll a background package check
#'
#' @param handle A handle returned by [cran_start_check()].
#' @param log_lines Number of trailing check-log lines to return.
#'
#' @return A list with `status` (`"running"`, `"done"`, `"failed"`, or
#'   `"cancelled"`), `phase`, `elapsed` (a difftime), `log` (trailing lines of
#'   the live `R CMD build`/`R CMD check` log), and `error` (message when the
#'   status is `"failed"`).
#' @rdname cran_start_check
#' @export
cran_poll_check <- function(handle, log_lines = 50L) {
  cb_assert_handle(handle)
  paths <- cb_async_paths(handle$workspace)
  phase <- cb_read_phase(handle$workspace)
  alive <- handle$process$is_alive()

  status <- if (alive) {
    "running"
  } else if (file.exists(paths$result)) {
    "done"
  } else if (identical(phase, "cancelled")) {
    "cancelled"
  } else {
    "failed"
  }

  error <- NA_character_
  if (identical(status, "failed")) {
    error <- if (file.exists(paths$error)) {
      paste(cb_read_lines(paths$error), collapse = "\n")
    } else {
      stderr_tail <- utils::tail(cb_read_lines(paths$stderr), 15L)
      if (length(stderr_tail)) {
        paste(stderr_tail, collapse = "\n")
      } else {
        "The background check process exited without a result."
      }
    }
  }

  list(
    status = status,
    phase = phase,
    elapsed = Sys.time() - handle$started_at,
    log = cb_async_log(handle$workspace, log_lines),
    error = error
  )
}

#' Cancel a background package check
#'
#' Kills the background process and its descendants (including any running
#' `R CMD check`), marks the check cancelled, and leaves the workspace for
#' [cran_collect_check()] to clean up.
#'
#' @rdname cran_start_check
#' @return `TRUE`, invisibly.
#' @export
cran_cancel_check <- function(handle) {
  cb_assert_handle(handle)
  if (handle$process$is_alive()) {
    tryCatch(
      handle$process$kill_tree(),
      error = function(e) tryCatch(handle$process$kill(), error = function(e) NULL)
    )
  }
  cb_write_phase(handle$workspace, "cancelled")
  invisible(TRUE)
}

#' Collect the result of a background package check
#'
#' @param wait If `TRUE`, block until the background process finishes before
#'   collecting.
#' @param cleanup If `TRUE`, delete the workspace after collecting.
#'
#' @rdname cran_start_check
#' @return The `cranbrain_tarball_result` produced by the background check.
#' @export
cran_collect_check <- function(handle, wait = FALSE, cleanup = TRUE) {
  cb_assert_handle(handle)
  if (handle$process$is_alive()) {
    if (!isTRUE(wait)) {
      stop("The background check is still running; poll it or use wait = TRUE.",
           call. = FALSE)
    }
    handle$process$wait()
  }
  paths <- cb_async_paths(handle$workspace)
  if (isTRUE(cleanup)) {
    on.exit(unlink(handle$workspace, recursive = TRUE, force = TRUE), add = TRUE)
  }
  if (!file.exists(paths$result)) {
    poll <- cran_poll_check(handle, log_lines = 15L)
    stop(
      if (identical(poll$status, "cancelled")) {
        "The background check was cancelled."
      } else {
        paste0("The background check failed: ", poll$error)
      },
      call. = FALSE
    )
  }
  readRDS(paths$result)
}

#' @rdname cran_start_check
#' @param x A `cranbrain_async_check` handle.
#' @param ... Reserved for future use.
#' @export
print.cranbrain_async_check <- function(x, ...) {
  poll <- cran_poll_check(x, log_lines = 0L)
  cat(
    "cranbrain background check\n",
    "  target: ", x$target, "\n",
    "  status: ", poll$status,
    if (!is.na(poll$phase)) paste0(" (", poll$phase, ")") else "", "\n",
    "  elapsed: ", format(round(unclass(poll$elapsed), 1L)),
    " ", attr(poll$elapsed, "units"), "\n",
    sep = ""
  )
  invisible(x)
}
