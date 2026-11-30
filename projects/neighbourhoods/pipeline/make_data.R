# 20-minute neighbourhoods: straight-line distance from every Edinburgh postcode to the nearest of each
# service, then households that have them all, by 2022 Census output area.
# Run from the repository root:  Rscript projects/neighbourhoods/pipeline/make_data.R
# Writes maps/neighbourhoods.json (map and postcode search) and the tables in projects/neighbourhoods/data/.
# Reads local copies, not stored in this repository: OpenStreetMap Scotland extract, the Census 2022 postcode
# index, output area centres, census table MV406 and a postcode location list. @edtiss
suppressPackageStartupMessages(library(sf))
root <- "E:/emtis/Documents/R code/"
f <- list(
  pbf       = paste0(root, "on GitHub/STATS19/data/osm/geofabrik_scotland-latest.osm.pbf"),
  index     = "E:/emtis/Downloads/census_2022_index.zip",
  postcodes = paste0(root, "local only/Hangars/ukpostcodes.csv"),
  centres   = paste0(root, "local only/OD/OutputArea2022_PWC.shp"),
  mv406     = paste0(root, "on GitHub/edinburgh-housing/cache/census2022_bedrooms_by_size_oa.csv"),
  oas       = paste0(root, "on GitHub/edinburgh-housing/inputs/edinburgh_output_areas.csv"))

# 10 minutes each way is about 800 m on foot or 2.4 km by bike along streets (5 minutes: 400 m). Streets are not
# straight, so the straight-line limits, in metres, are those divided by about 1.3
LIMIT <- c(walk = 600, cycle = 1850); HANGAR <- 300
services <- data.frame(
  key   = c("food", "school", "gp", "pharmacy", "park", "transit", "post", "library", "centre", "nursery", "cafe", "pub"),
  label = c("Food shop", "Primary school", "GP surgery", "Pharmacy", "Park or green space", "Bus or tram stop",
            "Post office", "Library", "Sports or community centre", "Nursery", "Café", "Pub"))

# ---- households by postcode ----
oa_ed <- read.csv(f$oas)$OA2022
pc <- read.csv(unz(f$index, "Census_2022_Index/Postcode_To_OA.csv"))
names(pc) <- c("postcode", "oa", "households", "people")
pc <- pc[pc$oa %in% oa_ed & pc$households > 0, ]
at <- read.csv(f$postcodes)
squash <- function(x) gsub(" ", "", toupper(x))
i <- match(squash(pc$postcode), squash(at$postcode))
pc$lat <- at$latitude[i]; pc$lon <- at$longitude[i]
all_hh <- sum(pc$households)
pc <- pc[!is.na(pc$lat) & pc$lat > 55 & pc$lat < 57, ]
message(nrow(pc), " postcodes, ", sum(pc$households), " of ", all_hh, " households placed")
stopifnot(sum(pc$households) > 0.97 * all_hh)
pts <- st_transform(st_as_sf(pc, coords = c("lon", "lat"), crs = 4326), 27700)

# ---- services from OpenStreetMap (including those just outside the council area) ----
box <- st_as_text(st_as_sfc(st_bbox(c(xmin = -3.52, ymin = 55.84, xmax = -3.00, ymax = 56.04), crs = st_crs(4326))))
read_osm <- function(layer, where) st_read(f$pbf, quiet = TRUE, wkt_filter = box,
                                           query = paste("SELECT * FROM", layer, "WHERE", where))
