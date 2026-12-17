# The front-page and link picture, light and dark, drawn straight in the site colours.
# Run from the site root; needs the path flows from the sibling powderhall project.
suppressPackageStartupMessages({library(sf); library(ggplot2)})
source("R/colours.R")
src <- "../powderhall/data"
fl <- st_read(file.path(src, "path_flows.geojson"), quiet = TRUE)
fl <- fl[fl$type != "road" | fl$bike >= 3 | fl$walk >= 1 | fl$bike + fl$walk + 0.5 * (fl$car_pool + fl$car_walk) >= 5, ]
fr <- fl[fl$type == "road" & fl$bike >= 10, ]
co <- st_read("projects/powderhall/data/corridor.geojson", quiet = TRUE)
draw <- function(file, page, routes, path, alpha) {
  p <- ggplot() +
    geom_sf(data = fr, aes(linewidth = bike), colour = routes, alpha = alpha, lineend = "butt", show.legend = FALSE) +
    geom_sf(data = co, colour = path, linewidth = 1.6) +
    scale_linewidth(range = c(0.15, 2.2)) + theme_void() +
    theme(plot.background = element_rect(fill = page, colour = NA))
  ggsave(file.path("projects/powderhall", file), p, width = 6, height = 3.4, dpi = 150, bg = page)
}
draw("thumbnail.png", pal[["white"]], pal[["blue"]], pal[["maroon"]], 0.6)
draw("thumbnail-dark.png", ed_colours$dark$page, ed_colours$dark$series[1], ed_colours$dark$highlight, 1)
