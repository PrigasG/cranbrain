cb_validate_tar_entries <- function(entries) {
  entries <- cb_slash(entries)
  unsafe <- grepl("^/|^[A-Za-z]:", entries) |
    vapply(strsplit(entries, "/", fixed = TRUE), function(parts) {
      any(parts == "..")
    }, logical(1L))
  if (any(unsafe)) {
    stop(
      "The tarball contains an unsafe absolute or parent-directory path.",
      call. = FALSE
    )
  }
  invisible(entries)
}

cb_archive_limit <- function(option, default) {
  value <- getOption(option, default)
  if (length(value) != 1L || is.na(value) || !is.numeric(value) || value <= 0) {
    stop("Option '", option, "' must be one positive number.", call. = FALSE)
  }
  value
}

cb_validate_extracted_archive <- function(destination, max_extracted_mb) {
  paths <- list.files(
    destination,
    all.files = TRUE,
    full.names = TRUE,
    recursive = TRUE,
    include.dirs = TRUE,
    no.. = TRUE
  )
  if (!length(paths)) return(invisible())

  links <- Sys.readlink(paths)
  if (any(!is.na(links) & nzchar(links))) {
    stop(
      "The tarball contains symbolic links, which cranbrain does not extract ",
      "for safety.",
      call. = FALSE
    )
  }

  root <- normalizePath(destination, winslash = "/", mustWork = TRUE)
  resolved <- normalizePath(paths, winslash = "/", mustWork = TRUE)
  if (.Platform$OS.type == "windows") {
    root <- tolower(root)
    resolved <- tolower(resolved)
  }
  inside <- resolved == root | startsWith(resolved, paste0(root, "/"))
  if (any(!inside)) {
    stop("The tarball extracted outside its workspace.", call. = FALSE)
  }

  info <- file.info(paths)
  total_bytes <- sum(info$size[!info$isdir], na.rm = TRUE)
  max_bytes <- max_extracted_mb * 1024^2
  if (total_bytes > max_bytes) {
    stop(
      sprintf(
        "The extracted tarball is %.1f MB; the configured limit is %.1f MB.",
        total_bytes / 1024^2,
        max_extracted_mb
      ),
      call. = FALSE
    )
  }
  invisible()
}

cb_extract_tarball <- function(tarball, destination) {
  max_archive_mb <- cb_archive_limit("cranbrain.max_archive_mb", 500)
  compressed_bytes <- file.info(tarball)$size
  if (!is.na(compressed_bytes) && compressed_bytes > max_archive_mb * 1024^2) {
    stop(
      sprintf(
        "The tarball is %.1f MB; the configured limit is %.1f MB.",
        compressed_bytes / 1024^2,
        max_archive_mb
      ),
      call. = FALSE
    )
  }

  dir.create(destination, recursive = TRUE, showWarnings = FALSE)
  entries <- tryCatch(
    utils::untar(tarball, list = TRUE),
    error = function(e) {
      stop("The tarball could not be read: ", conditionMessage(e), call. = FALSE)
    }
  )
  if (!length(entries)) {
    stop("The tarball is empty.", call. = FALSE)
  }
  cb_validate_tar_entries(entries)
  max_entries <- cb_archive_limit("cranbrain.max_archive_entries", 20000)
  if (length(entries) > max_entries) {
    stop(
      sprintf(
        "The tarball contains %d entries; the configured limit is %d.",
        length(entries),
        as.integer(max_entries)
      ),
      call. = FALSE
    )
  }
  utils::untar(tarball, exdir = destination)
  cb_validate_extracted_archive(
    destination,
    cb_archive_limit("cranbrain.max_extracted_mb", 1000)
  )

  descriptions <- list.files(
    destination,
    pattern = "^DESCRIPTION$",
    recursive = TRUE,
    full.names = TRUE
  )
  if (!length(descriptions)) {
    stop("The tarball does not contain an R package DESCRIPTION file.",
         call. = FALSE)
  }
  depths <- lengths(strsplit(cb_slash(cb_rel_path(descriptions, destination)), "/"))
  dirname(descriptions[[which.min(depths)]])
}

