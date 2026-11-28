# Pedestrians recorded as injured around the floating bus stops on Leith Street, 2021 to 2025.
# Run from the repository root:
#   source("projects/picardy/pipeline/floating_stops.R")
# Only reads the analysis repo (edtiss/stats19-edinburgh): its settings (setup.R sections 2
# and 3) and processed data. Writes projects/picardy/data/floating_stops.csv. @edtiss
local({
  suppressPackageStartupMessages({library(tidyverse); library(scales); library(ggsci); library(sf)})
  src <- "E:/emtis/Documents/R code/on GitHub/STATS19"
  out <- file.path(getwd(), "projects/picardy/data/floating_stops.csv")
  old <- setwd(src); on.exit(setwd(old))
  code <- readLines("setup.R", encoding = "UTF-8")
  code <- code[grep("^# 2[.] Folders", code):(grep("^# 4[.] STATS19", code) - 1)]
  eval(parse(text = code, encoding = "UTF-8"), envir = environment())
  ed <- readRDS(file_edinburgh)

  # southbound stops JA and JB (ATCO 6200242685 and 6200242687), positions from bustimes.org
  stops <- st_as_sf(data.frame(lon = c(-3.186727, -3.186800), lat = c(55.955678, 55.955462)),
                    coords = c("lon", "lat"), crs = 4326) |> st_transform(27700)
  col <- ed$feat |> filter(date >= as.Date("2021-01-01"), date <= as.Date("2025-12-31"), !is.na(easting))
  pts <- st_as_sf(st_drop_geometry(col), coords = c("easting", "northing"), crs = 27700)
  col$metres <- apply(units::drop_units(st_distance(pts, stops)), 1, min)

  ped <- ed$cas_e |> filter(collision_index %in% col$collision_index, road_user == "Pedestrian")
  cyc_collisions <- ed$veh_e$collision_index[ed$veh_e$vehicle_type == "Pedal cycle"]
  # pedestrians by the vehicle that hit them; unlabelled and unknown types are left out
  struck <- ped |> left_join(ed$veh_e |> select(collision_index, vehicle_reference, vehicle_type),
                             by = c("collision_index", "vehicle_reference"))
  motor <- grepl("^(Car|Taxi|Bus|Minibus|Goods|Van|Motorcycle|Electric motorcycle|Tram)", struck$vehicle_type)
  near_cp <- col$metres[col$collision_index %in% intersect(ped$collision_index, cyc_collisions)]

  tibble::tibble(
    from = 2021, to = 2025,
    cyclist_pedestrian_within_100m = sum(near_cp <= 100),
    nearest_cyclist_pedestrian_m = round(min(near_cp)),
    pedestrians_hit_by_motor_vehicles_citywide = sum(motor),
    pedestrians_hit_by_motor_vehicles_within_100m = sum(motor & struck$collision_index %in% col$collision_index[col$metres <= 100]),
    bus_passengers_estimate = 5e6   # my estimate; Lothian Buses declined to release stop figures
  ) |> write.csv(out, row.names = FALSE)
})
