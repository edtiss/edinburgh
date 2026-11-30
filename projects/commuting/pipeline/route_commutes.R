# Routed walking and cycling distances for every commute into Edinburgh, from 10 points per zone.
# Run from the repository root:  source("projects/commuting/pipeline/route_commutes.R")   (about 40 minutes)
# Writes pipeline/_work/network.rds and point_routes.rds (not in git); then run rerun_routed.R. Reads
# edinburgh_commuting, the Scotland OSM file and the output-area populations in ../powderhall without
# changing them. Points and the safer-street cycle weights follow the Powderhall model. @edtiss
suppressPackageStartupMessages({library(sf); library(igraph); library(dplyr); library(stringr)})
out <- "projects/commuting/pipeline/_work"; dir.create(out, showWarnings = FALSE, recursive = TRUE)
root <- "E:/emtis/Documents/R code/on GitHub/"
s <- readRDS(paste0(root, "edinburgh_commuting/cache/shared_for_cycle_rail.rds"))
iz <- s$iz; flows <- s$flows; la <- s$la_of_iz
K <- 10; SEED <- 2026; MAX_KM <- 10      # pairs further apart than this (zone centres) are beyond any limit
box <- c(xmin = -3.62, ymin = 55.79, xmax = -2.85, ymax = 56.06)

# ---- network: separate walking and cycling ----
kph_tab <- c(cycleway = 18, path = 12, footway = 8, pedestrian = 8, track = 12, residential = 15, living_street = 15,
             service = 14, unclassified = 15, tertiary = 14, secondary = 12, primary = 11, trunk = 8)
lane_kph <- c(track = 17, separate = 17, lane = 13, shared_lane = 11, share_busway = 12, opposite_track = 17, opposite_lane = 13)
osm_tag <- function(x, k) str_match(x, paste0('"', k, '"=>"([^"]*)"'))[, 2]
nf <- file.path(out, "network.rds")
if (file.exists(nf)) net <- readRDS(nf) else {
  wkt <- st_as_text(st_as_sfc(st_bbox(box, crs = st_crs(4326))))
  hw <- paste0("'", c(names(kph_tab), "steps", "bridleway", "primary_link", "secondary_link", "tertiary_link", "trunk_link"), "'", collapse = ",")
  x <- st_read(paste0(root, "STATS19/data/osm/geofabrik_scotland-latest.osm.pbf"), quiet = TRUE, wkt_filter = wkt,
               query = paste0("SELECT osm_id, name, highway, other_tags FROM lines WHERE highway IN (", hw, ")"))
  x$bicycle <- osm_tag(x$other_tags, "bicycle"); x$foot <- osm_tag(x$other_tags, "foot"); x$access <- osm_tag(x$other_tags, "access")
  cw <- do.call(cbind, lapply(c("cycleway", "cycleway:left", "cycleway:right", "cycleway:both"), \(k) osm_tag(x$other_tags, k)))
  x$lane <- apply(cw, 1, \(r) { v <- r[!is.na(r) & r %in% names(lane_kph)]; if (length(v)) v[which.max(lane_kph[v])] else NA_character_ })
  x <- st_cast(st_transform(x, 27700), "LINESTRING", warn = FALSE)
  saveRDS(x, nf); net <- x
}
hwb <- str_remove(net$highway, "_link$")
private <- net$access %in% c("private", "no")
walk_ok <- !(net$foot %in% "no") & !(private & !(net$foot %in% c("yes", "designated", "permissive"))) & net$highway != "trunk_link"
bike_ok <- !(net$bicycle %in% "no") & !(net$highway %in% "steps") & hwb %in% names(kph_tab)
net$kph <- unname(kph_tab[hwb])
net$kph[net$highway == "footway" & net$bicycle %in% c("yes", "designated")] <- 14
net$kph[net$highway == "path" & net$bicycle %in% c("yes", "designated")] <- 15
has <- !is.na(net$lane) & hwb %in% c("trunk", "primary", "secondary", "tertiary", "unclassified", "residential")
net$kph[has] <- pmax(net$kph[has], lane_kph[net$lane[has]])
message(sum(walk_ok), " ways for walking, ", sum(bike_ok), " for cycling")

node_xy <- function(k) { m <- str_split_fixed(k, " ", 2); cbind(as.numeric(m[, 1]), as.numeric(m[, 2])) }
make_graph <- function(ln) {
  xy <- st_coordinates(ln); way <- xy[, ncol(xy)]; key <- paste(round(xy[, 1]), round(xy[, 2]))
  same <- way[-1] == way[-length(way)]
  from <- key[-length(key)][same]; to <- key[-1][same]
  len <- sqrt(diff(xy[, 1])^2 + diff(xy[, 2])^2)[same]; w <- way[-length(way)][same]
  e <- data.frame(from, to, len, kph = ln$kph[w], highway = ln$highway[w]); e <- e[e$from != e$to & e$len > 0, ]
  g <- graph_from_data_frame(e[, 1:2], directed = FALSE)
  E(g)$len <- e$len; E(g)$time <- e$len / (e$kph / 3.6)
  comp <- components(g)
  list(g = g, e = e, main = names(V(g))[comp$membership == which.max(comp$csize)])
}
W <- make_graph(net[walk_ok, ]); B <- make_graph(net[bike_ok, ])
both <- intersect(W$main, B$main)        # trip ends must be reachable both ways

