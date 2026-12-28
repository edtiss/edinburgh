# Thumbnails (light and dark) for the path comfort page. Run from the repository root. @edtiss
suppressPackageStartupMessages(library(ggplot2))
s <- read.csv("projects/bounce/data/segments.csv")
lv <- c("Not uncomfortable", "A little uncomfortable", "Fairly uncomfortable", "Uncomfortable", "Very uncomfortable", "Extremely uncomfortable")
s$comfort <- factor(s$comfort, levels = lv); s <- s[order(as.integer(s$comfort)), ]
cols <- c(pal[["blue"]], pal[["blue_light"]], pal[["yellow"]], pal[["red_light"]], pal[["red"]], pal[["charcoal"]]); cols_dk <- c(pal[["blue_mid"]], pal[["blue_light"]], pal[["yellow"]], pal[["red_light"]], pal[["red"]], pal[["white"]])
for (dark in c(FALSE, TRUE)) {
  bg <- if (dark) "#222222" else "white"
  p <- ggplot(s, aes(lon, lat, colour = comfort)) + geom_point(size = 0.7) + scale_colour_manual(values = if (dark) cols_dk else cols, guide = "none") +
    coord_fixed(1 / cos(55.95 * pi / 180), xlim = c(-3.27, -3.09), ylim = c(55.925, 55.985)) + theme_void() +
    theme(plot.background = element_rect(fill = bg, colour = NA))
  ragg::agg_png(paste0("projects/bounce/thumbnail", if (dark) "-dark", ".png"), width = 900, height = 520, res = 150, background = bg); print(p); invisible(dev.off())
}