like <- function(k, v) paste0("other_tags LIKE '%\"", k, "\"=>\"", v, "\"%'")
wanted <- c("amenity", "shop", "leisure", "railway")
p <- read_osm("points", paste(c("highway = 'bus_stop'", vapply(wanted, \(k) paste0("other_tags LIKE '%\"", k, "\"=>%'"), "")), collapse = " OR "))
a <- read_osm("multipolygons", "amenity IS NOT NULL OR shop IS NOT NULL OR leisure IS NOT NULL OR landuse IN ('recreation_ground', 'village_green')")
tag <- function(x, k) {
  m <- regmatches(x$other_tags, regexec(paste0('(^|,)"', k, '"=>"([^"]*)"'), x$other_tags))
  v <- vapply(m, \(z) if (length(z) == 3) z[3] else NA_character_, "")
  if (k %in% names(x)) ifelse(is.na(x[[k]]), v, x[[k]]) else v
}
classify <- function(x) {
  am <- tag(x, "amenity"); sh <- tag(x, "shop"); le <- tag(x, "leisure"); rw <- tag(x, "railway"); hw <- tag(x, "highway")
  lu <- tag(x, "landuse"); nm <- x$name; level <- tag(x, "isced:level")
  shut <- tag(x, "access") %in% c("private", "no")
  list(food     = sh %in% c("supermarket", "convenience", "greengrocer"),
       school   = am %in% "school" & (grepl("primary", nm, ignore.case = TRUE) | grepl("(^|[;-])1($|[;-])", level)),
       gp       = am %in% "doctors" | tag(x, "healthcare") %in% "doctor",
       pharmacy = am %in% "pharmacy" | tag(x, "healthcare") %in% "pharmacy",
       park     = !shut & (le %in% c("park", "garden", "nature_reserve", "recreation_ground") | lu %in% c("recreation_ground", "village_green")),
       transit  = hw %in% "bus_stop" | rw %in% "tram_stop",
       post     = am %in% "post_office",
       library  = am %in% "library" & !shut,
       centre   = !shut & (le %in% "sports_centre" | am %in% "community_centre"),
       nursery  = am %in% c("kindergarten", "childcare"),
       cafe     = am %in% "cafe",
       pub      = am %in% "pub")
}
p <- st_transform(p, 27700); a <- st_make_valid(st_transform(a, 27700))
cp <- classify(p); ca <- classify(a)
dist <- matrix(NA_real_, nrow(pc), nrow(services), dimnames = list(NULL, services$key))
nearest <- dist; counts <- integer(nrow(services)); places <- list()
# a point to mark each place on the map: [lat, lon, name]
marks <- function(g, name) {
  xy <- round(st_coordinates(st_transform(st_point_on_surface(g), 4326)), 5)
  unname(Map(\(a, o, n) list(a, o, n), xy[, 2], xy[, 1], ifelse(is.na(name), "", name)))
}
for (k in services$key) {
  ip <- which(cp[[k]]); ia <- which(ca[[k]])
  if (k == "park") {                       # green space of at least 0.2 ha, measured to its edge
    ia <- ia[as.numeric(st_area(st_geometry(a)[ia])) >= 2000]; ip <- integer()
  }
  # a place mapped both as a point and as a building counts once
  if (k != "transit" && length(ip) && length(ia)) ip <- ip[lengths(st_intersects(st_geometry(p)[ip], st_geometry(a)[ia])) == 0]
  g <- c(st_geometry(p)[ip], st_geometry(a)[ia])
  counts[services$key == k] <- length(g)
  near <- st_nearest_feature(pts, g)
  dist[, k] <- as.numeric(st_distance(st_geometry(pts), g[near], by_element = TRUE))
  nearest[, k] <- near - 1
  places[[k]] <- marks(g, c(p$name[ip], a$name[ia]))
  if (k == "park") {                       # points round each edge, about 50 m apart, for the map's distances and lines
    places[[k]] <- Map(function(mark, i) {
      xy <- st_coordinates(st_segmentize(st_boundary(g[i]), 50))[, 1:2, drop = FALSE]
      keep <- 1L
      for (j in seq_len(nrow(xy))) if (sum((xy[j, ] - xy[keep[length(keep)], ])^2) >= 45^2) keep <- c(keep, j)
      edge <- st_coordinates(st_transform(st_sfc(st_multipoint(xy[keep, , drop = FALSE]), crs = 27700), 4326))
      c(mark, list(round(as.vector(t(edge[, 2:1, drop = FALSE])), 5)))
    }, places[[k]], seq_along(g))
  }
  message(k, ": ", length(g), " places")
}
stopifnot(all(counts > 5), !anyNA(dist))
h <- read.csv("projects/hangars/data/hangars.csv")
h <- st_transform(st_as_sf(h[!is.na(h$spaces_filled_26), ], coords = c("lon", "lat"), crs = 4326), 27700)
near_h <- st_nearest_feature(pts, h)
hangar <- as.numeric(st_distance(st_geometry(pts), st_geometry(h)[near_h], by_element = TRUE))

