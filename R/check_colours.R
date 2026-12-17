# Fails if a palette colour is typed into a page, chart, map or style instead of
# being read from R/colours.R. Run by R/pre-render.R. @edtiss
local({
  source("R/colours.R", local = TRUE)
  files <- c(list.files("R", "\\.R$", full.names = TRUE), list.files("assets", "\\.(scss|css|js)$", recursive = TRUE, full.names = TRUE),
             list.files("maps", "\\.html$", full.names = TRUE), list.files("projects", "\\.qmd$", recursive = TRUE, full.names = TRUE))
  # not checked: the colour files themselves, Leaflet, private work, and unpublished drafts
  files <- files[!grepl("assets/colours\\.|R/colours\\.R|assets/leaflet|live_private|_work|bus-speeds|travel|roseburn|street-scars", files)]
  hex <- paste0("#(", paste(sub("#", "", pal[names(pal) != "white"]), collapse = "|"), ")")
  bad <- unlist(lapply(files, function(f) {
    i <- grep(hex, readLines(f, warn = FALSE, encoding = "UTF-8"), ignore.case = TRUE)
    if (length(i)) paste0(f, ":", i)
  }))
  if (length(bad)) stop("Colours typed in by hand; use R/colours.R instead:\n", paste(bad, collapse = "\n"), call. = FALSE)
})
