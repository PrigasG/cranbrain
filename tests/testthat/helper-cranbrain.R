make_package <- function() {
  path <- tempfile("cranbrain-pkg-")
  dir.create(path)
  dir.create(file.path(path, "R"))
  writeLines(
    c(
      "Package: examplepkg",
      "Title: Example Package for Tests",
      "Version: 0.0.1",
      "Authors@R: person('A', 'B', email = 'a@example.com', role = c('aut', 'cre'))",
      "Description: This is a test package. It has two sentences.",
      "License: MIT + file LICENSE",
      "Encoding: UTF-8"
    ),
    file.path(path, "DESCRIPTION")
  )
  writeLines(
    c("YEAR: 2026", "COPYRIGHT HOLDER: A B"),
    file.path(path, "LICENSE")
  )
  path
}

make_tarball <- function(path) {
  parent <- dirname(path)
  tarball <- tempfile(fileext = ".tar.gz")
  old <- setwd(parent)
  on.exit(setwd(old), add = TRUE)
  utils::tar(
    tarball,
    files = basename(path),
    compression = "gzip",
    compression_level = 6
  )
  tarball
}
