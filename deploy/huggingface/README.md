---
title: cranbrain
emoji: 🧠
colorFrom: blue
colorTo: gray
sdk: docker
app_port: 7860
fullWidth: true
short_description: Evidence-based CRAN preflight checks for R packages.
---

# cranbrain

This Docker Space runs the `cranbrain` Shiny application.

Copy this file to `README.md` in the Hugging Face Space repository and commit
the repository-root `Dockerfile`, `docker-run.R`, and package source.

The hosted image runs static knowledge checks only. Formal `R CMD check` and
server-local paths are disabled because checking an arbitrary package executes
its code. Uploads are limited to 25 MB compressed, 5,000 archive entries,
100 MB extracted, and two minutes of processing time. Temporary files are
removed when the Shiny session ends.
