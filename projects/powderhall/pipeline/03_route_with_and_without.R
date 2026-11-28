# Powderhall path, step 2: route cycle commutes with and without the new path.
# Reads : OD/cache/shared_for_cycle_rail.rds (flows, zones, return-to-office uplift: made by bypass_analysis.R)
#         powderhall/data/corridor_clean.geojson, ramps_clean.csv (made by 02_clean_corridor.R)
#         the Scotland OSM file used by bypass_analysis.R (Overpass is the fallback if it isn't there)
# Writes: ONLY to E:/emtis/Documents/R code/powderhall/data  (nothing into OD)
# Run any time from RStudio:  source("E:/emtis/Documents/R code/powderhall/03_route_with_and_without.R")
# Takes a few minutes the first time; the road network is cached in powderhall/cache.
# @edtiss

suppressPackageStartupMessages({library(sf); library(igraph); library(dplyr); library(tidyr); library(stringr); library(tibble)})

# ---- 1. Settings: every assumption is here and can be changed ---------------------------
cfg <- list(
  od_dir      = "E:/emtis/Documents/R code/OD",
  base        = "E:/emtis/Documents/R code/powderhall",
  pbf         = "E:/emtis/Documents/R code/STATS19/data/osm/geofabrik_scotland-latest.osm.pbf",
  box         = c(xmin = -3.45, ymin = 55.85, xmax = -3.00, ymax = 56.00),  # Edinburgh and neighbours
  path_kph    = 20,     # the new path: segregated, smooth, no junction delay (roads are 9-15 km/h below)
  ramp_kph    = 10,     # ramps down to the path
  ramp_snap_m = 80,     # a ramp must be within this of an existing road/path to connect to it
  cycle_max_km = 5.2,   # "cyclable" commute: straight line up to this (your handover)
  cyclist_max_km = 15,  # existing cyclists are routed up to this straight-line distance
  # Counter used to calibrate: Cycling Scotland's Leith Walk lane at the Omni Centre (the "Picardy Place" counter
  # on your site). The busiest model link within calib_radius_m of this point is compared with it.
  calib_lonlat = c(-3.1846, 55.9577), calib_radius_m = 90,
  near_km     = 12,     # only pairs with an end within this of the path are routed
  uptake      = c(current_cyclists_only = 0, theoretical_full_takeup = 1)  # share of cyclable car commuters who switch
)                                                                           # (full take-up = every one of them cycles)
if (exists("PH_CFG")) cfg <- modifyList(cfg, PH_CFG)
d_dir <- file.path(cfg$base, "data"); cache_dir <- file.path(cfg$base, "cache")
dir.create(cache_dir, showWarnings = FALSE, recursive = TRUE)

# Route "cost". People choose the path for SAFETY, not speed, so these km/h are really a safety-weighted
# effective speed: busy roads get a low number because they are stressful, not because they are slow.
# The "time" columns below are therefore safety-weighted minutes, not real journey times.
kph_tab <- c(cycleway = 18, path = 12, footway = 8, pedestrian = 8, track = 12, residential = 15,
             living_street = 15, service = 14, unclassified = 15, tertiary = 14, secondary = 12,
             primary = 11, trunk = 8)
# A road with a cycle track or lane beside it (OSM cycleway=track/lane/separate...) is much safer than the
# same road without one. Leith Walk, Picardy Place and Leith Street have them now.
lane_kph  <- c(track = 17, separate = 17, lane = 13, shared_lane = 11, share_busway = 12, opposite_track = 17, opposite_lane = 13)

# ---- 2. Road and path network -----------------------------------------------------------
osm_tag <- function(x, k) str_match(x, paste0('"', k, '"=>"([^"]*)"'))[, 2]

