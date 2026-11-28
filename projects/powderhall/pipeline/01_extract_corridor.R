# Powderhall path, step 1 (v3): find the old railway corridor and nearby paths/roads.
# Your UK .pbf returned only 39 ways for a central-Edinburgh box, so GDAL's reader is not
# coping with the 2 GB file. This version asks OpenStreetMap's Overpass service for just the
# small box instead. Only the box coordinates are sent. Needs internet.
# Works from any working directory. Writes ONLY to E:/emtis/Documents/R code/powderhall
#
# install.packages(c("osmdata", "sf", "leaflet", "htmlwidgets"))   # if you don't have them

library(osmdata)
library(sf)
library(leaflet)

od_dir  <- "E:/emtis/Documents/R code/OD"
out_dir <- file.path(dirname(od_dir), "powderhall", "data")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Box: Meadowbank/Marionville Rd in the east to Warriston Path in the west
bb <- c(-3.205, 55.950, -3.135, 55.975)   # xmin, ymin, xmax, ymax
get_lines <- function(key, values = NULL) {
  q <- opq(bbox = bb, timeout = 120)
  q <- if (is.null(values)) add_osm_feature(q, key = key) else add_osm_feature(q, key = key, value = values)
  res <- tryCatch(osmdata_sf(q)$osm_lines, error = function(e) NULL)
  if (is.null(res)) st_sf(osm_id = character(), geometry = st_sfc(crs = 4326)) else res
}
keep <- function(x, cols) {
  for (c in cols) if (!c %in% names(x)) x[[c]] <- NA_character_
  x[, c("osm_id", cols)]
}

# 1. Old railway: anything tagged abandoned/disused/dismantled/razed, in either tagging style
r1 <- get_lines("railway", c("abandoned", "disused", "dismantled", "razed"))
r2 <- get_lines("abandoned:railway")
r3 <- get_lines("disused:railway")
cols_r <- c("name", "railway", "bridge", "tunnel")
rail <- do.call(rbind, lapply(list(r1, r2, r3), keep, cols = cols_r))
rail <- rail[!duplicated(rail$osm_id), ]
message(nrow(rail), " old-railway ways found")

# 2. All railway of any kind, so we can see how the corridor is mapped
r_all <- keep(get_lines("railway"), c("name", "railway", "service", "bridge"))
message("railway values in the box:"); print(table(r_all$railway, useNA = "ifany"))
st_write(r_all, file.path(out_dir, "all_railway_ways.geojson"), delete_dsn = TRUE, quiet = TRUE)

# 3. Paths, cycleways, footways and roads the corridor could connect to
hw <- c("cycleway", "footway", "path", "pedestrian", "track", "steps", "residential", "service",
        "living_street", "tertiary", "unclassified", "secondary", "primary", "trunk")
paths <- keep(get_lines("highway", hw), c("name", "highway", "bridge", "tunnel", "layer"))
message(nrow(paths), " paths and roads in the box")
named <- paths[grepl("warriston|chancelot|st mark|lochend|restalrig|water of leith", paths$name, ignore.case = TRUE), ]
st_write(paths, file.path(out_dir, "paths_and_roads.geojson"), delete_dsn = TRUE, quiet = TRUE)
st_write(named, file.path(out_dir, "named_paths.geojson"),     delete_dsn = TRUE, quiet = TRUE)

# 4. If the old line is mapped, find ramp candidates (existing paths/roads within 30 m of it).
#    You asked for ramps from ALL intersecting roads and paths, so every candidate defaults to keep = "yes".
cand_pts <- NULL
if (nrow(rail) > 0) {
  st_write(rail, file.path(out_dir, "corridor_old_rail.geojson"), delete_dsn = TRUE, quiet = TRUE)
  m <- 27700
  rail_m  <- st_transform(rail, m)
  paths_m <- st_transform(paths, m)
  line_u  <- st_union(rail_m)
  near <- lengths(st_is_within_distance(paths_m, line_u, dist = 30)) > 0
  pieces <- st_intersection(st_geometry(paths_m[near, ]), st_buffer(line_u, 30))
  pieces <- pieces[!st_is_empty(pieces)]
  cand_pts <- st_sf(cand_id = seq_along(pieces), geometry = st_transform(st_centroid(pieces), 4326))
  message(nrow(cand_pts), " ramp candidates")
  xy <- st_coordinates(cand_pts)
  write.csv(data.frame(cand_id = cand_pts$cand_id, lon = xy[, 1], lat = xy[, 2], keep = "yes"),
            file.path(out_dir, "ramps_chosen.csv"), row.names = FALSE)
} else {
  message("No old railway is tagged in OSM here. Open check_map.html: the black lines show every railway of any kind; ",
          "the old line may be mapped as a path/cycleway/footway instead.")
}

# 5. Check map
w <- leaflet() |> addProviderTiles("CartoDB.Positron") |>
  addPolylines(data = paths, color = "grey60", weight = 1.5, label = ~paste(highway, name)) |>
  addPolylines(data = named, color = "#0073C2", weight = 3, label = ~name) |>
  addPolylines(data = r_all, color = "black", weight = 2, label = ~paste("railway:", railway, name))
if (nrow(rail) > 0) w <- addPolylines(w, data = rail, color = "#CD534C", weight = 5, label = ~paste("old rail", name, bridge))
if (!is.null(cand_pts)) w <- addCircleMarkers(w, data = cand_pts, radius = 5, color = "black", fillOpacity = 0.8,
                                              label = ~paste("ramp candidate", cand_id))
htmlwidgets::saveWidget(w, file.path(dirname(out_dir), "check_map.html"), selfcontained = TRUE)
message("Done. Open ", file.path(dirname(out_dir), "check_map.html"))