# The .cranbrain suppression file is .Rbuildignored, so tarballs normally lack
# it. Copy one in from `suppressions_from` (a file or a directory holding one)
# or, by default, from beside the tarball. Never overrides a file the tarball
# already contains.
cb_stage_suppressions <- function(source_dir, tarball, suppressions_from) {
  if (file.exists(file.path(source_dir, ".cranbrain"))) return(invisible())

  candidate <- if (is.null(suppressions_from)) {
    file.path(dirname(tarball), ".cranbrain")
  } else if (length(suppressions_from) == 1L && !is.na(suppressions_from) &&
             dir.exists(suppressions_from)) {
    file.path(suppressions_from, ".cranbrain")
  } else if (length(suppressions_from) == 1L && !is.na(suppressions_from)) {
    suppressions_from
  } else {
    stop("`suppressions_from` must be one path or NULL.", call. = FALSE)
  }

  if (file.exists(candidate)) {
    copied <- file.copy(candidate, file.path(source_dir, ".cranbrain"))
    if (!isTRUE(copied)) {
      stop("The .cranbrain suppression file could not be staged.",
           call. = FALSE)
    }
  } else if (!is.null(suppressions_from)) {
    stop("No .cranbrain suppression file was found at `suppressions_from`.",
         call. = FALSE)
  }
  invisible()
}

cb_r_bin <- function() {
  file.path(R.home("bin"), if (.Platform$OS.type == "windows") {
    "R.exe"
  } else {
    "R"
  })
}

cb_shell_quote <- function(x) {
  shQuote(x, type = if (.Platform$OS.type == "windows") "cmd" else "sh")
}

cb_r_cmd_build <- function(source_dir, output_dir) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  log_file <- file.path(output_dir, "r-cmd-build-console.log")
  source_dir <- normalizePath(source_dir, winslash = "/", mustWork = TRUE)
  before <- list.files(output_dir, pattern = "\\.tar\\.gz$", full.names = TRUE)
  previous_wd <- getwd()
  setwd(output_dir)
  on.exit(setwd(previous_wd), add = TRUE)
  status <- suppressWarnings(system2(
    cb_r_bin(),
    args = c("CMD", "build", cb_shell_quote(source_dir)),
    stdout = log_file,
    stderr = log_file
  ))
  built <- setdiff(
    list.files(output_dir, pattern = "\\.tar\\.gz$", full.names = TRUE),
    before
  )
  if (!identical(as.integer(status), 0L) || !length(built)) {
    stop(
      "R CMD build failed:\n",
      paste(utils::tail(cb_read_lines(log_file), 15L), collapse = "\n"),
      call. = FALSE
    )
  }
  normalizePath(built[[1L]], winslash = "/", mustWork = TRUE)
}

cb_r_cmd_check <- function(tarball, output_dir, as_cran) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  log_file <- file.path(output_dir, "r-cmd-check-console.log")
  r_bin <- cb_r_bin()
  args <- c(
    "CMD", "check",
    if (isTRUE(as_cran)) "--as-cran",
    paste0("--output=", cb_shell_quote(output_dir)),
    cb_shell_quote(normalizePath(tarball, winslash = "/", mustWork = TRUE))
  )
  status <- suppressWarnings(system2(
    r_bin,
    args = args,
    stdout = log_file,
    stderr = log_file
  ))

  check_logs <- list.files(
    output_dir,
    pattern = "^00check\\.log$",
    recursive = TRUE,
    full.names = TRUE
  )
  detailed <- if (length(check_logs)) cb_read_lines(check_logs[[1L]]) else character()
  console <- cb_read_lines(log_file)
  log <- if (length(detailed)) detailed else console
  status_line <- grep("^Status:", log, value = TRUE)

  list(
    exit_status = as.integer(status),
    status = if (length(status_line)) {
      sub("^Status:\\s*", "", utils::tail(status_line, 1L))
    } else if (identical(as.integer(status), 0L)) {
      "OK"
    } else {
      paste("R CMD check exited with status", status)
    },
    log = log,
    console = console
  )
}

