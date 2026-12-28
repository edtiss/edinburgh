# ==============================================================================
# front_picture.R - the commuting picture on the front page (front.png and
# front-dark.png): Edinburgh's roads coloured by who commutes along them most,
# car red, bus or train blue, walking or cycling yellow, and drawn thicker where
# more people pass. No words on it.
#
# Every 2022 Census journey to work into Edinburgh (scaled to 2024 as on the map)
# goes from the centre of its home area to the centre of its work area. Car and bus
# trips take the fastest road route, the same routing as the commuting article.
# Walking and cycling trips take the Powderhall work's network of roads, paths and
# cycleways: cyclists at its cycling speeds, which favour quiet streets, paths and
# protected lanes; walkers at 5 km/h, kept off trunk roads. Each street is then
# coloured by which group passes most. Area centres and modelled routes: fine for a
# picture, not for counting.
#
# Reads the commuting analysis (edtiss/edinburgh-commuting) and the Powderhall
# folder without changing either. Routes they lack are found here and kept in
# local caches, git-ignored. Run from the repo root.
# @edtiss
# ==============================================================================
suppressPackageStartupMessages({library(sf); library(dplyr); library(ggplot2); library(igraph); library(Matrix)})
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh_commuting/cache"
local_cache <- "projects/commuting/data/front_paths.rds"   # extra routes, kept between runs (git-ignored)

# the routing network, rebuilt as the analysis does (scripts/03, road_graph)
roads <- readRDS(file.path(src, "routing_roads.rds"))
xy <- st_coordinates(roads); key <- paste(round(xy[, 1]), round(xy[, 2]))
node <- match(key, unique(key)); nodes_xy <- xy[!duplicated(key), 1:2]
same <- xy[-1, 3] == xy[-nrow(xy), 3]
edges <- tibble(from = node[-length(node)][same], to = node[-1][same], way = xy[-nrow(xy), 3][same],
                len = sqrt((xy[-1, 1] - xy[-nrow(xy), 1])^2 + (xy[-1, 2] - xy[-nrow(xy), 2])^2)[same]) |> filter(from != to)
hw <- sub("_link$", "", roads$highway)
lim <- suppressWarnings(as.numeric(sub("^[^0-9]*([0-9]+).*$", "\\1", roads$maxspeed)))
kph <- ifelse(!is.na(lim) & grepl("mph|^[0-9]+$", coalesce(roads$maxspeed, "")), lim * 1.609 * 0.85,
              unname(c(motorway = 105, trunk = 80, primary = 55, secondary = 50, tertiary = 45, unclassified = 35)[hw]))
kph[is.na(kph)] <- 40
edges$time <- edges$len / (kph[edges$way] / 3.6); edges$time[!is.finite(edges$time) | edges$time <= 0] <- 0.01
g <- graph_from_data_frame(edges[, c("from", "to")], directed = FALSE, vertices = data.frame(name = seq_len(nrow(nodes_xy))))
comp <- components(g); main_nodes <- which(comp$membership == which.max(comp$csize)); main_xy <- nodes_xy[main_nodes, ]
snap <- function(x, y) vapply(seq_along(x), function(i) main_nodes[which.min((main_xy[, 1] - x[i])^2 + (main_xy[, 2] - y[i])^2)], 0)

# journeys into Edinburgh by home and work area, as on the map (maps/commuting.json)
s <- readRDS(file.path(src, "shared_for_cycle_rail.rds"))
j <- jsonlite::fromJSON("maps/commuting.json")
f <- as.data.frame(matrix(j$flows, ncol = 2 + length(j$modes), byrow = TRUE)); names(f) <- c("o", "d", j$modes)
f <- f |> transmute(o = j$areas$name[o + 1], d = j$areas$name[d + 1], car = drive + passenger, bus = bus + train, walk, cycle)
iz_by_name <- setNames(names(s$iz_name), unname(s$iz_name))
f$o <- iz_by_name[f$o]; f$d <- iz_by_name[f$d]
f <- f |> filter(!is.na(o), !is.na(d), o != d, o %in% names(s$iz_x), d %in% names(s$iz_x))

# route pairs on a network, using stored routes where there are any; returns flow per edge for each column of `w`
route <- function(f, w, g, weights, snap, store = list(), cache_file) {
  f <- f[rowSums(f[w]) > 0, ]
  zones <- unique(c(f$o, f$d)); zn <- setNames(snap(s$iz_x[zones], s$iz_y[zones]), zones)
  f$n_o <- zn[f$o]; f$n_d <- zn[f$d]; f <- f[f$n_o != f$n_d, ]
  extra <- if (file.exists(cache_file)) readRDS(cache_file) else list()
  pairs <- distinct(f, n_o, n_d); pk <- paste(pairs$n_o, pairs$n_d)
  need <- pairs[!pk %in% c(names(store), names(extra)), ]
  if (nrow(need)) {
    message("Routing ", nrow(need), " pairs")
    for (o in unique(need$n_o)) {
      dd <- need$n_d[need$n_o == o]
      ep <- suppressWarnings(shortest_paths(g, from = o, to = dd, weights = weights, output = "epath")$epath)
      extra[paste(o, dd)] <- lapply(ep, as.integer)
    }
    saveRDS(extra, cache_file)
  }
  paths <- c(store, extra)[pk]
  P <- sparseMatrix(i = unlist(paths), j = rep(seq_along(paths), lengths(paths)), x = 1, dims = c(ecount(g), length(paths)))
  idx <- factor(match(paste(f$n_o, f$n_d), pk), levels = seq_along(pk))
  W <- sapply(w, function(m) tapply(f[[m]], idx, sum, default = 0))
  as.matrix(P %*% matrix(W, ncol = length(w), dimnames = list(NULL, w)))
}