# ward of each postcode (the nearest ward for any just outside the boundaries)
wards <- st_make_valid(st_transform(st_read("projects/hangars/data/wards.geojson", quiet = TRUE), 27700))
pc$ward <- st_nearest_feature(pts, wards)

# ---- share of households in flats, by output area (census table MV406) ----
raw <- readLines(f$mv406); raw <- raw[grep("^\"S00", raw)]
m <- read.csv(text = raw, header = FALSE, na.strings = "-")
stopifnot(ncol(m) == 121)                  # V2 all households, V12 all households in flats
flat <- data.frame(oa = m$V1, share = pmin(1, ifelse(is.na(m$V12), 0, m$V12) / m$V2))
pc$flat <- flat$share[match(pc$oa, flat$oa)]
stopifnot(!anyNA(pc$flat), mean(pc$flat) > 0.4, mean(pc$flat) < 0.9)

# ---- experimental low traffic neighbourhoods (a snapshot of a separate street test) ----
ltn <- read.csv("projects/neighbourhoods/data/low_traffic_postcodes.csv")
i <- match(squash(pc$postcode), squash(ltn$postcode))
stopifnot(!anyNA(i))
pc$low <- ltn$low_traffic[i] == 1
pc$area <- ifelse(is.na(ltn$area[i]), "", ltn$area[i])
ltn_names <- sort(unique(pc$area[pc$area != ""]))
# which named area: -1 not low traffic, -2 a low traffic street outside a named area
pc$ltn_at <- ifelse(!pc$low, -1, ifelse(pc$area == "", -2, match(pc$area, ltn_names) - 1))

# ---- who qualifies ----
limits <- function(mode) { l <- rep(LIMIT[[mode]], nrow(services)); l[services$key == "transit"] <- LIMIT[["walk"]]; l }
within <- lapply(c(walk = "walk", cycle = "cycle"), \(mode) sweep(dist, 2, limits(mode), "<="))
# basic needs (the main result), the wider list that adds to it, and pubs on their own; cycle hangars are separate
levels <- list(basic = services$key[1:6], wider = services$key[1:11], pubs = "pub")
runs <- expand.grid(mode = names(within), level = names(levels), stringsAsFactors = FALSE)
counted <- Map(\(l, m) pc$households * (rowSums(within[[m]][, levels[[l]], drop = FALSE]) == length(levels[[l]])), runs$level, runs$mode)
names(counted) <- paste(runs$level, c(walk = "walking", cycle = "walking_or_cycling")[runs$mode], sep = "_")

dir.create("projects/neighbourhoods/data", showWarnings = FALSE, recursive = TRUE)
out <- function(x, n) write.csv(x, file.path("projects/neighbourhoods/data", n), row.names = FALSE)
total <- sum(pc$households)
out(data.frame(level = runs$level, mode = runs$mode, households = total, counted = round(vapply(counted, sum, 1))), "summary.csv")
out(do.call(rbind, lapply(names(within), \(mode) data.frame(
  mode = mode, key = services$key, service = services$label, limit_m = limits(mode), places = counts,
  households_within = as.vector(pc$households %*% within[[mode]]), households = total))), "services.csv")
