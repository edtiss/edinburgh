# Runs before every render. 1) Copies each page's title and subtitle from words/ into the page.
# 2) Builds the little script that keeps the site light by day and dark by night. @edtiss
source("R/words.R")
source("R/colours.R")
source("R/check_colours.R")
source("R/dark_thumbnails.R")
pages <- c(home = "index.qmd", about = "about.qmd", hangars = "projects/hangars/index.qmd",
           `leith-walk` = "projects/picardy/index.qmd", powderhall = "projects/powderhall/index.qmd", stmarks = "projects/stmarks/index.qmd",
           collisions = "projects/junction-costs/index.qmd", commuting = "projects/commuting/index.qmd",
           `just-eat` = "projects/justeat/index.qmd",
           energy = "projects/energy/index.qmd", housing = "projects/housing/index.qmd",
           parking = "projects/parking/index.qmd", `data-sources` = "sources.qmd",
           `bus-speeds` = "projects/bus-speeds/index.qmd",
           neighbourhoods = "projects/neighbourhoods/index.qmd",
           bounce = "projects/bounce/index.qmd", cars = "projects/cars/index.qmd",
           clusters = "projects/clusters/map.qmd",
           travel = "projects/travel/index.qmd", `congestion-zone` = "projects/congestion-zone/index.qmd",
           `cycling-wins` = "projects/cycling-wins/index.qmd", `picardy-junction` = "projects/picardy-junction/index.qmd",
           roadworks = "projects/roadworks/index.qmd",
           `elm-row` = "projects/elm-row/index.qmd", silverknowes = "projects/silverknowes/index.qmd",
           roseburn = "projects/roseburn/index.qmd")
pages <- pages[file.exists(pages) & file.exists(file.path("words", paste0(names(pages), ".md")))]   # skip drafts not in the repository
for (p in names(pages)) {
  w <- words(p); x <- readLines(pages[[p]], encoding = "UTF-8", warn = FALSE); new <- x
  for (k in c("title", "subtitle")) {
    i <- grep(paste0("^", k, ":"), new)[1]
    if (!is.na(i)) new[i] <- paste0(k, ": \"", gsub("\"", "'", w(k), fixed = TRUE), "\"")
  }
  if (!identical(new, x)) writeLines(new, pages[[p]], useBytes = TRUE)
}
theme <- c("<script>", readLines("assets/sun.js", warn = FALSE),
  "try { if (!sessionStorage.getItem('ed-theme-chosen')) localStorage.setItem('quarto-color-scheme', edSun.isNight() ? 'alternate' : 'default'); } catch (e) {}",
  "document.addEventListener('click', function (e) { if (e.target.closest && e.target.closest('.quarto-color-scheme-toggle')) try { sessionStorage.setItem('ed-theme-chosen', '1'); } catch (x) {} }, true);",
  "</script>")
if (!file.exists("assets/theme-head.html") || !identical(readLines("assets/theme-head.html", warn = FALSE), theme)) writeLines(theme, "assets/theme-head.html")

# A page is only re-run when its own file changes ("freeze"), so stamp each page with a fingerprint
# of its wording: editing words/<page>.md then always rebuilds that page.
for (p in names(pages)) {
  files <- c(pages[[p]], sub("index[.]qmd$", "map.qmd", pages[[p]]), sub("index[.]qmd$", "wards.qmd", pages[[p]]), sub("index[.]qmd$", "speed-map.qmd", pages[[p]]))
  stamp <- paste0("words-version: ", unname(tools::md5sum(file.path("words", paste0(p, ".md")))))
  for (f in unique(files[file.exists(files)])) {
    x <- readLines(f, encoding = "UTF-8", warn = FALSE)
    i <- grep("^words-version:", x)
    new <- if (length(i)) replace(x, i[1], stamp) else append(x, stamp, after = 1)
    if (!identical(new, x)) writeLines(new, f, useBytes = TRUE)
  }
}

# "Data last updated" on the cycle counter page follows the newest count
local({
  d <- utils::read.csv("projects/picardy/data/picardy_counts.csv"); f <- "projects/picardy/index.qmd"
  x <- readLines(f, encoding = "UTF-8", warn = FALSE); new <- sub("^date-modified: .*", paste("date-modified:", max(d$date)), x)
  if (!identical(new, x)) writeLines(new, f, useBytes = TRUE)
})