#' Check an R package source tarball
#'
#' Extracts a package source tarball into a temporary directory, runs the
#' knowledge-based [cran_check()], and can also execute `R CMD check --as-cran`.
#' Formal checking executes code contained in the package, so only run it for a
#' tarball you trust.
#'
#' @param tarball Path to an R package source `.tar.gz` file.
#' @param formal If `TRUE`, also run `R CMD check`.
#' @param as_cran If `TRUE`, pass `--as-cran` to `R CMD check`.
#' @param include_checklist Include manual checklist items in the knowledge
#'   report.
#' @param workspace Optional existing directory to extract and check in. When
#'   supplied, the caller owns the directory and cranbrain does not delete it.
#'   Used by the asynchronous backend; most callers should leave it `NULL`.
#' @param progress Optional function called with a single phase string
#'   (`"extracting"`, `"knowledge"`, `"formal"`, `"done"`) as the check
#'   advances. Used by the asynchronous backend.
#' @param suppressions_from Where to find a `.cranbrain` suppression file for
#'   the knowledge checks, since the file is normally `.Rbuildignore`d and
#'   therefore absent from the tarball. Accepts a `.cranbrain` file path or a
#'   directory containing one. The default, `NULL`, looks for a `.cranbrain`
#'   file next to the tarball. A suppression file already inside the tarball
#'   is never overridden.
#'
#' @return A `cranbrain_tarball_result` list containing package metadata, the
#' knowledge report, the formal check status, and captured check logs.
#' @examples
#' if (interactive()) {
#'   tarball <- file.choose()
#'   result <- cran_check_tarball(tarball)
#'   result$formal_status
#' }
#' @export
cran_check_tarball <- function(tarball, formal = TRUE, as_cran = TRUE,
                               include_checklist = TRUE,
                               workspace = NULL, progress = NULL,
                               suppressions_from = NULL) {
  if (length(tarball) != 1L || is.na(tarball) || !file.exists(tarball)) {
    stop("`tarball` must name an existing package source tarball.",
         call. = FALSE)
  }
  tarball <- normalizePath(tarball, winslash = "/", mustWork = TRUE)
  if (!grepl("\\.tar\\.gz$", tarball, ignore.case = TRUE)) {
    stop("`tarball` must have a .tar.gz extension.", call. = FALSE)
  }
  notify <- if (is.function(progress)) progress else function(phase) invisible()

  if (is.null(workspace)) {
    workspace <- tempfile("cranbrain-tarball-")
    dir.create(workspace)
    on.exit(unlink(workspace, recursive = TRUE, force = TRUE), add = TRUE)
  } else {
    dir.create(workspace, recursive = TRUE, showWarnings = FALSE)
  }

  notify("extracting")
  source_dir <- cb_extract_tarball(
    tarball,
    file.path(workspace, "source")
  )
  description <- read.dcf(file.path(source_dir, "DESCRIPTION"))
  cb_stage_suppressions(source_dir, tarball, suppressions_from)
  notify("knowledge")
  knowledge <- cran_check(source_dir, include_checklist = include_checklist)

  formal_result <- if (isTRUE(formal)) {
    notify("formal")
    canonical_tarball <- file.path(
      workspace,
      paste0(
        unname(description[1L, "Package"]),
        "_",
        unname(description[1L, "Version"]),
        ".tar.gz"
      )
    )
    copied <- file.copy(tarball, canonical_tarball, overwrite = TRUE)
    if (!isTRUE(copied)) {
      stop("The tarball could not be prepared for R CMD check.", call. = FALSE)
    }
    cb_r_cmd_check(
      canonical_tarball,
      file.path(workspace, "formal-check"),
      as_cran = as_cran
    )
  } else {
    list(
      exit_status = NA_integer_,
      status = "Not run",
      log = character(),
      console = character()
    )
  }

  result <- list(
    tarball = basename(tarball),
    package = unname(description[1L, "Package"]),
    version = unname(description[1L, "Version"]),
    checked_at = Sys.time(),
    knowledge = knowledge,
    formal_exit_status = formal_result$exit_status,
    formal_status = formal_result$status,
    formal_log = formal_result$log,
    formal_console = formal_result$console
  )
  class(result) <- "cranbrain_tarball_result"
  notify("done")
  result
}
