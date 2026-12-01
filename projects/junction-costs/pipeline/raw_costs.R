# Raw DfT costs of ALL police-reported collisions in Edinburgh, 2021 to 2025, and who was
# injured, split by the other party. Run from the repository root:
#   source("projects/junction-costs/pipeline/raw_costs.R")
# Only reads the analysis repo (edtiss/stats19-edinburgh): its settings and helper functions
# (setup.R sections 2 and 3) and its processed data. Writes to projects/junction-costs/data.
# "Raw" = DfT's value for the severity the police recorded, with no adjustment.
# All values are 2025 DfT figures restated in 2027 prices (see below). @edtiss
local({
  suppressPackageStartupMessages({library(tidyverse); library(scales); library(ggsci)})
  src <- "E:/emtis/Documents/R code/on GitHub/STATS19"
  out <- file.path(getwd(), "projects/junction-costs/data")
  old <- setwd(src); on.exit(setwd(old))
  code <- readLines("setup.R", encoding = "UTF-8")
  code <- code[grep("^# 2\\. Folders", code):(grep("^# 4\\. STATS19", code) - 1)]
  eval(parse(text = code, encoding = "UTF-8"), envir = environment())
  ed <- readRDS(file_edinburgh)
  feat <- ed$feat; cas_e <- ed$cas_e; veh_e <- ed$veh_e
  # the value functions look for `feat` and the settings where they were defined
  environment(average_values) <- environment(value_collisions) <- environment()

  # Prices: DfT RAS4001 values for 2025 (per reported collision, published 24 September 2026),
  # restated in 2027 prices with the GDP deflator (HM Treasury, October 2026 Budget update,
  # calendar years: OBR forecasts of +2.9607% in 2026 and +2.1716% in 2027). These replace the
  # analysis repo's 2024 values for the website only. Motorways are valued as non built-up roads,
  # as in the analysis.
  collision_values <- tibble::tribble(
    ~severity, ~built_up,   ~value,
    "Fatal",   TRUE,       2816025,
    "Serious", TRUE,        325642,
    "Slight",  TRUE,         31641,
    "Fatal",   FALSE,      2986301,
    "Serious", FALSE,       363703,
    "Slight",  FALSE,        38882)
  price_year <- 2027
  price_uplift <- 1.029607158618887 * 1.021716351676928

  # junction and street tables: same places and shares as the analysis, re-valued
  suppressPackageStartupMessages(library(sf))
  net <- readRDS(file_network)
  all_c <- feat %>% filter(date >= recent_from, date <= recent_to, !is.na(easting), !is.na(northing)) %>%
    value_collisions() %>% left_join(net$snap %>% select(collision_index, jid, seg_any), by = "collision_index")
  at_j <- all_c$at_junction & !is.na(all_c$jid)
  sums <- function(d, id) d %>% group_by(across(all_of(id))) %>%
    summarise(n = n(), value_ksi_basis_gbp = round(sum(value)), value_raw_gbp = round(sum(value_raw)), .groups = "drop")
  revalue <- function(file, new, xy) {
    old_t <- read_csv(file.path(out, file), show_col_types = FALSE)
    new$lon <- round(xy[, 1], 6); new$lat <- round(xy[, 2], 6)
    m <- match(paste(round(old_t$lon, 6), round(old_t$lat, 6), old_t$collisions), paste(new$lon, new$lat, new$n))
    stopifnot(!anyNA(m), !anyDuplicated(m), nrow(new) == nrow(old_t))
    old_t$value_ksi_basis_gbp <- new$value_ksi_basis_gbp[m]; old_t$value_raw_gbp <- new$value_raw_gbp[m]
    if ("value_ksi_basis_per_year_gbp" %in% names(old_t)) old_t$value_ksi_basis_per_year_gbp <- round(old_t$value_ksi_basis_gbp / 5)
    write_csv(old_t, file.path(out, file))
  }
  js <- sums(all_c[at_j, ], "jid")
  jx <- net$junctions[match(js$jid, net$junctions$jid), ]
  revalue("junction_costs.csv", js, st_coordinates(st_transform(st_as_sf(st_drop_geometry(jx), coords = c("X", "Y"), crs = 27700), 4326)))
  ss <- sums(all_c[!at_j & !is.na(all_c$seg_any), ], "seg_any")
  sx <- net$segments[match(ss$seg_any, net$segments$seg_id), ]
  revalue("segment_costs.csv", ss, st_coordinates(st_transform(st_point_on_surface(st_geometry(sx)), 4326)))

  coll <- feat %>% filter(date >= recent_from, date <= recent_to) %>% value_collisions()
  vals <- collision_values %>% mutate(value = value * price_uplift) %>% rename(cas_sev = severity, w = value)

  # each collision's raw value, shared between its casualties in proportion to the DfT value of each one's injury
  sev_col <- intersect(c("casualty_severity", "severity"), names(cas_e))[1]
  cas <- cas_e %>% mutate(cas_sev = as.character(.data[[sev_col]])) %>%
    select(-any_of(c("severity", "built_up"))) %>%
    inner_join(coll %>% select(collision_index, value_raw, built_up), by = "collision_index") %>%
    mutate(cas_sev = case_when(str_detect(cas_sev, "Fatal|Kill") ~ "Fatal", str_detect(cas_sev, "Serious") ~ "Serious", TRUE ~ "Slight"),
           vehicle_reference = as.integer(vehicle_reference)) %>%
    left_join(vals, by = c("cas_sev", "built_up")) %>%
    group_by(collision_index) %>% mutate(cost = value_raw * w / sum(w)) %>% ungroup() %>%
    mutate(cas_id = row_number())

  # the other party: for pedestrians the vehicle that hit them; otherwise the other vehicles, split equally
  veh <- veh_e %>% transmute(collision_index, vehicle_reference = as.integer(vehicle_reference),
                             party = coalesce(party_of(vgrp), "Other vehicle"))
  hit_ped <- cas %>% filter(road_user == "Pedestrian") %>%
    left_join(veh, by = c("collision_index", "vehicle_reference")) %>% mutate(party = coalesce(party, "Other vehicle"))
  others <- cas %>% filter(road_user != "Pedestrian") %>%
    left_join(veh %>% rename(other_ref = vehicle_reference), by = "collision_index", relationship = "many-to-many") %>%
    filter(!is.na(party), is.na(vehicle_reference) | other_ref != vehicle_reference)
  alone <- cas %>% filter(road_user != "Pedestrian", !cas_id %in% others$cas_id) %>%
    # no other vehicle: if a pedestrian was hurt too, the pedestrian was the other party; otherwise (a solo
    # crash, or a passenger hurt on board) the cost counts against the vehicle the person was in or on
    left_join(veh, by = c("collision_index", "vehicle_reference")) %>%
    mutate(party = if_else(collision_index %in% cas$collision_index[cas$road_user == "Pedestrian"], "Pedestrian",
                           coalesce(party, "Other vehicle")))
  party <- bind_rows(hit_ped, others, alone) %>% group_by(cas_id) %>% mutate(cost = cost / n()) %>% ungroup()
  stopifnot(abs(sum(party$cost) - sum(cas$cost)) < 1)

  harm <- party %>%
    mutate(other_party = case_when(party == "Car driver" ~ "Car drivers", party == "Van/lorry driver" ~ "Van and lorry drivers",
                                   party == "Bus driver" ~ "Bus drivers", party == "Motorcyclist" ~ "Motorcyclists",
                                   party == "Cyclist" ~ "Cyclists", TRUE ~ "Others"),
           hurt = case_when(road_user == "Pedestrian" ~ "On foot", road_user == "Cyclist" ~ "On a bike",
                            road_user == "Car occupant" ~ "In a car", road_user == "Motorcyclist" ~ "On a motorbike",
                            road_user == "Bus occupant" ~ "On a bus", TRUE ~ "Others")) %>%
    group_by(other_party, hurt) %>% summarise(cost_gbp = round(sum(cost)), .groups = "drop")
  write_csv(harm, file.path(out, "cost_by_other_party_and_injured.csv"))
  # walking and cycling injury costs by financial year (April to March), to set against capital spending
  cas %>% filter(road_user %in% c("Pedestrian", "Cyclist")) %>%
    left_join(coll %>% distinct(collision_index, when = as.Date(date)), by = "collision_index") %>%
    mutate(start = as.integer(format(when, "%Y")) - (as.integer(format(when, "%m")) < 4),
           year = sprintf("%d/%02d", start, (start + 1) %% 100),
           hurt = if_else(road_user == "Pedestrian", "On foot", "On a bike")) %>%
    group_by(year, hurt) %>% summarise(cost_gbp = round(sum(cost)), months = n_distinct(format(when, "%m")), .groups = "drop") %>%
    write_csv(file.path(out, "walk_cycle_cost_by_financial_year.csv"))
  # each junction's raw cost split by who was injured (the same shares of each collision's cost)
  by_junction <- cas %>%
    inner_join(all_c[at_j, ] %>% select(collision_index, jid), by = "collision_index") %>%
    mutate(hurt = case_when(road_user == "Pedestrian" ~ "On foot", road_user == "Cyclist" ~ "On a bike",
                            road_user == "Car occupant" ~ "In a car", road_user == "Motorcyclist" ~ "On a motorbike",
                            road_user == "Bus occupant" ~ "On a bus", TRUE ~ "Others")) %>%
    group_by(jid, hurt) %>% summarise(cost_gbp = round(sum(cost)), .groups = "drop")
  jj <- net$junctions[match(by_junction$jid, net$junctions$jid), ]
  ll <- st_coordinates(st_transform(st_as_sf(st_drop_geometry(jj), coords = c("X", "Y"), crs = 27700), 4326))
  by_junction %>% mutate(lon = round(ll[, 1], 6), lat = round(ll[, 2], 6)) %>% select(lat, lon, hurt, cost_gbp) %>%
    write_csv(file.path(out, "junction_cost_by_injured.csv"))
  # every collision's raw cost by council ward and by who was injured (the ward the collision is in, or the nearest)
  wd <- st_make_valid(st_transform(st_read(file.path(out, "../../hangars/data/wards.geojson"), quiet = TRUE), 27700))
  at <- coll %>% filter(!is.na(easting), !is.na(northing)) %>% distinct(collision_index, easting, northing)
  at$ward <- wd$Ward_Name[st_nearest_feature(st_as_sf(at, coords = c("easting", "northing"), crs = 27700), wd)]
  cas %>% inner_join(at %>% select(collision_index, ward), by = "collision_index") %>%
    mutate(hurt = case_when(road_user == "Pedestrian" ~ "On foot", road_user == "Cyclist" ~ "On a bike",
                            road_user == "Car occupant" ~ "In a car", road_user == "Motorcyclist" ~ "On a motorbike",
                            road_user == "Bus occupant" ~ "On a bus", TRUE ~ "Others")) %>%
    group_by(ward, hurt) %>% summarise(cost_gbp = round(sum(cost)), collisions = n_distinct(collision_index), .groups = "drop") %>%
    write_csv(file.path(out, "cost_by_ward.csv"))
  message(sum(!coll$collision_index %in% at$collision_index), " collisions have no usable location and are left out of the ward table")
  totals <- tibble(from = format(recent_from), to = format(recent_to), collisions = nrow(coll),
                   deadly_or_serious = sum(coll$severity %in% c("Fatal", "Serious")), deaths_collisions = sum(coll$severity == "Fatal"),
                   cost_raw_gbp = round(sum(coll$value_raw)),
                   junction_collisions = sum(coll$at_junction), junction_cost_raw_gbp = round(sum(coll$value_raw[coll$at_junction])))
  write_csv(totals, file.path(out, "totals_all_collisions.csv"))
  print(as.data.frame(totals))
  print(harm %>% group_by(other_party) %>% summarise(m = sum(cost_gbp) / 1e6) %>% mutate(share = m / sum(m)) %>% arrange(desc(m)))
})
