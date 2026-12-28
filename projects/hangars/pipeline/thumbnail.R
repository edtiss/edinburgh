# Thumbnails (light and dark) for the hangars and collisions pages. Run from the repository root.
# Hangars: demand (red) and spaces filled (blue) over the wards. Collisions: junctions sized by
# raw cost. @edtiss
suppressPackageStartupMessages({library(sf); library(ggplot2)})
wd <- st_read("projects/hangars/data/wards.geojson", quiet = TRUE)
h <- read.csv("projects/hangars/data/hangars.csv"); h <- h[order(-h$total_demand_26), ]
j <- read.csv("projects/junction-costs/data/junction_costs.csv"); j <- j[order(j$value_raw_gbp), ]
draw <- function(layers, xlim, ylim, file, dark) {
  bg <- if (dark) "#222222" else "white"
  p <- ggplot() + geom_sf(data = wd, fill = if (dark) "#171b20" else "grey96", colour = if (dark) "#323a43" else "grey80", linewidth = 0.2) +
    layers + coord_sf(xlim = xlim, ylim = ylim, expand = FALSE) + theme_void() + theme(plot.background = element_rect(fill = bg, colour = NA))
  ragg::agg_png(file, width = 900, height = 520, res = 150, background = bg); print(p); invisible(dev.off())
}
for (dark in c(FALSE, TRUE)) {
  tag <- if (dark) "-dark" else ""
  draw(list(geom_point(data = h, aes(lon, lat, size = total_demand_26), colour = if (dark) pal[["red_light"]] else pal[["red"]], alpha = 0.55),
            geom_point(data = h, aes(lon, lat, size = spaces_filled_26), colour = if (dark) pal[["blue_mid"]] else pal[["blue"]]),
            scale_size_area(max_size = 11, guide = "none")),
       c(-3.27, -3.10), c(55.915, 55.985), paste0("projects/hangars/thumbnail", tag, ".png"), dark)
  draw(list(geom_point(data = j, aes(lon, lat, size = value_raw_gbp), colour = if (dark) pal[["red_light"]] else pal[["red"]], alpha = 0.65),
            scale_size_area(max_size = 7, guide = "none")),
       c(-3.30, -3.08), c(55.915, 55.99), paste0("projects/junction-costs/thumbnail", tag, ".png"), dark)
}
