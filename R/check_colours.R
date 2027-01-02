# Fails if a strong colour is typed into a page, chart, map or style instead of being read from
# R/colours.R, whether or not it is one of the site's own. Greys and very pale or very dark
# tints are fine: they are backgrounds and borders. Run by R/pre-render.R. @edtiss
local({
  source("R/colours.R", local = TRUE)
  files <- c(list.files("R", "\\.R$", full.names = TRUE), list.files("assets", "\\.(scss|css|js|html)$", recursive = TRUE, full.names = TRUE),
             list.files("maps", "\\.html$", full.names = TRUE), list.files("projects", "\\.qmd$", recursive = TRUE, full.names = TRUE),
             "projects/active-travel/timeline.html")
  # not checked: the colour files themselves, Leaflet, and private work
  files <- files[file.exists(files) & !grepl("assets/colours\\.|R/colours\\.R|assets/leaflet|live_private|_work|maps/roseburn-(tram|draw|sheet)|street-scars", files)]
  # pages that can't read colours.js: they may use the palette's own values, and nothing else
  own <- grepl("gate\\.html$|timeline\\.html$", files)
  strong <- function(h) {                       # far from grey, and neither nearly white nor nearly black
    v <- grDevices::col2rgb(h); hi <- apply(v, 2, max); lo <- apply(v, 2, min)
    hi - lo > 60 & hi > 90
  }
  ours <- toupper(c(pal, unlist(ed_colours)))
  bad <- unlist(lapply(seq_along(files), function(k) {
    x <- readLines(files[k], warn = FALSE, encoding = "UTF-8")
    i <- grep("#[0-9A-Fa-f]{6}", x, useBytes = TRUE)
    unlist(lapply(i, function(n) {
      h <- unique(toupper(regmatches(x[n], gregexpr("#[0-9A-Fa-f]{6}(?![0-9A-Za-z])", x[n], perl = TRUE, useBytes = TRUE))[[1]]))
      h <- h[strong(h) & !(own[k] & h %in% ours)]
      if (length(h)) paste0(files[k], ":", n, " ", paste(h, collapse = " "))
    }))
  }))
  if (length(bad)) stop("Colours typed in by hand; use R/colours.R instead:\n", paste(bad, collapse = "\n"), call. = FALSE)
})
