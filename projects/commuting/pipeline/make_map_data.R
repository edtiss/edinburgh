# Data for the commuting map (maps/commuting.html).
# Run from the repository root:
#   source("projects/commuting/pipeline/make_map_data.R")
# Reads the analysis repo (edtiss/edinburgh-commuting) without changing it:
# cache/shared_for_cycle_rail.rds, made by its scripts 01 and 02.
# Writes maps/commuting.json (areas and flows) and maps/commuting-areas.json (outlines).
#
# Same people as the article: 2022 Census journeys to a workplace in Edinburgh,
# scaled to 2024 for the return to the office by home council, with home workers
# and people with no fixed place of work left out.
# @edtiss
local({
  suppressPackageStartupMessages({library(dplyr); library(tidyr); library(sf)})
  src <- "E:/emtis/Documents/R code/on GitHub/edinburgh_commuting"
  s <- list2env(readRDS(file.path(src, "cache/shared_for_cycle_rail.rds")))
  environment(s$keep_share) <- s                       # it looks up nfp_share_iz

  # the ways of travelling, in the order maps/commuting.html expects
  modes <- c(drive = "Driving car or van", passenger = "Passenger in car or van",
             bus = "Bus, minibus or coach", tram = "Underground, subway or tram",
             train = "Train", walk = "On foot", cycle = "Bicycle")
  keys <- c("drive", "passenger", "bus", "train", "walk", "cycle", "other")

  uplift <- s$rto |> filter(city == "City of Edinburgh") |> select(council = LA_Name, uplift)
  flows <- s$od_long |>
    rename(o = `Origin area code`, d = `Destination area code`, method = `Method of travel`) |>
    filter(s$la_of_iz[d] %in% "City of Edinburgh",
           !method %in% c("All", "Work from home", "No code required")) |>
    mutate(council = unname(s$la_of_iz[o]), n = Count * unname(s$keep_share(o, d))) |>
    filter(!is.na(council)) |>
    left_join(uplift, by = "council") |>
    mutate(n = n * coalesce(uplift, 1),
           mode = names(modes)[match(method, modes)],
           mode = coalesce(if_else(mode == "tram", "bus", mode), "other")) |>
    group_by(o, d, mode = factor(mode, keys)) |>
    summarise(n = sum(n), .groups = "drop") |>
    pivot_wider(names_from = mode, values_from = n, values_fill = 0, names_expand = TRUE) |>
    filter(if_any(all_of(keys), ~ round(.x, 2) > 0))

  # areas: every home or workplace in the flows, with its centre point
  codes <- sort(unique(c(flows$o, flows$d)))
  shapes <- s$iz[match(codes, s$iz$IZCode), ] |> st_transform(27700)
  centre <- shapes |> st_geometry() |> st_point_on_surface() |> st_transform(4326) |> st_coordinates()
  areas <- list(name = unname(s$iz_name[codes]), council = unname(s$la_of_iz[codes]),
                lat = round(centre[, 2], 5), lon = round(centre[, 1], 5))
  stopifnot(!anyNA(areas$name), !anyNA(areas$council), !anyNA(areas$lat))

  # one row per home-work pair: home, work (positions in `areas`, from 0), then a number per mode
  m <- cbind(match(flows$o, codes) - 1, match(flows$d, codes) - 1, round(as.matrix(flows[keys]), 2))
  dimnames(m) <- NULL
  jsonlite::write_json(list(modes = keys, areas = areas, flows = as.vector(t(m))),
                       "maps/commuting.json", digits = NA, auto_unbox = FALSE)

  # outlines, simplified; small islands and slivers dropped to keep the file light
  rings <- lapply(st_geometry(st_simplify(shapes, dTolerance = 150, preserveTopology = TRUE)), function(g) {
    parts <- if (inherits(g, "MULTIPOLYGON")) unclass(g) else list(unclass(g))
    outer <- lapply(parts, function(p) st_polygon(p[1]))
    size <- vapply(outer, st_area, numeric(1))
    outer[size >= min(max(size), 2e5)]
  })
  outlines <- lapply(rings, function(polys) lapply(polys, function(p) {
    xy <- st_coordinates(st_transform(st_sfc(p, crs = 27700), 4326))
    round(unname(xy[, c(2, 1)]), 4)                     # lat, lon, as Leaflet wants them
  }))
  jsonlite::write_json(outlines, "maps/commuting-areas.json", digits = NA)

  total <- colSums(flows[keys])
  message(sprintf("Commuters into Edinburgh: %s (%s drivers); %d areas, %d pairs",
                  format(round(sum(total)), big.mark = ","), format(round(total[["drive"]]), big.mark = ","),
                  length(codes), nrow(flows)))
})
