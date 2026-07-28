# cranbrain Shiny app: asynchronous CRAN preflight for package tarballs and
# source directories. The check runs in a background process (callr) so the
# session stays responsive, the R CMD check log streams live, and the run can
# be cancelled.

cb_app_hosted <- isTRUE(getOption("cranbrain.hosted", FALSE))
cb_app_timeout <- getOption(
  "cranbrain.max_check_seconds",
  if (cb_app_hosted) 120 else Inf
)
if (length(cb_app_timeout) != 1L || is.na(cb_app_timeout) ||
    !is.numeric(cb_app_timeout) || cb_app_timeout <= 0) {
  cb_app_timeout <- if (cb_app_hosted) 120 else Inf
}

cb_app_upload_label <- function() {
  bytes <- getOption("shiny.maxRequestSize", 5 * 1024^2)
  sprintf("Upload .tar.gz (up to %d MB)", max(1L, bytes %/% 1024^2))
}

cb_app_badge_class <- function(status) {
  switch(
    status,
    error = "cb-badge cb-badge-error",
    warning = "cb-badge cb-badge-warning",
    review = "cb-badge cb-badge-review",
    checklist = "cb-badge cb-badge-checklist",
    "cb-badge"
  )
}

cb_app_elapsed <- function(elapsed) {
  seconds <- as.integer(round(as.numeric(elapsed, units = "secs")))
  sprintf("%d:%02d", seconds %/% 60L, seconds %% 60L)
}

cb_app_location <- function(file, line) {
  location <- file
  if (!is.na(line)) location <- paste0(location, ":", line)
  if (is.na(location) || !nzchar(location)) location <- "package"
  location
}