flats <- pc$households * pc$flat
out(data.frame(households_in_flats = round(sum(flats)), flats_near_hangar = round(sum(flats * (hangar <= HANGAR))),
               hangars = nrow(h), limit_m = HANGAR), "flats.csv")

# low traffic against the basic needs test, walking and walking or cycling
mix <- do.call(rbind, lapply(c("walk", "cycle"), function(m) {
  near <- rowSums(within[[m]][, levels$basic]) == length(levels$basic)
  n <- function(k) sum(pc$households[k])
  data.frame(mode = m, households = total, low_traffic = n(pc$low), both = n(near & pc$low), neighbourhood_only = n(near & !pc$low),
             low_traffic_only = n(!near & pc$low), neither = n(!near & !pc$low))
}))
out(mix, "low_traffic_summary.csv")
both <- lapply(counted[c("basic_walking", "basic_walking_or_cycling")], \(v) v * pc$low)

sum_by <- function(v) as.vector(rowsum(v, pc$oa))
codes <- sort(unique(pc$oa))
shp <- st_read(f$centres, quiet = TRUE)
xy <- st_coordinates(st_transform(shp[match(codes, shp$code), ], 4326))
areas <- data.frame(oa = codes, households = sum_by(pc$households), lapply(counted, \(v) round(sum_by(v))),
                    households_in_flats = round(sum_by(flats)), flats_near_hangar = round(sum_by(flats * (hangar <= HANGAR))),
                    low_traffic = sum_by(pc$households * pc$low),
                    both_walking = round(sum_by(both[[1]])), both_walking_or_cycling = round(sum_by(both[[2]])),
                    lat = round(xy[, 2], 5), lon = round(xy[, 1], 5))
stopifnot(!anyNA(areas$lat))
# the postcode a click on an output area opens: the one nearest the area's population centre
away <- as.numeric(st_distance(st_geometry(pts), st_geometry(shp)[match(pc$oa, shp$code)], by_element = TRUE))
by_oa <- order(pc$oa, away)
opens <- squash(pc$postcode[by_oa][!duplicated(pc$oa[by_oa])])
out(areas, "output_areas.csv")

# ---- the map's data ----
ll <- round(st_coordinates(st_transform(pts, 4326)), 5)
oa_at <- match(pc$oa, codes) - 1
cols <- c("oa", "lat", "lon", "households", names(counted), "households_in_flats", "flats_near_hangar", "postcode",
          "low_traffic", "both_walking", "both_walking_or_cycling")
areas$postcode <- opens
jsonlite::write_json(list(
  limits = list(walk = I(limits("walk")), cycle = I(limits("cycle")), hangar = HANGAR),
  services = services$label,
  levels = unname(lapply(levels, \(k) I(match(k, services$key) - 1))),
  # area: [code, lat, lon, households, walking and walking-or-cycling for each level, households in flats, flats near a hangar, postcode]
  wards = wards$Ward_Name,
  ltn = I(ltn_names),
  areas = unname(do.call(Map, c(list(f = \(...) unname(list(...))), unname(as.list(areas[cols]))))),
  places = unname(places[services$key]), hangars = marks(st_geometry(h), h$Street),
  # postcode: [lat, lon, output area, flat share %, metres to hangar, which hangar, ward,
  #            12 distances in metres, 12 nearest places]; positions count from 0
  postcodes = setNames(lapply(seq_len(nrow(pc)), \(j) c(ll[j, 2], ll[j, 1], oa_at[j], round(100 * pc$flat[j]), round(hangar[j]), near_h[j] - 1,
    pc$ward[j] - 1, unname(round(dist[j, ])), unname(nearest[j, ]), pc$ltn_at[j])), squash(pc$postcode))),
  "maps/neighbourhoods.json", auto_unbox = TRUE, digits = NA)
for (n in c("summary.csv", "flats.csv")) print(read.csv(file.path("projects/neighbourhoods/data", n)))