read_network <- function() {
  f <- file.path(cache_dir, "network_lines_v2.rds")
  if (file.exists(f)) return(readRDS(f))
  box <- st_as_text(st_as_sfc(st_bbox(cfg$box, crs = st_crs(4326))))
  hw  <- paste0("'", names(kph_tab), "'", collapse = ",")
  if (file.exists(cfg$pbf)) {
    message("Reading roads and paths from ", cfg$pbf, " (a few minutes)")
    x <- st_read(cfg$pbf, quiet = TRUE, wkt_filter = box,
                 query = paste0("SELECT osm_id, name, highway, other_tags FROM lines WHERE highway IN (", hw, ")"))
  } else {
    message("Scotland OSM file not found; using Overpass for the box instead")
    library(osmdata)
    q <- opq(bbox = unname(cfg$box[c("xmin", "ymin", "xmax", "ymax")]), timeout = 600) |>
      add_osm_feature("highway", names(kph_tab))
    o <- osmdata_sf(q)$osm_lines
    x <- data.frame(osm_id = o$osm_id, name = o$name, highway = o$highway,
                    other_tags = paste0(ifelse(!is.na(o$bicycle), paste0('"bicycle"=>"', o$bicycle, '",'), ""),
                                        ifelse("cycleway" %in% names(o) & !is.na(o[["cycleway"]]), paste0('"cycleway"=>"', o[["cycleway"]], '",'), ""),
                                        ifelse("cycleway.left" %in% names(o) & !is.na(o[["cycleway.left"]]), paste0('"cycleway:left"=>"', o[["cycleway.left"]], '",'), ""),
                                        ifelse("cycleway.right" %in% names(o) & !is.na(o[["cycleway.right"]]), paste0('"cycleway:right"=>"', o[["cycleway.right"]], '",'), "")),
                    geometry = st_geometry(o)) |> st_as_sf()
  }
  x$bicycle <- osm_tag(x$other_tags, "bicycle")
  # cycle provision beside the road, from any of the OSM cycleway keys
  cw <- do.call(cbind, lapply(c("cycleway", "cycleway:left", "cycleway:right", "cycleway:both"), \(k) osm_tag(x$other_tags, k)))
  x$lane <- apply(cw, 1, \(r) { v <- r[!is.na(r) & r %in% names(lane_kph)]; if (length(v)) v[which.max(lane_kph[v])] else NA_character_ })
  x <- x[is.na(x$bicycle) | x$bicycle != "no", ]
  x <- st_cast(st_transform(x, 27700), "LINESTRING", warn = FALSE)
  # footways that allow bikes ride faster than ones that don't
  x$kph <- unname(kph_tab[x$highway])
  x$kph[x$highway == "footway" & x$bicycle %in% c("yes", "designated")] <- 14
  x$kph[x$highway == "path"    & x$bicycle %in% c("yes", "designated")] <- 15
  has <- !is.na(x$lane) & x$highway %in% c("trunk", "primary", "secondary", "tertiary", "unclassified", "residential")
  x$kph[has] <- pmax(x$kph[has], lane_kph[x$lane[has]])
  message(sum(has), " road ways have a cycle track or lane tagged")
  x <- x[, c("osm_id", "name", "highway", "kph")]
  saveRDS(x, f); x
}
if (exists("PH_NETWORK")) net <- PH_NETWORK() else net <- read_network()
message(nrow(net), " road/path ways in the network")

# The path: corridor (old line + extension), cut into short pieces
corr <- st_read(file.path(d_dir, "corridor_clean.geojson"), quiet = TRUE) |> st_transform(27700)
corr_seg <- st_cast(st_segmentize(st_union(st_geometry(corr)), 10), "LINESTRING", warn = FALSE)
corr_lines <- st_sf(osm_id = NA_character_, name = "Powderhall path", highway = "newpath",
                    kph = cfg$path_kph, geometry = corr_seg)

# ---- 3. Graph building -----------------------------------------------------------------
# Every consecutive pair of points on a way is an edge; shared points join ways
edges_from_lines <- function(ln, tag) {
  xy <- st_coordinates(ln)
  way <- xy[, ncol(xy)]
  key <- paste(round(xy[, 1]), round(xy[, 2]))
  same <- way[-1] == way[-length(way)]
  from <- key[-length(key)][same]; to <- key[-1][same]
  len <- sqrt((xy[-1, 1] - xy[-nrow(xy), 1])^2 + (xy[-1, 2] - xy[-nrow(xy), 2])^2)[same]
  w <- way[-length(way)][same]
  tibble(from = from, to = to, len = len, kph = ln$kph[w], type = tag, name = ln$name[w], highway = ln$highway[w]) |>
    filter(from != to, len > 0)
}
base_edges <- edges_from_lines(net, "road")
corr_edges <- edges_from_lines(corr_lines, "path")

node_xy <- function(keys) { s <- str_split_fixed(keys, " ", 2); cbind(as.numeric(s[, 1]), as.numeric(s[, 2])) }

