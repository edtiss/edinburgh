# Makes the small tables the St Mark's footbridge page and map read, from the model outputs.
# Run from the repository root after stmarks/02_points_of_interest.R in the model repo (edtiss/powderhall-model):
#   source("projects/stmarks/pipeline/make_site_data.R")
# Reads E:/emtis/Documents/R code/on GitHub/powderhall/stmarks/data. Writes projects/stmarks/data/, the thumbnail
# and maps/stmarks.json. @edtiss
suppressPackageStartupMessages({library(sf); library(dplyr); library(ggplot2)})
src <- "E:/emtis/Documents/R code/on GitHub/powderhall/stmarks/data"
if (exists("SM_SRC")) src <- SM_SRC   # the published figures count hills: SM_SRC is "E:/emtis/Documents/R code/local only/powderhall-hills/stmarks/data"
out <- "projects/stmarks/data"
dir.create(out, showWarnings = FALSE, recursive = TRUE)
for (f in c("poi_summary.csv", "people.csv", "commuting.csv", "with_powderhall.csv", "near_bridge.csv")) file.copy(file.path(src, f), file.path(out, f), overwrite = TRUE)
ps <- read.csv(file.path(src, "poi_summary.csv")); pp <- read.csv(file.path(src, "poi_points.csv"))
pf <- read.csv(file.path(src, "poi_flows.csv")); pf$name[is.na(pf$name)] <- ""
po <- read.csv(file.path(src, "poi_origins.csv"))

# ---- Map file: places with the bridge on at least 250 residents' routes, most first. Whole routes from every home
#      output area, nothing trimmed. One list of lines, each with the residents on it for every place:
#      [place number, with the bridge, with it closed, ...]. Each place also lists its homes [lon, lat, residents, ...] ----
keep <- ps[ps$residents_via_bridge >= 250, ]; keep <- keep[order(-keep$residents_via_bridge), ]
pf <- pf[pf$point %in% keep$point, ]; pf$k <- match(pf$point, keep$point) - 1L
for (v in c("open", "closed")) pf[[v]] <- as.integer(signif(pf[[v]], 3))
pf$link <- paste(pf$lon1, pf$lat1, pf$lon2, pf$lat2)
pf <- pf[order(pf$link, pf$k), ]
vals <- vapply(split(paste(pf$k, pf$open, pf$closed, sep = ","), pf$link), paste, "", collapse = ",")
one <- pf[match(names(vals), pf$link), ]
s <- st_sfc(lapply(seq_len(nrow(one)), \(i) st_linestring(rbind(c(one$lon1[i], one$lat1[i]), c(one$lon2[i], one$lat2[i])))))
lines <- unname(unlist(lapply(split(seq_len(nrow(one)), paste(one$bridge, one$name, vals, sep = "|")), \(i) {
  g <- if (length(i) == 1) s[i] else suppressWarnings(st_line_merge(st_combine(s[i])))
  parts <- if (inherits(g[[1]], "MULTILINESTRING")) unclass(g[[1]]) else list(unclass(g[[1]]))
  lapply(parts, \(p) list(as.vector(t(round(p[, 1:2], 5))), as.integer(one$bridge[i[1]]), one$name[i[1]],
                          as.integer(strsplit(vals[[i[1]]], ",")[[1]])))
}), recursive = FALSE, use.names = FALSE))
places <- lapply(seq_len(nrow(keep)), \(i) { p <- pp[pp$point == keep$point[i], ]; h <- po[po$point == keep$point[i], ]
  c(list(name = p$point, lon = p$lon, lat = p$lat), as.list(keep[i, c("residents_within_open", "residents_via_bridge", "walk_via_bridge", "cycle_via_bridge", "walk_extra_m", "cycle_extra_m", "walk_too_far_closed")]),
    list(homes = as.vector(t(as.matrix(h[, c("lon", "lat", "residents")]))))) })
br <- pf[pf$bridge == 1, ]; stopifnot(nrow(br) > 0)
mid <- c(mean(c(br$lon1, br$lon2)), mean(c(br$lat1, br$lat2)))
dir.create("maps", showWarnings = FALSE)
jsonlite::write_json(list(places = places, lines = lines, bridge = rev(mid)), "maps/stmarks.json", auto_unbox = TRUE, digits = NA, na = "null")

# ---- Thumbnail: routes to the most affected place, in the map's colours ----
t1 <- pf[pf$point == keep$point[1], ]; t1$gain <- t1$closed - t1$open
h1 <- po[po$point == keep$point[1], ]
th <- ggplot() +
  geom_segment(data = t1[t1$open > 0 & t1$bridge == 0, ], aes(x = lon1, y = lat1, xend = lon2, yend = lat2, linewidth = open), colour = "#155F83", alpha = 0.7, lineend = "round", show.legend = FALSE) +
  geom_segment(data = t1[t1$gain > 0.05 * t1$closed, ], aes(x = lon1, y = lat1, xend = lon2, yend = lat2, linewidth = gain), colour = "#FFA319", lineend = "round", show.legend = FALSE) +
  annotate("point", x = mid[1], y = mid[2], size = 4, colour = "#800000") +
  scale_linewidth(range = c(0.2, 2.4), limits = c(0, max(t1$open, t1$closed))) +
  coord_quickmap(xlim = range(c(h1$lon, pp$lon[pp$point == keep$point[1]])),
                 ylim = range(c(h1$lat, pp$lat[pp$point == keep$point[1]]))) +
  theme_void() + theme(plot.background = element_rect(fill = "white", colour = NA))
ggsave("projects/stmarks/thumbnail.png", th, width = 6, height = 3.4, dpi = 150, bg = "white")
message("Wrote ", out, ", maps/stmarks.json (", nrow(keep), " places, ", length(lines), " lines) and the thumbnail")
