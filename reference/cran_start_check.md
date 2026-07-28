# Run a package check in a background process

Starts
[`cran_check_tarball()`](https://prigasg.github.io/cranbrain/reference/cran_check_tarball.md)
in a separate R process via callr and returns immediately with a handle.
Poll the handle with `cran_poll_check()` for phase, elapsed time, and a
live check log; stop it with `cran_cancel_check()`; retrieve the
finished result with `cran_collect_check()`. Formal checking executes
package code, so only check sources you trust.

Kills the background process and its descendants (including any running
`R CMD check`), marks the check cancelled, and leaves the workspace for
`cran_collect_check()` to clean up.

## Usage

``` r
cran_start_check(
  target,
  formal = TRUE,
  as_cran = TRUE,
  include_checklist = TRUE,
  suppressions_from = NULL
)

cran_poll_check(handle, log_lines = 50L)

cran_cancel_check(handle)

cran_collect_check(handle, wait = FALSE, cleanup = TRUE)

# S3 method for class 'cranbrain_async_check'
print(x, ...)
```

## Arguments

- target:

  Path to a package source `.tar.gz` file, or a package source
  directory. Directories are first built with `R CMD build` in the
  background process.

- formal:

  If `TRUE`, also run `R CMD check`.

- as_cran:

  If `TRUE`, pass `--as-cran` to `R CMD check`.

- include_checklist:

  Include manual checklist items in the knowledge report.

- suppressions_from:

  Where to find a `.cranbrain` suppression file for the knowledge
  checks, since the file is normally `.Rbuildignore`d and therefore
  absent from the tarball. Accepts a `.cranbrain` file path or a
  directory containing one. The default, `NULL`, looks for a
  `.cranbrain` file next to the tarball. A suppression file already
  inside the tarball is never overridden.

- handle:

  A handle returned by `cran_start_check()`.

- log_lines:

  Number of trailing check-log lines to return.

- wait:

  If `TRUE`, block until the background process finishes before
  collecting.

- cleanup:

  If `TRUE`, delete the workspace after collecting.

- x:

  A `cranbrain_async_check` handle.

- ...:

  Reserved for future use.

## Value

A `cranbrain_async_check` handle: a list with the background `process`,
the `workspace` directory owned by the caller, the `target` path, and
`started_at`.

A list with `status` (`"running"`, `"done"`, `"failed"`, or
`"cancelled"`), `phase`, `elapsed` (a difftime), `log` (trailing lines
of the live `R CMD build`/`R CMD check` log), and `error` (message when
the status is `"failed"`).

`TRUE`, invisibly.

The `cranbrain_tarball_result` produced by the background check.

## See also

`cran_poll_check()`, `cran_cancel_check()`, `cran_collect_check()`

## Examples

``` r
if (interactive() && requireNamespace("callr", quietly = TRUE)) {
  handle <- cran_start_check("mypackage_0.1.0.tar.gz")
  cran_poll_check(handle)
  result <- cran_collect_check(handle, wait = TRUE)
}
```