# Join gaps inside the corridor (some old-line pieces don't quite meet)
corr_nodes <- unique(c(corr_edges$from, corr_edges$to))
repeat {
  gc <- graph_from_data_frame(corr_edges[, c("from", "to")], directed = FALSE, vertices = data.frame(name = corr_nodes))
  comp <- components(gc)$membership
  if (max(comp) == 1) break
  xy <- node_xy(corr_nodes)
  main <- which(comp == 1); other <- which(comp != 1)
  dd <- sqrt(outer(xy[main, 1], xy[other, 1], "-")^2 + outer(xy[main, 2], xy[other, 2], "-")^2)
  k <- which(dd == min(dd), arr.ind = TRUE)[1, ]
  if (min(dd) > 100) { warning("Gap of ", round(min(dd)), " m left in the corridor"); break }
  corr_edges <- bind_rows(corr_edges, tibble(from = corr_nodes[main[k[1]]], to = corr_nodes[other[k[2]]], len = min(dd),
                          kph = cfg$path_kph, type = "path", name = "gap join", highway = "newpath"))
  message("Joined a ", round(min(dd)), " m gap in the corridor")
}

# Ramps: connect each ramp point to the nearest corridor node and the nearest road/path node
all_base_nodes <- unique(c(base_edges$from, base_edges$to))
bxy <- node_xy(all_base_nodes); cxy <- node_xy(corr_nodes)
nearest <- function(p, xy) { dd <- sqrt((xy[, 1] - p[1])^2 + (xy[, 2] - p[2])^2); i <- which.min(dd); c(i = i, d = dd[i]) }
ramps <- read.csv(file.path(d_dir, "ramps_clean.csv"))
ramps <- ramps[ramps$keep == "yes", ]
rp <- st_coordinates(st_transform(st_as_sf(ramps, coords = c("lon", "lat"), crs = 4326), 27700))
ramp_edges <- list()
for (i in seq_len(nrow(ramps))) {
  nb <- nearest(rp[i, ], bxy); nc <- nearest(rp[i, ], cxy)
  ok <- nb["d"] <= cfg$ramp_snap_m
  message(sprintf("Ramp %-26s road/path node %3.0f m, path %3.0f m %s", ramps$name[i], nb["d"], nc["d"], if (ok) "" else " NOT CONNECTED"))
  if (ok) ramp_edges[[length(ramp_edges) + 1]] <- tibble(from = all_base_nodes[nb["i"]], to = corr_nodes[nc["i"]],
                   len = nb["d"] + nc["d"] + 1, kph = cfg$ramp_kph, type = "ramp", name = ramps$name[i], highway = "ramp")
}
# the two ends of the path also connect to the nearest road/path, if close
for (end in list(corr_nodes[which.min(cxy[, 1])], corr_nodes[which.max(cxy[, 1])])) {
  p <- node_xy(end)[1, ]; nb <- nearest(p, bxy)
  if (nb["d"] <= cfg$ramp_snap_m) ramp_edges[[length(ramp_edges) + 1]] <- tibble(from = all_base_nodes[nb["i"]], to = end,
        len = nb["d"] + 1, kph = cfg$ramp_kph, type = "ramp", name = "path end", highway = "ramp")
}
ramp_edges <- bind_rows(ramp_edges)

make_graph <- function(edges) {
  nodes <- unique(c(edges$from, edges$to))
  g <- graph_from_data_frame(edges[, c("from", "to")], directed = FALSE, vertices = data.frame(name = nodes))
  E(g)$len <- edges$len; E(g)$time <- edges$len / (edges$kph / 3.6) / 60   # minutes
  E(g)$type <- edges$type; E(g)$ename <- edges$name
  g
}
g0 <- make_graph(base_edges)
g1 <- make_graph(bind_rows(base_edges, corr_edges, ramp_edges))
message("Network: ", vcount(g0), " junctions; with the path: ", vcount(g1), " (", ecount(g1) - ecount(g0), " new links)")

# ---- 4. Zones and flows ----------------------------------------------------------------
sh <- readRDS(file.path(cfg$od_dir, "cache", "shared_for_cycle_rail.rds"))
iz <- sh$iz; flows <- sh$flows; la <- sh$la_of_iz; rto <- sh$rto
cent <- st_coordinates(st_point_on_surface(st_geometry(iz)))
rownames(cent) <- iz$IZCode
box_m <- st_bbox(st_transform(st_as_sfc(st_bbox(cfg$box, crs = st_crs(4326))), 27700))
in_box <- cent[, 1] >= box_m["xmin"] & cent[, 1] <= box_m["xmax"] & cent[, 2] >= box_m["ymin"] & cent[, 2] <= box_m["ymax"]
zones <- names(which(in_box))

