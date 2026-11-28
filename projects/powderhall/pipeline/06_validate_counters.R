# Compare the model's existing-cyclist flows with Cycling Scotland counters elsewhere in Edinburgh.
# Reads : projects/powderhall/data/counters_daily.csv     (05_pull_counters.R)
#         base_flow_links.csv                              (03_route_with_and_without.R: model flow on every link)
# Writes: projects/powderhall/data/validation.csv
# Same rule as the Leith Walk check: the modelled reading is 2 x the busiest link within `radius_m` of the counter
# (each commuter passes a counter once each way), then the Leith Walk factor is applied unchanged.
suppressMessages({library(dplyr); library(readr); library(sf)})
args <- commandArgs(trailingOnly = TRUE)
flow_file <- if (length(args)) args[1] else "projects/powderhall/data/base_flow_links.csv"
radius_m <- 90
cd <- read_csv("projects/powderhall/data/counters_daily.csv", show_col_types = FALSE) |>
  filter(count > 0, as.integer(format(date, "%u")) <= 5)

# Counter groups: a path counter that records each side separately is added up.
grp <- tribble(
  ~siteID,    ~counter,                          ~kind,
  "EDH0280",  "Leith Walk (Picardy Place)",      "calibration",
  "EDH50248", "Roseburn Path (Roseburn Terrace)", "test",
  "EDH50250", "Roseburn Path (Roseburn Terrace)", "test",
  "EDH0266",  "Lower Granton Road",              "test",
  "EDH0281",  "The Pillars",                     "test")
site <- cd |> inner_join(grp, by = "siteID")
# daily total per counter, then the mean weekday (only days when every part of the counter reported)
parts <- site |> distinct(counter, siteID) |> count(counter, name = "np")
daily <- site |> group_by(counter, kind, date) |> summarise(n = n(), count = sum(count), .groups = "drop") |>
  left_join(parts, by = "counter") |> filter(n == np)
obs <- daily |> group_by(counter, kind) |>
  summarise(weekdays = n(), counted = mean(count), first = min(date), last = max(date), .groups = "drop")
loc <- site |> group_by(counter) |> summarise(lon = mean(lon), lat = mean(lat), .groups = "drop")
obs <- left_join(obs, loc, by = "counter")
# Leith Walk: use the same point as the calibration in 03 (the lane, not the feed's junction coordinates)
obs$lon[obs$kind == "calibration"] <- -3.1846; obs$lat[obs$kind == "calibration"] <- 55.9577

fl <- read_csv(flow_file, show_col_types = FALSE)
flp <- st_coordinates(st_transform(st_as_sf(fl, coords = c("lon", "lat"), crs = 4326), 27700))
cp  <- st_coordinates(st_transform(st_as_sf(obs, coords = c("lon", "lat"), crs = 4326), 27700))
obs$modelled <- vapply(seq_len(nrow(obs)), function(i) {
  k <- which(sqrt((flp[, 1] - cp[i, 1])^2 + (flp[, 2] - cp[i, 2])^2) <= radius_m)
  if (length(k)) 2 * max(fl$flow[k]) else NA_real_
}, numeric(1))
obs$busiest_link <- vapply(seq_len(nrow(obs)), function(i) {
  k <- which(sqrt((flp[, 1] - cp[i, 1])^2 + (flp[, 2] - cp[i, 2])^2) <= radius_m)
  if (length(k)) fl$name[k][which.max(fl$flow[k])] else NA_character_
}, character(1))
factor_lw <- obs$counted[obs$kind == "calibration"] / obs$modelled[obs$kind == "calibration"]
obs <- obs |> mutate(factor_used = factor_lw, modelled_cal = modelled * factor_used,
                     ratio = modelled_cal / counted, radius_m = radius_m) |>
  arrange(desc(counted))
print(obs |> select(counter, counted, modelled, modelled_cal, ratio, busiest_link), width = 200)
write_csv(obs |> mutate(across(where(is.numeric), ~ round(.x, 3))), "projects/powderhall/data/validation.csv")
