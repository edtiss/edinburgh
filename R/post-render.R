# Runs after every `quarto render`: copy the interactive maps into the built site.
# (Quarto copies `resources` before the pages run, so maps made while rendering would
# otherwise only appear after a second render.)
out <- Sys.getenv("QUARTO_PROJECT_OUTPUT_DIR", "docs")
dir.create(file.path(out, "maps"), showWarnings = FALSE, recursive = TRUE)
f <- list.files("maps", full.names = TRUE)
f <- f[basename(f) != ".gitkeep"]
file.copy(f, file.path(out, "maps"), overwrite = TRUE)
# the map pages can be opened on their own, so they get the same tab icon and visitor count as every page
gate <- paste0('<link rel="icon" href="../assets/castle.svg" type="image/svg+xml">\n',
               paste(readLines("assets/goatcounter.html", encoding = "UTF-8", warn = FALSE), collapse = "\n"))
for (m in list.files(file.path(out, "maps"), pattern = "[.]html$", full.names = TRUE)) {
  x <- paste(readLines(m, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  at <- regexpr("<head>", x, fixed = TRUE)
  stopifnot(at > 0)
  con <- file(m, "wb"); writeLines(paste0(substr(x, 1, at + 5), "\n", gate, substr(x, at + 6, nchar(x))), con, useBytes = TRUE); close(con)
}