# Snap each zone centre to the nearest junction in the biggest connected part of the network
comp0 <- components(g0); main0 <- names(V(g0))[comp0$membership == which.max(comp0$csize)]
mxy <- node_xy(main0)
snap_node <- character(length(zones)); names(snap_node) <- zones
for (z in zones) { n <- nearest(cent[z, ], mxy); snap_node[z] <- if (n["d"] <= 1500) main0[n["i"]] else NA }
message(sum(!is.na(snap_node)), " zones snapped to the network")

corr_xy <- st_coordinates(corr_seg)[, 1:2]
dist_to_path_km <- sapply(zones, function(z) min(sqrt((corr_xy[, 1] - cent[z, 1])^2 + (corr_xy[, 2] - cent[z, 2])^2)) / 1000)

# Uplift to 2024 by home council (return to office), as in your handover
uplift_for <- function(o, d) {
  r <- rto[rto$city == "City of Edinburgh", ]
  u <- r$uplift[match(la[o], r$LA_Name)]
  ifelse(la[d] == "City of Edinburgh" & !is.na(u), u, 1)
}

od <- flows |>
  filter(o %in% zones, d %in% zones, o != d, `Bicycle` > 0 | `Driving car or van` > 0) |>
  transmute(o, d, bike_2022 = Bicycle, car_2022 = `Driving car or van`) |>
  mutate(sl_km = sqrt((cent[o, 1] - cent[d, 1])^2 + (cent[o, 2] - cent[d, 2])^2) / 1000,
         uplift = uplift_for(o, d), bike = bike_2022 * uplift, car = car_2022 * uplift,
         near_km = pmin(dist_to_path_km[o], dist_to_path_km[d])) |>
  filter(near_km <= cfg$near_km,
         (bike > 0 & sl_km <= cfg$cyclist_max_km) | (car > 0 & sl_km <= cfg$cycle_max_km)) |>
  mutate(n_o = snap_node[o], n_d = snap_node[d]) |>
  filter(!is.na(n_o), !is.na(n_d), n_o != n_d)
message(nrow(od), " zone pairs to route (", round(sum(od$bike)), " existing cyclists, ",
        round(sum(od$car[od$sl_km <= cfg$cycle_max_km])), " cyclable car commuters)")

# ---- 5. Route every pair twice ---------------------------------------------------------
res <- vector("list", nrow(od)); edge_use <- list()
origins <- unique(od$n_o); pb <- txtProgressBar(max = length(origins), style = 3)
# Pull the edge attributes out ONCE: E(g)$x copies the whole vector every time it is called,
# which made the loop below very slow.
base_flow <- numeric(ecount(g0))   # existing cyclists on every link of today's network (for the counter check)
t0 <- E(g0)$time; l0 <- E(g0)$len; t1 <- E(g1)$time; l1 <- E(g1)$len; is_path1 <- E(g1)$type == "path"
for (i in seq_along(origins)) {
  setTxtProgressBar(pb, i)
  idx <- which(od$n_o == origins[i]); dd <- od[idx, ]
  p0 <- suppressWarnings(shortest_paths(g0, from = origins[i], to = dd$n_d, weights = t0, output = "epath")$epath)
  p1 <- suppressWarnings(shortest_paths(g1, from = origins[i], to = dd$n_d, weights = t1, output = "epath")$epath)
  for (k in seq_along(idx)) {
    e0 <- as.integer(p0[[k]]); e1 <- as.integer(p1[[k]])
    if (dd$bike[k] > 0 && dd$sl_km[k] <= cfg$cyclist_max_km) base_flow[e0] <- base_flow[e0] + dd$bike[k]
    uses <- length(e1) > 0 && any(is_path1[e1])
    res[[idx[k]]] <- tibble(time_base = sum(t0[e0]), len_base = sum(l0[e0]) / 1000,
                            time_with = sum(t1[e1]), len_with = sum(l1[e1]) / 1000,
                            uses_path = uses)
    if (uses) edge_use[[length(edge_use) + 1]] <- tibble(edge = e1, row = idx[k])
  }
}
close(pb)
od <- bind_cols(od, bind_rows(res)) |>
  mutate(saved_min = time_base - time_with, detour_pct = 100 * (len_with / len_base - 1))

