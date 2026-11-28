# Runs after every `quarto render`: copy the interactive maps into the built site.
# (Quarto copies `resources` before the pages run, so maps made while rendering would
# otherwise only appear after a second render.)
out <- Sys.getenv("QUARTO_PROJECT_OUTPUT_DIR", "docs")
dir.create(file.path(out, "maps"), showWarnings = FALSE, recursive = TRUE)
f <- list.files("maps", full.names = TRUE)
f <- f[basename(f) != ".gitkeep"]
file.copy(f, file.path(out, "maps"), overwrite = TRUE)