# ---- points: homes at the 10 biggest output areas, work at street junctions ----
cent <- st_coordinates(st_point_on_surface(st_geometry(iz))); rownames(cent) <- iz$IZCode
dest <- names(la)[la == "City of Edinburgh"]
pairs <- flows |> filter(d %in% dest, o %in% rownames(cent)) |>
  mutate(cen_km = sqrt((cent[o, 1] - cent[d, 1])^2 + (cent[o, 2] - cent[d, 2])^2) / 1000) |>
  filter(cen_km <= MAX_KM) |> select(o, d, cen_km)
zones <- unique(c(pairs$o, pairs$d))
half <- bind_rows(transmute(B$e, node = from, len, highway), transmute(B$e, node = to, len, highway))
nw <- half |> filter(node %in% both) |> group_by(node) |>
  summarise(w_home = sum(len[highway %in% c("residential", "living_street")]) / 2,
            w_work = sum(len[highway %in% c("residential", "living_street", "unclassified", "tertiary", "secondary", "primary", "service", "pedestrian")]) / 2,
            .groups = "drop")
nxy <- node_xy(nw$node)
iz_m <- st_transform(iz[iz$IZCode %in% zones, "IZCode"], 27700)
within_zone <- function(xy) { h <- st_intersects(st_as_sf(data.frame(x = xy[, 1], y = xy[, 2]), coords = 1:2, crs = 27700), iz_m)
  iz_m$IZCode[vapply(h, \(v) if (length(v)) v[1] else NA_integer_, 1L)] }
nw$zone <- within_zone(nxy)
nearest <- function(p, xy) which.min((xy[, 1] - p[1])^2 + (xy[, 2] - p[2])^2)
work_pts <- t(sapply(zones, \(z) {
  cand <- nw[!is.na(nw$zone) & nw$zone == z & nw$w_work > 0, ]
  if (!nrow(cand)) return(rep(nw$node[nearest(cent[z, ], nxy)], K))
  set.seed(SEED + as.integer(substr(z, 4, 9)))
  if (nrow(cand) == 1) rep(cand$node, K) else sample(cand$node, K, replace = nrow(cand) < K, prob = cand$w_work) }))
oa <- read.csv(paste0(root, "powderhall/inputs/oa2022_population.csv"))
oa$zone <- within_zone(cbind(oa$easting, oa$northing))
hn <- nw[nw$w_home > 0, ]; hxy <- node_xy(hn$node)
home_pts <- t(sapply(zones, \(z) {
  x <- oa[oa$zone %in% z & oa$population > 0, ]
  if (!nrow(x)) return(work_pts[match(z, zones), ])          # outside the population file: street junctions
  i <- rep_len(order(-x$population)[seq_len(min(K, nrow(x)))], K)
  vapply(i, \(k) hn$node[nearest(c(x$easting[k], x$northing[k]), hxy)], "") }))
rownames(home_pts) <- rownames(work_pts) <- zones
message(length(zones), " zones; ", sum(!zones %in% oa$zone), " without output area points")

set.seed(SEED); off <- sample(0:(K - 1), nrow(pairs), replace = TRUE)
q <- pairs[rep(seq_len(nrow(pairs)), each = K), ]
q$pt <- rep(seq_len(K), nrow(pairs))
q$a <- home_pts[cbind(match(q$o, zones), q$pt)]
q$b <- work_pts[cbind(match(q$d, zones), (q$pt - 1 + rep(off, each = K)) %% K + 1)]
message(nrow(pairs), " zone pairs, ", nrow(q), " point pairs")

# ---- route: walk = shortest; cycle = safety-weighted (distance of that route) and shortest ----
route_len <- function(G, weight) {
  g <- G$g
  up <- distinct(q, a, b); starts <- split(seq_len(nrow(up)), up$a)
  f <- function(idx, up, weight) {
    p <- suppressWarnings(igraph::shortest_paths(g, from = up$a[idx[1]], to = up$b[idx], weights = igraph::edge_attr(g, weight), output = "epath")$epath)
    L <- igraph::edge_attr(g, "len")
    vapply(seq_along(idx), \(i) if (length(p[[i]])) sum(L[as.integer(p[[i]])]) else if (up$a[idx[i]] == up$b[idx[i]]) 0 else Inf, 1)
  }
  environment(f) <- globalenv()
  cl <- parallel::makeCluster(8); on.exit(parallel::stopCluster(cl))
  assign("g", g, globalenv()); parallel::clusterExport(cl, "g", envir = globalenv())
  res <- parallel::parLapplyLB(cl, starts, f, up = up, weight = weight, chunk.size = 20)
  len <- numeric(nrow(up)); for (i in seq_along(starts)) len[starts[[i]]] <- res[[i]]
  len[match(paste(q$a, q$b), paste(up$a, up$b))] / 1000
}
t0 <- Sys.time()
q$walk_km <- route_len(W, "len"); message("walking done")
q$cycle_km <- route_len(B, "time"); message("cycling (safer routes) done")
q$cycle_short_km <- route_len(B, "len")
message("Routed in ", round(difftime(Sys.time(), t0, units = "mins"), 1), " minutes; no route: walk ",
        sum(!is.finite(q$walk_km)), ", cycle ", sum(!is.finite(q$cycle_km)))
q$ax <- node_xy(q$a)[, 1]; q$ay <- node_xy(q$a)[, 2]; q$bx <- node_xy(q$b)[, 1]; q$by <- node_xy(q$b)[, 2]
saveRDS(q, file.path(out, "point_routes.rds"))
