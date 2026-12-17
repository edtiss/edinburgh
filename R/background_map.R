# ==============================================================================
# background_map.R - the faint street map behind the About page.
#
# Run by hand from the site root when the picture should change:
#   source("R/background_map.R")
# It writes assets/background-light.svg and assets/background-dark.svg. The site
# build only uses those two files, so it never needs the OpenStreetMap extract.
#
# Streets, water and cycle routes are OpenStreetMap, from the extract kept with
# the STATS19 project. Contours are real heights from Terrain Tiles (AWS Open Data):
# https://s3.amazonaws.com/elevation-tiles-prod/terrarium/12/x/y.png, x 2008-2013,
# y 1275-1278, kept outside the repository. @edtiss
# ==============================================================================
library(sf)

osm_dir <- Sys.getenv("ED_OSM_DIR", "../STATS19/data/osm")
gpkg <- file.path(osm_dir, "edinburgh_osm.gpkg")
pbf <- file.path(osm_dir, "geofabrik_scotland-latest.osm.pbf")

# the window on the whole city, British National Grid metres, 16:10
box <- c(xmin = 310000, ymin = 664500, xmax = 334000, ymax = 679500)
wide <- 2400
scale <- wide / (box[["xmax"]] - box[["xmin"]])
tall <- round((box[["ymax"]] - box[["ymin"]]) * scale)
window <- st_as_sfc(st_bbox(box, crs = 27700))

read <- function(layer) st_read(gpkg, layer, quiet = TRUE)
base <- read("basemap")
areas <- read("areas")

# ---- cycle routes: cycleways, shared paths signed for bikes, lanes on streets ----
ll <- st_bbox(st_transform(window, 4326))
cycle <- st_read(pbf, quiet = TRUE, wkt_filter = st_as_text(st_as_sfc(ll)), query = paste(
  "SELECT highway, other_tags FROM lines WHERE highway = 'cycleway'",
  "OR (highway IN ('path','footway','bridleway','pedestrian') AND other_tags LIKE '%\"bicycle\"=>\"designated\"%')",
  "OR (highway IS NOT NULL AND (other_tags LIKE '%\"cycleway%=>\"lane\"%' OR other_tags LIKE '%\"cycleway%=>\"track\"%'))"))
cycle <- st_transform(cycle, 27700)
# join the many short OpenStreetMap pieces first, so dropping stubs leaves no gaps in a route
cycle <- st_line_merge(st_union(st_geometry(cycle)))
cycle <- st_cast(cycle, "LINESTRING")

# ---- SVG paths ----------------------------------------------------------------
num <- function(x) sub("[.]0$", "", sprintf("%.1f", x))
path <- function(m, close = FALSE) {
  x <- num((m[, 1] - box[["xmin"]]) * scale)
  y <- num((box[["ymax"]] - m[, 2]) * scale)
  keep <- c(TRUE, x[-1] != x[-length(x)] | y[-1] != y[-length(y)])
  if (sum(keep) < 2) return("")
  paste0("M", paste(x[keep], y[keep], collapse = " "), if (close) "Z" else "")
}
shapes <- function(g, type, tol = 12, min_len = 0, close = FALSE) {
  g <- st_geometry(g)
  g <- st_simplify(g, dTolerance = tol)
  g <- suppressWarnings(st_intersection(g, window))
  g <- g[!st_is_empty(g)]
  if (!length(g)) return("")
  if (any(st_geometry_type(g) == "GEOMETRYCOLLECTION")) g <- st_collection_extract(g, type)
  if (type == "LINESTRING") {
    g <- st_cast(st_cast(g, "MULTILINESTRING"), "LINESTRING")
    g <- g[as.numeric(st_length(g)) >= min_len]
    parts <- lapply(g, unclass)
  } else {
    g <- st_cast(st_cast(g, "MULTIPOLYGON"), "POLYGON")
    g <- g[as.numeric(st_area(g)) >= 2500]
    parts <- unlist(lapply(g, unclass), recursive = FALSE)
  }
  paste(vapply(parts, path, "", close = close), collapse = "")
}
layer <- function(cls) base[base$class %in% cls, ]

# ---- the sea: cut the window along the coastline, keep the northern side -------
coast <- st_line_merge(st_union(st_geometry(layer("coast"))))
# the cut is made on a wider window: the harbour walls would otherwise split the sea in two
wider <- st_as_sfc(st_bbox(c(xmin = 310000, ymin = 664500, xmax = 334000, ymax = 679500), crs = 27700))
cut <- st_collection_extract(st_polygonize(st_union(c(st_cast(wider, "LINESTRING"), coast))), "POLYGON")
north <- st_sfc(st_point(c(322000, 679480)), crs = 27700)
sea <- cut[lengths(st_intersects(cut, north)) > 0]
sea <- st_intersection(sea, window)
message("sea covers ", round(100 * sum(as.numeric(st_area(sea))) / as.numeric(st_area(window))), "% of the window")

