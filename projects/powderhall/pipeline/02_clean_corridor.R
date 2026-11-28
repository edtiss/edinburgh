# Powderhall path, step 1b: keep only the Powderhall branch, extend it to the Chancelot/Warriston
# junction, and list a ramp for every road/path that meets it. Run after 01_extract_corridor.R.
# Reads and writes only E:/emtis/Documents/R code/powderhall

library(sf)
library(leaflet)

base <- "E:/emtis/Documents/R code/powderhall"
d    <- file.path(base, "data")

# 1. Only the old Craigentinny and Powderhall Branch (step 1 caught every old railway in the box)
rail <- st_read(file.path(d, "corridor_old_rail.geojson"), quiet = TRUE)
rail <- rail[rail$name %in% "Craigentinny and Powderhall Branch" | rail$osm_id %in% "1539868782", ]
message(nrow(rail), " ways kept in the Powderhall branch")

# 2. Extension from the end of the old line (near Powderhall/St Mark's Park) to the junction of
#    the Chancelot Path and Warriston Path. Junction read from OSM: -3.19274, 55.97027.
#    The old line ends at about -3.19120, 55.96921. It's about 150 m, drawn as a straight link:
#    edit these two points if you know the real alignment.
ext <- st_sfc(st_linestring(rbind(c(-3.19120, 55.96921), c(-3.19274, 55.97027))), crs = 4326)

# 3. Everything goes into one corridor layer, with the source labelled
corr <- rbind(
  st_sf(part = "old railway", geometry = st_geometry(rail)),
  st_sf(part = "extension to Chancelot/Warriston junction", geometry = ext)
)
st_write(corr, file.path(d, "corridor_clean.geojson"), delete_dsn = TRUE, quiet = TRUE)
line_m <- st_transform(st_union(corr), 27700)
message("Corridor length: ", round(as.numeric(st_length(line_m))), " m")

# 4. Ramps: only (a) main roads that cross the corridor (e.g. Leith Walk, over a bridge) and
#    (b) existing cycle/walk paths within 20 m. Residential streets, service roads, tracks and
#    steps are left out. Several pieces of one named road/path within 80 m become one ramp.
paths   <- st_read(file.path(d, "paths_and_roads.geojson"), quiet = TRUE)
ramp_types <- c("trunk", "primary", "secondary", "tertiary", "cycleway", "footway", "path", "pedestrian")
paths_m <- st_transform(paths[paths$highway %in% ramp_types, ], 27700)
near    <- lengths(st_is_within_distance(paths_m, line_m, dist = 20)) > 0
p       <- paths_m[near, ]
buf     <- st_sf(geometry = st_buffer(line_m, 20))
pieces  <- suppressWarnings(st_intersection(p[, c("name", "highway", "osm_id")], buf))
pieces  <- pieces[!st_is_empty(pieces), ]
ramps <- st_sf(name = ifelse(is.na(pieces$name), "", pieces$name), highway = pieces$highway,
               osm_id = pieces$osm_id, geometry = st_transform(st_centroid(st_geometry(pieces)), 4326))
ramps <- ramps[!st_is_empty(ramps), ]
# Keep only NAMED main roads and NAMED cycle/walk routes. Unnamed footways and paths are
# pavements and desire lines beside roads; the branch's own path is the corridor itself.
is_road <- ramps$highway %in% c("trunk", "primary", "secondary", "tertiary")
is_path <- ramps$highway %in% c("cycleway", "footway", "path", "pedestrian")
ramps <- ramps[ramps$name != "" & ramps$name != "Craigentinny and Powderhall Branch" & (is_road | is_path), ]
# merge near-duplicates: same name within 80 m
rm <- st_transform(ramps, 27700)
key <- ramps$name
drop <- rep(FALSE, nrow(ramps))
for (i in seq_len(nrow(ramps))) {
  if (drop[i]) next
  same <- which(key == key[i] & seq_len(nrow(ramps)) > i & !drop &
                as.numeric(st_distance(rm[i, ], rm)) < 80)
  drop[same] <- TRUE
}
ramps <- ramps[!drop, ]
ramps$cand_id <- seq_len(nrow(ramps))
ramps$keep <- "yes"
message(nrow(ramps), " ramp candidates")
xy <- st_coordinates(ramps)
write.csv(data.frame(cand_id = ramps$cand_id, name = ramps$name, highway = ramps$highway,
                     osm_id = ramps$osm_id, lon = xy[, 1], lat = xy[, 2], keep = ramps$keep),
          file.path(d, "ramps_clean.csv"), row.names = FALSE)
print(table(ramps$highway))

# 5. Map
w <- leaflet(options = leafletOptions(preferCanvas = TRUE)) |>
  # Same keyless CARTO tiles your website's maps use, added by plain URL
  addTiles(urlTemplate = "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png",
           attribution = "&copy; OpenStreetMap contributors &copy; CARTO",
           options = tileOptions(subdomains = "abcd", maxZoom = 19), group = "Streets") |>
  addTiles(urlTemplate = "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png",
           attribution = "&copy; OpenStreetMap contributors &copy; CARTO",
           options = tileOptions(subdomains = "abcd", maxZoom = 19), group = "Light") |>
  addLayersControl(baseGroups = c("Streets", "Light"), options = layersControlOptions(collapsed = FALSE)) |>
  addPolylines(data = paths, color = "#8a8a8a", weight = 2, label = ~paste(highway, name, osm_id)) |>
  addPolylines(data = corr[corr$part == "old railway", ], color = "#CD534C", weight = 5, label = "old railway") |>
  addPolylines(data = corr[corr$part != "old railway", ], color = "#EFC000", weight = 5, label = "extension") |>
  addCircleMarkers(data = ramps, radius = 5, color = "black", fillOpacity = 0.8,
                   label = ~paste0("ramp ", cand_id, ": ", name, " (", highway, ")"))
htmlwidgets::saveWidget(w, file.path(base, "check_map_clean.html"), selfcontained = TRUE)
message("Done. Open ", file.path(base, "check_map_clean.html"))