# cars and buses: the analysis's road routes
motor <- route(f, c("car", "bus"), g, edges$time, snap, readRDS(file.path(src, "route_paths.rds")), local_cache)

# walking and cycling: the Powderhall work's network of roads, paths and cycleways, with its cycling
# speeds (quiet streets, paths and protected lanes quicker). Walkers at 5 km/h, kept off trunk roads
act <- readRDS("E:/emtis/Documents/R code/on GitHub/powderhall/cache/network_lines_v2.rds") |> st_transform(st_crs(roads))
axy <- st_coordinates(act); akey <- paste(round(axy[, 1]), round(axy[, 2]))
anode <- match(akey, unique(akey)); anodes_xy <- axy[!duplicated(akey), 1:2]
asame <- axy[-1, 3] == axy[-nrow(axy), 3]
aedges <- tibble(from = anode[-length(anode)][asame], to = anode[-1][asame], way = axy[-nrow(axy), 3][asame],
                 len = sqrt((axy[-1, 1] - axy[-nrow(axy), 1])^2 + (axy[-1, 2] - axy[-nrow(axy), 2])^2)[asame]) |> filter(from != to)
ag <- graph_from_data_frame(aedges[, c("from", "to")], directed = FALSE, vertices = data.frame(name = seq_len(nrow(anodes_xy))))
acomp <- components(ag); amain <- which(acomp$membership == which.max(acomp$csize)); amain_xy <- anodes_xy[amain, ]
asnap <- function(x, y) vapply(seq_along(x), function(i) amain[which.min((amain_xy[, 1] - x[i])^2 + (amain_xy[, 2] - y[i])^2)], 0)
cyc_time <- pmax(aedges$len, 0.1) / (act$kph[aedges$way] / 3.6)
walk_time <- pmax(aedges$len, 0.1) / (5 / 3.6); walk_time[act$highway[aedges$way] %in% c("trunk", "trunk_link")] <- Inf
walk <- route(f, "walk", ag, walk_time, asnap, cache_file = sub("\\.rds$", "_walk.rds", local_cache))
cycle <- route(f, "cycle", ag, cyc_time, asnap, cache_file = sub("\\.rds$", "_cycle.rds", local_cache))

# per OpenStreetMap way: the busiest stretch's count for each, and which way of travelling leads.
# Both networks come from OpenStreetMap, so a street is the same way in each
per_way <- function(fl, way, ids) as.data.frame(fl) |> mutate(osm_id = ids[way], .tot = rowSums(fl)) |>
  group_by(osm_id) |> slice_max(.tot, n = 1, with_ties = FALSE) |> ungroup() |> select(-.tot)
m_way <- per_way(motor, edges$way, roads$osm_id)
a_way <- per_way(cbind(active = walk[, 1] + cycle[, 1]), aedges$way, act$osm_id)
w <- full_join(m_way, a_way, by = "osm_id") |> mutate(across(c(car, bus, active), ~ coalesce(.x, 0)), tot = car + bus + active)
w$top <- c("car", "bus", "active")[max.col(as.matrix(w[, c("car", "bus", "active")]), ties.method = "first")]

lines <- rbind(act[, "osm_id"], roads[!roads$osm_id %in% act$osm_id, "osm_id"]) |> st_transform(4326)
r <- merge(lines, w, by = "osm_id", all.x = TRUE); r$tot[is.na(r$tot)] <- 0
r <- r[order(r$tot), ]
busy <- r[r$tot >= 20, ]; quiet <- r[r$tot < 20, ]

bg <- c(light = "#FFFFFF", dark = "#131313")
for (m in names(bg)) {
  p <- ggplot() +
    geom_sf(data = quiet, colour = if (m == "dark") "#24292e" else "#ececea", linewidth = 0.15) +
    geom_sf(data = busy, aes(colour = top, linewidth = tot, alpha = tot)) +
    scale_colour_manual(values = c(car = if (m == "dark") pal[["red_light"]] else pal[["red"]], bus = if (m == "dark") pal[["blue_mid"]] else pal[["blue"]], active = pal[["yellow"]]), guide = "none") +
    scale_linewidth(range = c(0.25, 2.6), trans = "sqrt", guide = "none") + scale_alpha(range = c(0.45, 1), trans = "sqrt", guide = "none") +
    coord_sf(xlim = c(-3.34, -3.06), ylim = c(55.895, 55.99), expand = FALSE) +
    theme_void() + theme(plot.background = element_rect(fill = bg[[m]], colour = NA))
  ragg::agg_png(paste0("projects/commuting/front", if (m == "dark") "-dark", ".png"), width = 900, height = 520, res = 100, background = bg[[m]])
  print(p); invisible(dev.off())
}