shiny::shinyApp(
  ui = shiny::fluidPage(
    shiny::tags$head(
      shiny::tags$style(shiny::HTML("
        body { background: #f6f8fb; }
        .cran-card {
          background: white; border: 1px solid #dfe3e8; border-radius: 10px;
          padding: 18px; margin-bottom: 16px;
        }
        .cran-warning {
          background: #fff4d6; border-left: 5px solid #e0a100;
          padding: 12px; margin-bottom: 16px;
        }
        .cran-summary {
          display: inline-block; min-width: 125px; margin: 4px 8px 4px 0;
          padding: 12px; border-radius: 8px; background: #eef3f8;
        }
        pre { max-height: 620px; overflow: auto; background: #17212b;
          color: #e8eef5; padding: 16px; border-radius: 8px; }
        .cb-badge {
          display: inline-block; min-width: 74px; text-align: center;
          padding: 2px 8px; border-radius: 6px; font-size: 12px;
          font-weight: 600; color: white; margin-right: 8px;
        }
        .cb-badge-error { background: #c0392b; }
        .cb-badge-warning { background: #d68910; }
        .cb-badge-review { background: #2471a3; }
        .cb-badge-checklist { background: #6c7a89; }
        details.cb-group {
          border: 1px solid #dfe3e8; border-radius: 8px;
          padding: 10px 14px; margin-bottom: 10px; background: #fbfcfe;
        }
        details.cb-group summary {
          cursor: pointer; font-weight: 500; outline: none;
        }
        details.cb-group table { width: 100%; margin-top: 10px; }
        details.cb-group td, details.cb-group th {
          padding: 6px 8px; border-top: 1px solid #eceff3;
          vertical-align: top; font-size: 13px;
        }
        details.cb-group code {
          white-space: pre-wrap; word-break: break-all;
        }
        .cb-suppressed { opacity: 0.65; }
        .cb-muted { color: #6c7a89; font-size: 12px; }
      "))
    ),
    shiny::titlePanel("cranbrain: CRAN Package Preflight"),
    shiny::fluidRow(
      shiny::column(
        width = 4,
        shiny::div(
          class = "cran-card",
          shiny::h4("Choose a package"),
          shiny::fileInput(
            "tarball_upload",
            cb_app_upload_label(),
            accept = c(".gz", ".tar.gz")
          ),
          if (!cb_app_hosted) {
            shiny::textInput(
              "local_path",
              "Or enter a local tarball or package directory",
              placeholder = paste0(
                "C:/packages/mypackage_0.1.0.tar.gz or ",
                "C:/dev/mypackage"
              )
            )
          },
          if (!cb_app_hosted) {
            shiny::checkboxInput(
              "formal",
              "Run formal R CMD check",
              value = TRUE
            )
          },
          if (!cb_app_hosted) {
            shiny::checkboxInput(
              "as_cran",
              "Use --as-cran",
              value = TRUE
            )
          },
          shiny::checkboxInput(
            "checklist",
            "Include manual checklist rules",
            value = TRUE
          ),
          if (!cb_app_hosted) {
            shiny::div(
              class = "cran-warning",
              shiny::strong("Security notice: "),
              "Building and formally checking a package executes its code. ",
              "Only check sources you trust."
            )
          },
          if (cb_app_hosted) {
            shiny::div(
              class = "alert alert-info",
              shiny::strong("Hosted mode: "),
              "uploads receive static knowledge checks only. Formal checks ",
              "and server-local paths are disabled because package checks ",
              "execute code. Uploads and temporary results are deleted when ",
              "the session ends."
            )
          },
          shiny::uiOutput("run_controls"),
          shiny::br(),
          shiny::uiOutput("download_controls")
        )
      ),
      shiny::column(
        width = 8,
        shiny::div(
          class = "cran-card",
          shiny::uiOutput("status")
        ),
        shiny::tabsetPanel(
          id = "tabs",
          shiny::tabPanel(
            "Summary",
            shiny::div(class = "cran-card", shiny::uiOutput("summary"))
          ),
          shiny::tabPanel(
            "Knowledge findings",
            shiny::div(
              class = "cran-card",
              shiny::p(
                shiny::strong("How to read these findings: "),
                "errors indicate likely changes; warnings recommend ",
                "attention; review and checklist items require confirmation ",
                "but do not automatically require changes. Findings are ",
                "grouped by rule; open a group to see every location and ",
                "its evidence."
              ),
              shiny::uiOutput("findings")
            )
          ),
          shiny::tabPanel(
            "Check log",
            shiny::div(
              class = "cran-card",
              shiny::uiOutput("log_caption"),
              shiny::verbatimTextOutput("check_log")
            )
          )
        )
      )
    )
  ),
  server = function(input, output, session) {
    handle <- shiny::reactiveVal(NULL)
    poll <- shiny::reactiveVal(NULL)
    result <- shiny::reactiveVal(NULL)
    state <- shiny::reactiveVal("idle") # idle/running/done/failed/cancelled
    failure <- shiny::reactiveVal(NULL)
    display_name <- shiny::reactiveVal(NULL)
    uploaded_copy <- shiny::reactiveVal(NULL)

    cleanup_workspace <- function(h) {
      if (!is.null(h)) {
        unlink(h$workspace, recursive = TRUE, force = TRUE)
      }
    }

    cleanup_upload <- function() {
      path <- shiny::isolate(uploaded_copy())
      if (!is.null(path) && file.exists(path)) {
        unlink(path, force = TRUE)
      }
      uploaded_copy(NULL)
    }

    session$onSessionEnded(function() {
      h <- shiny::isolate(handle())
      if (!is.null(h)) {
        try(cranbrain::cran_cancel_check(h), silent = TRUE)
        cleanup_workspace(h)
      }
      cleanup_upload()
    })

    selected_target <- shiny::reactive({
      upload <- input$tarball_upload
      if (!is.null(upload) && nzchar(upload$datapath)) {
        return(list(path = upload$datapath, name = upload$name,
                    uploaded = TRUE))
      }
      if (cb_app_hosted) {
        return(list(path = "", name = "", uploaded = FALSE))
      }
      local_path <- input$local_path
      if (is.null(local_path)) local_path <- ""
      path <- trimws(local_path)
      list(path = path, name = basename(path), uploaded = FALSE)
    })

    shiny::observeEvent(input$run_check, {
      cleanup_upload()
      selected <- selected_target()
      path <- selected$path
      if (!nzchar(path) || (!file.exists(path) && !dir.exists(path))) {
        failure(if (cb_app_hosted) {
          "Choose an uploaded source tarball."
        } else {
          paste0(
            "Choose an uploaded tarball or enter an existing local tarball ",
            "or package directory."
          )
        })
        state("failed")
        return()
      }
      if (isTRUE(selected$uploaded)) {
        upload_copy <- tempfile("cranbrain-upload-", fileext = ".tar.gz")
        if (!isTRUE(file.copy(path, upload_copy, overwrite = TRUE))) {
          failure("The uploaded tarball could not be copied for checking.")
          state("failed")
          return()
        }
        path <- upload_copy
        uploaded_copy(upload_copy)
      }

      started <- tryCatch(
        cranbrain::cran_start_check(
          path,
          formal = if (cb_app_hosted) FALSE else isTRUE(input$formal),
          as_cran = if (cb_app_hosted) FALSE else isTRUE(input$as_cran),
          include_checklist = isTRUE(input$checklist)
        ),
        error = function(e) {
          failure(conditionMessage(e))
          state("failed")
          NULL
        }
      )
      if (is.null(started)) {
        cleanup_upload()
        return()
      }

      display_name(selected$name)
      result(NULL)
      failure(NULL)
      poll(NULL)
      handle(started)
      state("running")
    })

    shiny::observeEvent(input$cancel_check, {
      h <- handle()
      if (is.null(h)) return()
      try(cranbrain::cran_cancel_check(h), silent = TRUE)
      cleanup_workspace(h)
      cleanup_upload()
      handle(NULL)
      state("cancelled")
    })

    shiny::observe({
      h <- handle()
      if (is.null(h)) return()
      shiny::invalidateLater(1000, session)
      info <- cranbrain::cran_poll_check(h, log_lines = 500L)
      poll(info)
      elapsed_seconds <- as.numeric(info$elapsed, units = "secs")
      if (identical(info$status, "running") &&
          is.finite(cb_app_timeout) &&
          elapsed_seconds > cb_app_timeout) {
        try(cranbrain::cran_cancel_check(h), silent = TRUE)
        cleanup_workspace(h)
        cleanup_upload()
        handle(NULL)
        failure(sprintf(
          "The hosted check exceeded its %d-second time limit.",
          as.integer(cb_app_timeout)
        ))
        state("failed")
        return()
      }
      if (identical(info$status, "running")) return()

      if (identical(info$status, "done")) {
        collected <- tryCatch(
          cranbrain::cran_collect_check(h, cleanup = TRUE),
          error = function(e) {
            failure(conditionMessage(e))
            state("failed")
            NULL
          }
        )
        if (!is.null(collected)) {
          name <- display_name()
          if (!is.null(name) && nzchar(name)) collected$tarball <- name
          result(collected)
          state("done")
        }
        cleanup_upload()
      } else if (identical(info$status, "cancelled")) {
        cleanup_workspace(h)
        cleanup_upload()
        state("cancelled")
      } else {
        failure(info$error)
        cleanup_workspace(h)
        cleanup_upload()
        state("failed")
      }
      handle(NULL)
    })

    output$run_controls <- shiny::renderUI({
      if (identical(state(), "running")) {
        shiny::actionButton(
          "cancel_check",
          "Cancel check",
          class = "btn-danger",
          width = "100%"
        )
      } else {
        shiny::actionButton(
          "run_check",
          "Check package",
          class = "btn-primary",
          width = "100%"
        )
      }
    })

    output$download_controls <- shiny::renderUI({
      shiny::req(result())
      shiny::tagList(
        shiny::downloadButton(
          "download_report",
          "Download Markdown report",
          style = "width:100%; margin-bottom:8px;"
        ),
        shiny::downloadButton(
          "download_json",
          "Download JSON report",
          style = "width:100%;"
        )
      )
    })

    output$status <- shiny::renderUI({
      current <- state()
      if (identical(current, "running")) {
        info <- poll()
        phase <- if (!is.null(info) && !is.na(info$phase)) {
          info$phase
        } else {
          "starting"
        }
        elapsed <- if (!is.null(info)) cb_app_elapsed(info$elapsed) else "0:00"
        return(shiny::div(
          shiny::strong("Check in progress. "),
          sprintf("Phase: %s. Elapsed: %s.", phase, elapsed),
          shiny::div(
            class = "cb-muted",
            if (cb_app_hosted) {
              "The static scan runs in a cancellable background process."
            } else {
              "The live R CMD build/check log streams in the Check log tab."
            }
          )
        ))
      }
      if (identical(current, "failed")) {
        return(shiny::div(
          class = "alert alert-danger",
          shiny::strong("Check failed: "),
          failure()
        ))
      }
      if (identical(current, "cancelled")) {
        return(shiny::div(
          class = "alert alert-warning",
          shiny::strong("Check cancelled.")
        ))
      }
      checked <- result()
      if (is.null(checked)) {
        return(shiny::div(
          shiny::strong("Ready. "),
          if (cb_app_hosted) {
            "Upload a source tarball for a static knowledge check."
          } else {
            paste0(
              "Upload a source tarball, or enter the path of a local ",
              "tarball or package source directory."
            )
          }
        ))
      }
      shiny::div(
        class = "alert alert-success",
        shiny::strong(paste0(checked$package, " ", checked$version)),
        paste0(" checked. Formal status: ", checked$formal_status)
      )
    })

    output$summary <- shiny::renderUI({
      checked <- result()
      shiny::req(checked)
      report <- checked$knowledge
      suppressed_n <- sum(report$suppressed %in% TRUE)
      active <- report[!report$suppressed %in% TRUE, , drop = FALSE]
      status <- ifelse(active$mode == "checklist", "checklist",
                       active$severity)
      counts <- table(factor(
        status,
        levels = c("error", "warning", "review", "checklist")
      ))
      tile <- function(value, label) {
        shiny::div(
          class = "cran-summary",
          shiny::strong(value),
          shiny::br(),
          label
        )
      }
      shiny::tagList(
        tile(nrow(active), "Active findings"),
        tile(counts[["error"]], "Errors"),
        tile(counts[["warning"]], "Warnings"),
        tile(counts[["review"]], "Review"),
        tile(counts[["checklist"]], "Checklist"),
        tile(suppressed_n, "Suppressed"),
        shiny::hr(),
        shiny::p(shiny::strong("Source: "), checked$tarball),
        shiny::p(shiny::strong("Formal R CMD check: "),
                 checked$formal_status)
      )
    })

    render_group <- function(group, suppressed = FALSE) {
      first <- group[1L, , drop = FALSE]
      status <- if (identical(first$mode, "checklist")) {
        "checklist"
      } else {
        first$severity
      }
      rows <- lapply(seq_len(nrow(group)), function(i) {
        row <- group[i, , drop = FALSE]
        shiny::tags$tr(
          shiny::tags$td(cb_app_location(row$file, row$line)),
          shiny::tags$td(
            if (!is.na(row$evidence) && nzchar(row$evidence)) {
              shiny::tags$code(row$evidence)
            } else {
              shiny::span(class = "cb-muted", "no line evidence")
            }
          ),
          shiny::tags$td(
            if (suppressed) {
              shiny::span(paste0("Suppressed: ", row$suppression_reason))
            } else {
              shiny::span(paste0(row$can_dismiss, " - ", row$dismiss_reason))
            }
          )
        )
      })
      shiny::tags$details(
        class = paste("cb-group", if (suppressed) "cb-suppressed"),
        open = if (identical(status, "error") && !suppressed) NA else NULL,
        shiny::tags$summary(
          shiny::span(class = cb_app_badge_class(status), toupper(status)),
          shiny::tags$a(
            href = first$source, target = "_blank", first$rule_id
          ),
          " ", first$title,
          sprintf(" (%d)", nrow(group)),
          shiny::span(
            class = "cb-muted",
            paste0(
              "  [", first$authority,
              if ("last_verified" %in% names(first)) {
                paste0(", verified ", first$last_verified)
              } else {
                ""
              },
              "]"
            )
          )
        ),
        shiny::p(class = "cb-muted", first$message),
        shiny::tags$table(
          shiny::tags$thead(shiny::tags$tr(
            shiny::tags$th("Location"),
            shiny::tags$th("Evidence"),
            shiny::tags$th(if (suppressed) "Suppression" else "Can dismiss?")
          )),
          shiny::tags$tbody(rows)
        ),
        shiny::p(shiny::strong("Guidance: "), first$fix)
      )
    }

    output$findings <- shiny::renderUI({
      checked <- result()
      shiny::req(checked)
      report <- checked$knowledge
      if (!nrow(report)) {
        return(shiny::p("No findings from the enabled knowledge checks."))
      }
      active <- report[!report$suppressed %in% TRUE, , drop = FALSE]
      suppressed <- report[report$suppressed %in% TRUE, , drop = FALSE]

      severity_rank <- function(chunk) {
        status <- ifelse(chunk$mode == "checklist", "checklist",
                         chunk$severity)
        min(match(status, c("error", "warning", "review", "checklist")))
      }
      groups <- split(active, active$rule_id)
      groups <- groups[order(vapply(groups, severity_rank, numeric(1L)))]

      suppressed_groups <- split(suppressed, suppressed$rule_id)

      shiny::tagList(
        lapply(groups, render_group),
        if (nrow(suppressed)) {
          shiny::tagList(
            shiny::hr(),
            shiny::h5(sprintf(
              "Suppressed by .cranbrain (%d)", nrow(suppressed)
            )),
            lapply(suppressed_groups, render_group, suppressed = TRUE)
          )
        }
      )
    })

    output$log_caption <- shiny::renderUI({
      if (identical(state(), "running")) {
        shiny::p(class = "cb-muted",
                 "Live log; refreshes every second while the check runs.")
      } else {
        NULL
      }
    })

    output$check_log <- shiny::renderText({
      if (identical(state(), "running")) {
        info <- poll()
        if (is.null(info) || !length(info$log)) {
          return("Waiting for the background check to produce output...")
        }
        return(paste(info$log, collapse = "\n"))
      }
      checked <- result()
      if (is.null(checked)) {
        return("Run a check to see the R CMD check log.")
      }
      if (!length(checked$formal_log)) {
        return("Formal R CMD check was not run or produced no log.")
      }
      paste(checked$formal_log, collapse = "\n")
    })

    report_filename <- function(extension) {
      function() {
        checked <- result()
        if (is.null(checked)) {
          paste0("cranbrain-report.", extension)
        } else {
          paste0(checked$package, "-", checked$version,
                 "-cranbrain-report.", extension)
        }
      }
    }

    output$download_report <- shiny::downloadHandler(
      filename = report_filename("md"),
      content = function(file) {
        checked <- result()
        shiny::req(checked)
        cranbrain::write_cran_report(checked$knowledge, file,
                                     format = "markdown")
        connection <- base::file(file, open = "a", encoding = "UTF-8")
        on.exit(close(connection), add = TRUE)
        writeLines(
          c(
            "",
            "# Formal R CMD check",
            "",
            paste0("Status: ", checked$formal_status),
            "",
            "```text",
            checked$formal_log,
            "```",
            ""
          ),
          connection
        )
      }
    )

    output$download_json <- shiny::downloadHandler(
      filename = report_filename("json"),
      content = function(file) {
        checked <- result()
        shiny::req(checked)
        cranbrain::write_cran_report(checked$knowledge, file,
                                     format = "json")
      }
    )
  }
)