# ---- contours from real heights ------------------------------------------------
# Terrain Tiles (AWS Open Data), zoom 12 "terrarium" PNGs: height = R*256 + G + B/256 - 32768
dem_dir <- Sys.getenv("ED_DEM_DIR", "../../local only/terrain/edinburgh-z12")
side <- 2 * 20037508.342789 / 4096                      # width of one zoom 12 tile, metres
tiles <- lapply(list.files(dem_dir, "^12_.*[.]png$", full.names = TRUE), function(f) {
  at <- as.integer(strsplit(sub("[.]png$", "", basename(f)), "_")[[1]])
  p <- png::readPNG(f) * 255
  left <- at[2] * side - 20037508.342789
  top <- 20037508.342789 - at[3] * side
  terra::rast(p[, , 1] * 256 + p[, , 2] + p[, , 3] / 256 - 32768,
              extent = terra::ext(left, left + side, top - side, top), crs = "EPSG:3857")
})
stopifnot(length(tiles) > 0)
grid <- terra::rast(xmin = box[["xmin"]], xmax = box[["xmax"]], ymin = box[["ymin"]], ymax = box[["ymax"]],
                    resolution = 40, crs = "EPSG:27700")
dem <- terra::project(do.call(terra::merge, tiles), grid, method = "bilinear")
# smooth out buildings and noise so the lines flow
dem <- terra::focal(dem, terra::focalMat(dem, 70, "Gauss"), "sum", na.rm = TRUE, expand = TRUE)
message("heights run from ", paste(round(terra::minmax(dem)), collapse = " to "), " m")
z <- terra::as.matrix(dem, wide = TRUE)
z <- t(z[nrow(z):1, ])
contour_set <- function(levels) {
  r <- grDevices::contourLines(terra::xFromCol(dem), rev(terra::yFromRow(dem)), z, levels = levels)
  r <- st_sfc(lapply(r, function(r) st_linestring(cbind(r$x, r$y))), crs = 27700)
  st_difference(r, st_union(sea))
}
levels <- seq(20, 480, 20)                              # few lines, so the shape reads
contours <- contour_set(levels[levels %% 100 != 0])
index <- contour_set(levels[levels %% 100 == 0])         # every fifth line is heavier

d <- list(
  sea      = shapes(sea, "POLYGON", 20, close = TRUE),
  water    = shapes(areas[areas$class == "water", ], "POLYGON", 8, close = TRUE),
  coast    = shapes(layer("coast"), "LINESTRING", 20),
  river    = shapes(layer("river"), "LINESTRING", 8),
  contours = shapes(contours, "LINESTRING", 5, 300),
  index    = shapes(index, "LINESTRING", 5, 300),
  mid      = shapes(layer("road_mid"), "LINESTRING", 4),
  major    = shapes(layer("road_major"), "LINESTRING", 4),
  cycle    = shapes(cycle, "LINESTRING", 3, 60))

# ---- write one picture for each theme, JCO colours ----------------------------
svg <- function(file, col) {
  line <- function(k, colour, width, opacity)
    sprintf('<path fill="none" stroke="%s" stroke-width="%s" stroke-opacity="%s" d="%s"/>', colour, width, opacity, d[[k]])
  fill <- function(k, colour, opacity)
    sprintf('<path fill="%s" fill-opacity="%s" fill-rule="evenodd" d="%s"/>', colour, opacity, d[[k]])
  writeLines(c(
    sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d" preserveAspectRatio="xMidYMid slice" stroke-linecap="round" stroke-linejoin="round">', wide, tall, wide, tall),
    "<!-- Map data from OpenStreetMap contributors (ODbL). Heights from Terrain Tiles (AWS Open Data). -->",
    fill("sea", col$water, .5), fill("water", col$water, .6),
    line("contours", col$hill, 1.1, .75), line("index", col$hill, 2, .95),
    line("coast", col$water, 2, 1), line("river", col$water, 2.6, .9),
    line("mid", col$road, 1.3, .65), line("major", col$main, 2.4, .8),   # main roads grey
    line("cycle", col$cycle, 2.8, 1),
    "</svg>"), file, useBytes = TRUE)
  message("Wrote ", file, " (", round(file.size(file) / 1024), " KB)")
}
svg("assets/background-light.svg", list(water = pal[["blue"]], cycle = pal[["blue"]], road = pal[["grey"]], main = pal[["grey"]], hill = pal[["grey"]]))
svg("assets/background-dark.svg",  list(water = pal[["blue_light"]], cycle = pal[["blue_light"]], road = pal[["grey"]], main = pal[["grey"]], hill = pal[["grey"]]))
