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

The hosted image does not install dependencies required by arbitrary uploaded
packages. Knowledge checks work normally; formal `R CMD check` results may
report dependencies that are not installed in the container.
