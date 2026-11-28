# Raw DfT costs of ALL police-reported collisions in Edinburgh, 2021 to 2025, and who was
# injured, split by the other party. Run from the repository root:
#   source("projects/junction-costs/pipeline/raw_costs.R")
# Only reads the analysis repo (edtiss/stats19-edinburgh): its settings and helper functions
# (setup.R sections 2 and 3) and its processed data. Writes to projects/junction-costs/data.
# "Raw" = DfT's value for the severity the police recorded, with no adjustment. @edtiss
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
    mutate(party = if_else(collision_index %in% cas$collision_index[cas$road_user == "Pedestrian"], "Pedestrian", "No other party"))
  party <- bind_rows(hit_ped, others, alone) %>% group_by(cas_id) %>% mutate(cost = cost / n()) %>% ungroup()
  stopifnot(abs(sum(party$cost) - sum(cas$cost)) < 1)

  harm <- party %>%
    mutate(other_party = case_when(party == "Car driver" ~ "Car drivers", party == "Van/lorry driver" ~ "Van and lorry drivers",
                                   party == "Bus driver" ~ "Bus drivers", party == "Motorcyclist" ~ "Motorcyclists",
                                   party == "Cyclist" ~ "Cyclists", party == "No other party" ~ "No one else", TRUE ~ "Others"),
           hurt = case_when(road_user == "Pedestrian" ~ "On foot", road_user == "Cyclist" ~ "On a bike",
                            road_user == "Car occupant" ~ "In a car", road_user == "Motorcyclist" ~ "On a motorbike", TRUE ~ "Others")) %>%
    group_by(other_party, hurt) %>% summarise(cost_gbp = round(sum(cost)), .groups = "drop")
  write_csv(harm, file.path(out, "cost_by_other_party_and_injured.csv"))
  totals <- tibble(from = format(recent_from), to = format(recent_to), collisions = nrow(coll),
                   deadly_or_serious = sum(coll$severity %in% c("Fatal", "Serious")), deaths_collisions = sum(coll$severity == "Fatal"),
                   cost_raw_gbp = round(sum(coll$value_raw)),
                   junction_collisions = sum(coll$at_junction), junction_cost_raw_gbp = round(sum(coll$value_raw[coll$at_junction])))
  write_csv(totals, file.path(out, "totals_all_collisions.csv"))
  print(as.data.frame(totals))
  print(harm %>% group_by(other_party) %>% summarise(m = sum(cost_gbp) / 1e6) %>% mutate(share = m / sum(m)) %>% arrange(desc(m)))
})
