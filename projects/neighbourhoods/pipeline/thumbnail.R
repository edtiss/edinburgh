# Thumbnail: each output area, coloured by the share of households in a 20-minute neighbourhood on foot. @edtiss
local({
  library(ggplot2)
  a <- read.csv("projects/neighbourhoods/data/output_areas.csv")
  for (m in c("light", "dark")) {
    dark <- m == "dark"
    cols <- if (dark) c("#CD534C", "#e08a84", "#6f6f6f", "#7AA6DC", "#0073C2") else c("#A73030", "#CD534C", "#c4c4c4", "#7AA6DC", "#003C67")
    p <- ggplot(a, aes(lon, lat, colour = basic_walking / households)) + geom_point(size = 0.9) +
      scale_colour_gradientn(colours = cols, limits = c(0, 1), guide = "none") +
      coord_quickmap(xlim = c(-3.34, -3.08), ylim = c(55.895, 55.99)) + theme_void()
    ggsave(paste0("projects/neighbourhoods/thumbnail", if (dark) "-dark" else "", ".png"), p,
           width = 6, height = 3.9, dpi = 200, bg = if (dark) "#101316" else "white")
  }
})
