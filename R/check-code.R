cb_check_code <- function(path, files) {
  rel <- cb_slash(cb_rel_path(files, path))
  code_files <- files[grepl("\\.[Rr]$", files)]
  package_r <- files[grepl("(^|/)(R|inst)/.*\\.[Rr]$", rel)]
  check_context <- files[grepl(
    "(^|/)(tests|vignettes|demo|man|inst)/|(^|/)R/",
    rel
  )]

  findings <- list(
    cb_line_hits(
      code_files, path,
      "(?<![[:alnum:]_.])(?:T|F)(?![[:alnum:]_.])",
      "CB-CODE-001",
      "Found T or F as a standalone token; use TRUE/FALSE or a different name.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      package_r, path,
      "\\bset\\.seed\\s*\\(\\s*[+-]?[0-9]+(?:L)?\\s*\\)",
      "CB-CODE-002",
      "Package code appears to force a fixed numeric seed.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      package_r, path,
      "\\b(?:print|cat)\\s*\\(",
      "CB-CODE-003",
      "Review whether this console output is suppressible or belongs in a print/summary/interactive method.",
      strip_r_literals = TRUE,
      exclude_print_methods = TRUE,
      exclude_pattern = "\\b(?:capture\\.output|writeLines)\\s*\\(",
      exclude_lines_fn = cb_startup_hook_lines
    ),
    cb_line_hits(
      package_r, path,
      "\\b(?:options|par|setwd|Sys\\.setLanguage)\\s*\\(",
      "CB-CODE-004",
      "Review this persistent state change and ensure the previous state is restored.",
      strip_r_literals = TRUE,
      exclude_lines_fn = cb_restored_state_lines
    ),
    cb_line_hits(
      code_files, path,
      "(?:file\\.path\\s*\\(\\s*getwd\\s*\\(|path\\.expand\\s*\\()",
      "CB-CODE-005",
      "This path may target the user's home or working directory; require explicit consent or use a temporary/cache path.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      code_files, path,
      "(?:\\.GlobalEnv\\b|globalenv\\s*\\(\\s*\\)|\\.Random\\.seed\\b)",
      "CB-CODE-007",
      "Explicit access to the global environment or global random seed was detected.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      code_files, path,
      "<<-",
      "CB-CODE-007",
      "Superassignment may be safe when the name is defined in a deliberate parent environment; verify that it cannot fall through to .GlobalEnv.",
      strip_r_literals = TRUE,
      severity = "review",
      mode = "heuristic"
    ),
    cb_line_hits(
      code_files, path,
      "\\binstalled\\.packages\\s*\\(",
      "CB-CODE-008",
      "Use requireNamespace(), find.package(), system.file(), or packageDescription() instead.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      code_files, path,
      "\\boptions\\s*\\([^\\n)]*warn\\s*=\\s*-[0-9]+",
      "CB-CODE-009",
      "Negative warn options globally suppress warnings and are not allowed.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      check_context, path,
      "\\b(?:install\\.packages|install_github|install_gitlab|install_bitbucket|install_python|py_install|conda_install)\\s*\\(",
      "CB-CODE-010",
      "Installation code was found in package code or check-time content.",
      strip_r_literals = TRUE
    ),
    cb_line_hits(
      check_context, path,
      "(?:\\b(?:cores|workers|mc\\.cores|ncpus)\\s*=\\s*(?:[3-9]|[1-9][0-9]+)\\b|makeCluster\\s*\\(\\s*(?:[3-9]|[1-9][0-9]+)\\b|detectCores\\s*\\(\\s*\\))",
      "CB-CODE-011",
      "This may use more than two cores during installation, examples, tests, or vignettes.",
      strip_r_literals = TRUE,
      exclude_pattern = "\\bmin\\s*\\(\\s*2(?:L)?\\s*,[^\\n]*detectCores\\s*\\("
    )
  )

  rm_context <- files[grepl("(^|/)(tests|vignettes|demo|man)/", rel)]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    rm_context, path,
    "\\brm\\s*\\(\\s*list\\s*=\\s*ls\\s*\\(\\s*\\)\\s*\\)",
    "CB-CODE-007",
    "Do not clear the active/global environment from examples, vignettes, demos, or tests.",
    strip_r_literals = TRUE
  )

  # WRE-CODE-001: cat()/print()/writeLines()/message() inside .onLoad or
  # .onAttach must be packageStartupMessage() so users can suppress it.
  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r, path,
    "\\b(?:cat|print|writeLines|message)\\s*\\(",
    "WRE-CODE-001",
    "Startup hooks must use packageStartupMessage() so their output can be suppressed.",
    strip_r_literals = TRUE,
    restrict_lines_fn = cb_startup_hook_lines
  )

  # WRE-CODE-002: library()/require() inside package functions alters the
  # user's search path; requireNamespace() does not match this pattern.
  package_r_only <- files[grepl("(^|/)R/.*\\.[Rr]$", rel)]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r_only, path,
    "\\b(?:library|require)\\s*\\(",
    "WRE-CODE-002",
    "library()/require() found inside package code; declare the dependency or use requireNamespace().",
    strip_r_literals = TRUE
  )

  # POL-CODE-001: environment variables changed without visible restoration.
  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r, path,
    "\\bSys\\.setenv\\s*\\(",
    "POL-CODE-001",
    "Review this environment variable change and ensure the previous value is restored.",
    strip_r_literals = TRUE,
    exclude_pattern = "\\bon\\.exit\\s*\\(|\\blocal_envvar\\s*\\(|\\bwith_envvar\\s*\\("
  )

  # POL-NET-001: code that reaches the network must degrade gracefully when
  # the resource is unavailable (CRAN Repository Policy).
  findings[[length(findings) + 1L]] <- cb_line_hits(
    check_context, path,
    "\\b(?:download\\.file|url|curl_download|curl_fetch_\\w+|GET|POST|req_perform|read_html|resolve_hostname)\\s*\\(",
    "POL-NET-001",
    "This appears to access an internet resource; confirm it fails gracefully with an informative message when the resource is unavailable.",
    strip_r_literals = TRUE
  )

  # POL-NET-002: downloads must use a secure mechanism. Literals are kept
  # because the insecure URL lives inside the string; localhost is excluded.
  findings[[length(findings) + 1L]] <- cb_line_hits(
    check_context, path,
    "\\b(?:download\\.file|url|curl_download|curl_fetch_\\w+|GET|POST|req_perform)\\s*\\([^)]*[\"']http://",
    "POL-NET-002",
    "This download uses plain http://; CRAN policy requires secure download mechanisms for software and data.",
    exclude_pattern = "http://(?:localhost|127\\.0\\.0\\.1)"
  )

  # WRE-CODE-003: hard-coded absolute paths, restricted to executable package
  # code (R/) so example strings, fixtures, and docs do not create noise.
  # Literals are kept because the path itself is the evidence; URL-bearing
  # lines are excluded.
  package_r_dir <- files[grepl("(^|/)R/.*\\.[Rr]$", rel)]
  findings[[length(findings) + 1L]] <- cb_line_hits(
    package_r_dir, path,
    "[\"'](?:[A-Za-z]:[\\\\/]|/home/|/Users/)",
    "WRE-CODE-003",
    "Package code contains a hard-coded absolute path; use system.file(), tempdir(), tools::R_user_dir(), or an argument instead.",
    exclude_pattern = "https?://"
  )

  cb_bind(findings)
}
