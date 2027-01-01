# The page's picture (thumbnail.png and thumbnail-dark.png): the council's design over the streets around it.
# Run from the repository root, after make_map_data.py. @edtiss
library(ggplot2); source("R/colours.R")
net <- jsonlite::fromJSON("maps/powderhall-flows.json", simplifyVector = FALSE)$lines
xy <- function(v) { v <- unlist(v); data.frame(lon = v[c(TRUE, FALSE)], lat = v[c(FALSE, TRUE)]) }
inside <- function(d) any(d$lon > -3.275 & d$lon < -3.2 & d$lat > 55.94 & d$lat < 55.972)
st <- lapply(net, function(l) xy(l[[1]])); st <- st[vapply(st, inside, TRUE)]
st <- do.call(rbind, Map(function(d, i) cbind(d, g = i), st, seq_along(st)))
d <- jsonlite::fromJSON("maps/roseburn.json", simplifyVector = FALSE)
se <- Filter(function(s) s$view == "council", d$sections)
pa <- do.call(rbind, Map(function(s, i) { m <- matrix(unlist(s$pts), ncol = 2, byrow = TRUE); data.frame(lat = m[, 1], lon = m[, 2], g = i, w = s$path_m, tracks = s$tracks) }, se, seq_along(se)))
for (m in c("light", "dark")) {
  dark <- m == "dark"; bg <- if (dark) "#222222" else "#FFFFFF"
  cols <- if (dark) c(pal[["red_light"]], pal[["blue_light"]]) else c(pal[["red"]], pal[["blue"]])
  p <- ggplot() + geom_path(data = st, aes(lon, lat, group = g), colour = if (dark) "#444444" else "#D6D6CE", linewidth = 0.4) +
    geom_path(data = pa, aes(lon + 0.00022, lat, group = g, linewidth = tracks), colour = if (dark) "#E8ECEF" else "#3B3B3B") +
    geom_path(data = pa, aes(lon - 0.00022, lat, group = g, colour = w < 2.5), linewidth = 2.2) +
    scale_colour_manual(values = c(`TRUE` = cols[1], `FALSE` = cols[2]), guide = "none") + scale_linewidth(range = c(0.8, 1.9), guide = "none") +
    coord_quickmap(xlim = c(-3.27, -3.205), ylim = c(55.9425, 55.9695), expand = FALSE) + theme_void() +
    theme(plot.background = element_rect(fill = bg, colour = NA))
  ragg::agg_png(file.path("projects/roseburn", paste0("thumbnail", if (dark) "-dark", ".png")), width = 900, height = 520, res = 110, background = bg); print(p); dev.off()
}
