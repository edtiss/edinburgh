# Makes the small tables the Powderhall page and map read, from the routing outputs.
# Run from the repository root after 03_route_with_and_without.R:
#   source("projects/powderhall/pipeline/make_site_data.R")
# Reads the outputs of the model repo (edtiss/powderhall-model) in E:/emtis/Documents/R code/on GitHub/powderhall/data
# and its inputs/shared_for_cycle_rail.rds (zone names). Writes projects/powderhall/data/.
# @edtiss
suppressPackageStartupMessages({library(sf); library(dplyr); library(tibble)})

src  <- "E:/emtis/Documents/R code/on GitHub/powderhall/data"
iz_f <- "E:/emtis/Documents/R code/on GitHub/powderhall/inputs/shared_for_cycle_rail.rds"
out  <- "projects/powderhall/data"
if (exists("PH_SRC")) src <- PH_SRC
if (exists("PH_IZ"))  iz_f <- PH_IZ
dir.create(out, showWarnings = FALSE, recursive = TRUE)
cycle_max_km <- 5.2; cyclist_max_km <- 15   # as in 03_route_with_and_without.R

od   <- read.csv(file.path(src, "od_results.csv"))
cyc  <- od |> filter(bike > 0, sl_km <= cyclist_max_km)
pool <- od |> filter(car > 0, sl_km <= cycle_max_km)

# 1. Headline numbers
now <- sum(cyc$bike[cyc$uses_path]); full <- now + sum(pool$car[pool$uses_path])
summary <- tibble(
  scenario = c("current_cyclists_only", "theoretical_full_takeup"),
  commuters_per_day = c(now, full),
  trips_per_weekday = 2 * c(now, full),
  existing_cycle_commuters_in_area = sum(cyc$bike),
  cyclable_car_commuters_in_area = sum(pool$car),
  existing_using_path = now,
  car_commuters_using_path = sum(pool$car[pool$uses_path]),
  pairs_routed = nrow(od))
write.csv(summary, file.path(out, "summary.csv"), row.names = FALSE)

# 2. How much detour people would accept
tol <- c(0, 5, 10, 25, 50, 1000)
by_detour <- tibble(detour_limit_pct = tol,
  existing_cyclists = sapply(tol, \(t) sum(cyc$bike[cyc$uses_path & cyc$detour_pct <= t])),
  car_commuters = sapply(tol, \(t) sum(pool$car[pool$uses_path & pool$detour_pct <= t])))
write.csv(by_detour, file.path(out, "by_detour.csv"), row.names = FALSE)

# 3. Where the users live (home zone), existing cyclists and cyclable car commuters
sh <- readRDS(iz_f); nm <- setNames(sh$iz$IZName, sh$iz$IZCode)
origins <- od |> filter(uses_path) |>
  mutate(cyc = ifelse(sl_km <= cyclist_max_km, bike, 0), car_pool = ifelse(sl_km <= cycle_max_km, car, 0)) |>
  group_by(zone = o) |> summarise(existing = sum(cyc), car_pool = sum(car_pool), .groups = "drop") |>
  mutate(name = nm[zone]) |> arrange(desc(existing + car_pool))
write.csv(origins, file.path(out, "origins.csv"), row.names = FALSE)

# 4. Map layers: path, ramps and the flow on approach roads (small links dropped)
fl <- st_read(file.path(src, "path_flows.geojson"), quiet = TRUE)
# keep every link a map view would show: walking routes carry few people each, so their threshold is low
fl <- fl[fl$type != "road" | fl$bike >= 3 | fl$walk >= 1 | fl$bike + fl$walk + 0.5 * (fl$car_pool + fl$car_walk) >= 5, ]
for (v in c("bike", "car_pool", "walk", "car_walk")) fl[[v]] <- round(fl[[v]], 1)
unlink(file.path(out, "flows.geojson"))
st_write(fl, file.path(out, "flows.geojson"), quiet = TRUE, layer_options = "COORDINATE_PRECISION=5")
file.copy(file.path(src, "corridor_clean.geojson"), file.path(out, "corridor.geojson"), overwrite = TRUE)
rp <- read.csv(file.path(src, "ramps_clean.csv")); rp <- rp[rp$keep == "yes", c("name", "highway", "lon", "lat")]
write.csv(rp, file.path(out, "ramps.csv"), row.names = FALSE)