# ---- 5b. Counter check: how many cyclists does the census model put at the Leith Walk counter? ----
# Edges are two-way, so this is commuters a day in both directions combined. A weekday counter sees each of
# them twice (there and back), so the modelled counter reading is 2 x the busiest link at the counter.
ep0  <- ends(g0, E(g0), names = TRUE)
a0 <- node_xy(ep0[, 1]); b0 <- node_xy(ep0[, 2]); mid <- (a0 + b0) / 2
mid_ll <- st_coordinates(st_transform(st_as_sf(data.frame(x = mid[, 1], y = mid[, 2]), coords = c("x", "y"), crs = 27700), 4326))
# Save the flow on every link of today's network, so the counter check can be redone in 04 without re-routing
write.csv(data.frame(lon = round(mid_ll[, 1], 6), lat = round(mid_ll[, 2], 6), name = E(g0)$ename, flow = round(base_flow, 2))[base_flow > 0, ],
          file.path(d_dir, "base_flow_links.csv"), row.names = FALSE)
cxy0 <- st_coordinates(st_transform(st_sfc(st_point(cfg$calib_lonlat), crs = 4326), 27700))[1, 1:2]
# Any link near the counter counts, whatever it is called: the new Leith Walk lane may be mapped as an unnamed cycleway
cal_edges <- which(sqrt((mid[, 1] - cxy0[1])^2 + (mid[, 2] - cxy0[2])^2) <= cfg$calib_radius_m)
cal <- tibble(counter = "Leith Walk at Picardy Place", links = length(cal_edges),
              busiest_link_commuters = if (length(cal_edges)) max(base_flow[cal_edges]) else NA_real_,
              modelled_counter_reading = 2 * busiest_link_commuters)
print(cal)
write.csv(cal, file.path(d_dir, "calibration_model.csv"), row.names = FALSE)

# ---- 6. Results ------------------------------------------------------------------------
cyc  <- od |> filter(bike > 0, sl_km <= cfg$cyclist_max_km)
pool <- od |> filter(car > 0, sl_km <= cfg$cycle_max_km)
tol  <- c(0, 10, 25, 50, 1000)
summ <- bind_rows(
  tibble(group = "Existing cyclists (2024 estimate)", detour_limit_pct = tol,
         trips_on_path_per_day = sapply(tol, \(t) sum(cyc$bike[cyc$uses_path & cyc$detour_pct <= t]))),
  tibble(group = "Cyclable car commuters whose best route uses the path", detour_limit_pct = tol,
         trips_on_path_per_day = sapply(tol, \(t) sum(pool$car[pool$uses_path & pool$detour_pct <= t])))
)
# Journeys are one-way commutes: a worker making a return trip makes 2 trips a day, shown separately
scen <- tibble(scenario = names(cfg$uptake), uptake = cfg$uptake) |>
  mutate(existing_cyclist_commuters = sum(cyc$bike[cyc$uses_path]),
         new_cyclist_commuters = uptake * sum(pool$car[pool$uses_path]),
         total_commuters_on_path = existing_cyclist_commuters + new_cyclist_commuters,
         total_trips_per_weekday = 2 * total_commuters_on_path)
print(summ); print(scen)
write.csv(od, file.path(d_dir, "od_results.csv"), row.names = FALSE)
write.csv(summ, file.path(d_dir, "path_summary_by_detour.csv"), row.names = FALSE)
write.csv(scen, file.path(d_dir, "path_summary_scenarios.csv"), row.names = FALSE)

# Flow on every link of the with-path routes, for the map
eu <- bind_rows(edge_use) |>
  mutate(bike = od$bike[row], car = od$car[row] * (od$sl_km[row] <= cfg$cycle_max_km)) |>
  group_by(edge) |> summarise(bike = sum(bike), car_pool = sum(car), .groups = "drop")
ep <- ends(g1, E(g1)[eu$edge], names = TRUE)
a <- node_xy(ep[, 1]); b <- node_xy(ep[, 2])
links <- st_sf(type = E(g1)$type[eu$edge], name = E(g1)$ename[eu$edge], bike = round(eu$bike, 1), car_pool = round(eu$car_pool, 1),
               geometry = st_sfc(lapply(seq_len(nrow(a)), \(i) st_linestring(rbind(a[i, ], b[i, ]))), crs = 27700)) |> st_transform(4326)
st_write(links, file.path(d_dir, "path_flows.geojson"), delete_dsn = TRUE, quiet = TRUE)
message("Done. Results are in ", d_dir)