# 4b. Everyone else (model step 04): all cycling and people on foot, from hand counts, today and
#     if drivers switched; the busiest stretch;
#     the counts behind them, and how many people live near each entry (model step 05)
for (f in c("path_users_all_purposes.csv", "count_comparison.csv", "entry_catchments.csv", "path_busiest_stretch.csv", "path_sections.csv"))
  if (file.exists(file.path(src, f))) file.copy(file.path(src, f), file.path(out, f), overwrite = TRUE)

# The street-count ratios compare a whole-street count with one carriageway of the model, so
# they and the cyclist range built from them are not published
cc_f <- file.path(out, "count_comparison.csv"); cc <- read.csv(cc_f, check.names = FALSE)
write.csv(cc[cc$use == "walk_ratio", ], cc_f, row.names = FALSE)
u_f <- file.path(out, "path_users_all_purposes.csv"); uu <- read.csv(u_f)
write.csv(uu[, setdiff(names(uu), c("cyclists_low", "cyclists_high"))], u_f, row.names = FALSE)

# 5. Thumbnail for the home page and the map call-out
if (requireNamespace("ggplot2", quietly = TRUE)) {
  library(ggplot2)
  fr <- fl[fl$type == "road" & fl$bike >= 10, ]
  co <- st_read(file.path(out, "corridor.geojson"), quiet = TRUE)
  th <- ggplot() +
    geom_sf(data = fr, aes(linewidth = bike), colour = "#003C67", alpha = 0.6, lineend = "butt", show.legend = FALSE) +
    geom_sf(data = co, colour = "#CD534C", linewidth = 1.6) +
    scale_linewidth(range = c(0.15, 2.2)) + theme_void() +
    theme(plot.background = element_rect(fill = "white", colour = NA))
  ggsave(file.path(out, "..", "thumbnail.png"), th, width = 6, height = 3.4, dpi = 150, bg = "white")
}

# 6. One file for the interactive map (maps/powderhall.json: copied into the built site)
rd <- function(f) jsonlite::fromJSON(file.path(out, f), simplifyVector = FALSE)
dir.create("maps", showWarnings = FALSE)
au <- read.csv(file.path(out, "path_users_all_purposes.csv"))
jsonlite::write_json(list(
  summary = as.list(summary[2, , drop = FALSE]),
  users = lapply(seq_len(nrow(au)), \(i) as.list(au[i, ])),
  corridor = rd("corridor.geojson"),
  ramps = lapply(seq_len(nrow(rp)), \(i) as.list(rp[i, ]))),
  "maps/powderhall.json", auto_unbox = TRUE, digits = NA, null = "null")
# 7. Every commute in the city, and the part of it that uses the path (model step 07), for the map.
#    Trips a weekday, both ways. Neighbouring links with the same street and numbers are joined into
#    one line; links under 10 trips in every commute and under 2 via the path are left out.
cw <- read.csv(file.path(src, "citywide_flows.csv"))
cols <- c("bike", "car_pool", "walk", "car_walk", "bike_via", "car_pool_via", "walk_via", "car_walk_via")
v <- round(2 * as.matrix(cw[cols]))
pot <- function(k) v[, k] + v[, k + 2] + 0.5 * (v[, k + 1] + v[, k + 3])
keep <- cw$type == "path" | pot(1) >= 10 | pot(5) >= 2
cw <- cw[keep, ]; v <- v[keep, ]
cw$name[is.na(cw$name)] <- ""
key <- paste(cw$type == "path", cw$name, apply(v, 1, paste, collapse = ","), sep = "|")
seg <- st_sfc(lapply(seq_len(nrow(cw)), \(i) st_linestring(rbind(c(cw$lon1[i], cw$lat1[i]), c(cw$lon2[i], cw$lat2[i])))))
lines <- unlist(lapply(split(seq_len(nrow(cw)), key), \(i) {
  g <- if (length(i) == 1) seg[i] else suppressWarnings(st_line_merge(st_combine(seg[i])))
  parts <- if (inherits(g[[1]], "MULTILINESTRING")) unclass(g[[1]]) else list(unclass(g[[1]]))
  lapply(parts, \(p) list(as.vector(t(round(p[, 1:2], 5))), as.integer(v[i[1], ]), as.integer(cw$type[i[1]] == "path"), cw$name[i[1]]))
}), recursive = FALSE, use.names = FALSE)
jsonlite::write_json(list(lines = lines, ramps = lapply(seq_len(nrow(rp)), \(i) as.list(rp[i, ]))),
                     "maps/powderhall-flows.json", auto_unbox = TRUE, digits = NA)
message("Wrote the site tables to ", out, ", maps/powderhall.json and maps/powderhall-flows.json (", length(lines), " lines)")
