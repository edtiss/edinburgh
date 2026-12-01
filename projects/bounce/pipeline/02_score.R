# 02_score.R - speed and phone corrections, ratings, summaries
# Needs data/segments_raw.rds from 01_ingest.R
suppressMessages({library(dplyr); library(tidyr); library(tibble)})
here <- "E:/emtis/Documents/R code/on GitHub/bounce/analysis"
osm_file <- "E:/emtis/Documents/R code/on GitHub/ltn/cache/osm.rds"
s <- readRDS(file.path(here, "data/segments_raw.rds"))
REF_KMH <- 20

# ---- 1. Speed: how much does roughness rise with speed at the same spot? -----------------
# Compared on the same 60 m cell ridden at different speeds on different rides.
s$cell <- paste(round((s$x0 + s$x1) / 60), round((s$y0 + s$y1) / 60))
c2 <- s |> group_by(cell) |> filter(n_distinct(ride) >= 2) |> ungroup()
fit <- lm(log(rms) ~ log(kmh) + factor(cell), data = c2)
b_speed <- unname(coef(fit)["log(kmh)"])
b_ci <- unname(confint(fit)["log(kmh)", ])
s$at20 <- s$rms * (REF_KMH / s$kmh)^b_speed

# ---- 2. Bumpiness score: roughness at the reference speed (the phone sat in the same place every ride) ----
s$index <- s$at20                       # m/s^2 at 20 km/h


# ---- 4. Labels -------------------------------------------------------------------------
s <- s |> mutate(road = coalesce(name, case_when(highway == "cycleway" ~ "Unnamed cycle path", highway %in% c("footway", "path", "pedestrian") ~ "Unnamed path",
                                                  is.na(highway) ~ "Off the mapped network", TRUE ~ "Unnamed road")),
                 type = case_when(highway == "cycleway" ~ "Cycle path", highway %in% c("footway", "path", "pedestrian", "track") ~ "Cycle path",
                                  highway %in% c("residential", "living_street", "service", "unclassified") ~ "Quiet street",
                                  highway %in% c("tertiary", "secondary", "primary", "trunk") ~ "Main road", TRUE ~ NA_character_),
                 surface2 = case_when(surface %in% c("asphalt") ~ "Asphalt", surface %in% c("paved") ~ "Paved (type not recorded)",
                                      surface %in% c("paving_stones", "concrete", "sett") ~ "Slabs, concrete and setts", is.na(surface) ~ "Not recorded", TRUE ~ "Other"))

# Part of a path is often unnamed in OpenStreetMap. Within a ride, an unnamed stretch takes the name of the named path
# stretch it runs into, as long as nothing differently named lies between them on that ride.
path_types <- c("cycleway", "path", "footway", "pedestrian", "track")
s <- s |> arrange(ride, chain0)
fill_name <- function(d) {
  ok <- which(!is.na(d$name) & d$highway %in% path_types)
  for (i in which(is.na(d$name) & (is.na(d$highway) | d$highway %in% path_types))) {
    if (!length(ok)) break
    j <- ok[which.min(abs(d$chain0[ok] - d$chain0[i]))]
    between <- if (j > i) (i + 1):j else j:(i - 1)   # nothing differently named may lie between
    if (all(is.na(d$name[between]) | d$name[between] == d$name[j])) d$name[i] <- d$name[j]
  }
  d
}
s <- s |> group_by(ride) |> group_modify(~ fill_name(.x)) |> ungroup() |> mutate(road = ifelse(is.na(road) | grepl("^Unnamed|^Off the", road), coalesce(name, road), road))
# Unnamed paths: say which named street they run beside (nearest named OpenStreetMap way within 40 m)
named <- readRDS(osm_file)$ways |> filter(!is.na(name), highway %in% c("motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street", "service", "cycleway", "footway", "path", "pedestrian")) |>
  select(name) |> sf::st_transform(27700)
mid <- sf::st_as_sf(tibble(x = (s$x0 + s$x1) / 2, y = (s$y0 + s$y1) / 2), coords = c("x", "y"), crs = 27700)
nn <- sf::st_nearest_feature(mid, named)
nd <- as.numeric(sf::st_distance(mid, named[nn, ], by_element = TRUE))
beside <- ifelse(nd <= 40, named$name[nn], NA)
s <- s |> mutate(road = ifelse(is.na(name) & !is.na(beside), paste(ifelse(is.na(highway) | highway %in% c("cycleway"), "Cycle path beside", "Path beside"), beside), road),
                 name = ifelse(is.na(name) & !is.na(beside), road, name))
# Leith Walk rides were on the cycle lanes, not the carriageway (OpenStreetMap puts the road's name on them)
s <- s |> mutate(lw = grepl("^lw", ride),
                 road = ifelse(lw, ifelse(grepl("^lw road", ride), "Leith Walk carriageway", ifelse(grepl("^lw elm", ride), "Elm Row cycle lane (northbound)", ifelse(grepl("^lw n", ride), "Leith Walk cycle lane (northbound)", ifelse(grepl("^lw s", ride), "Leith Walk cycle lane (southbound)", "Leith Walk cycle lane")))), road),
                 name = ifelse(lw, road, name), type = ifelse(lw, ifelse(grepl("^lw road", ride), "Main road", "Cycle path"), type))

# Left out for now: the Roseburn link ride (new(1)). It was ridden before the path deteriorated, so its scores no longer apply.
s <- s |> filter(ride != "new(1)")
# Where a ride was recorded twice, the "(1)" recording is used: leam, lw s, lw road and wol
s <- s |> filter(!ride %in% c("leam", "lw s", "lw road", "wol"))
# Rides over the same ground: one is used (qr 2, black2, war); ll and rest join end to end so both stay
s <- s |> filter(!ride %in% c("qr 1", "qr meadow", "black1", "war tunnel"))

# Route names, from the author's article and the streets each ride covers (OpenStreetMap names used as a cross-check)
route_names <- c(
  "CCWEL rose hay" = "CCWEL (Roseburn to Haymarket)", "CCWEL rubbish" = "CCWEL (Lansdowne Crescent to Melville Street)",
  "Porty prom" = "Portobello Promenade", "sea" = "Seafield Road (cycleway)",
  "black1" = "Blackhall Path", "black2" = "Blackhall Path", "chance" = "Chancelot Path", "gold" = "Goldenacre Path",
  "haw" = "Hawthornvale Path", "holy" = "Queen's Drive (Holyrood Park)", "icardy" = "Picardy Place",
  "inno" = "Innocent Railway Path", "dudporty" = "Innocent Railway Path and Hope Lane cycle path (to Portobello)",
  "king" = "Kings Buildings to central campus", "leam" = "Leamington Walk", "leam(1)" = "Leamington Walk",
  "lgr" = "McKelvie Parade (Lower Granton Road)", "ll" = "Restalrig Railway Path", "rest" = "Restalrig Railway Path",
  "lw elm n" = "Elm Row cycle lane (northbound)", "lw n" = "Leith Walk cycle lane (northbound)",
  "lw s" = "Leith Walk cycle lane (southbound)", "lw s(1)" = "Leith Walk cycle lane (southbound)",
  "lw road" = "Leith Walk carriageway", "lw road(1)" = "Leith Walk carriageway",
  "mark" = "St Mark's Path", "mcd" = "McDonald Road", "meadow n" = "North Meadow Walk", "mmw" = "Middle Meadow Walk", "smw" = "South Meadow Walk",
  "omni" = "Greenside Lane (Omni Centre)", "qr 1" = "Quiet route (Whitehouse Loan, Braid Avenue, Canaan Lane)",
  "qr 2" = "Quiet route (Whitehouse Loan, Braid Avenue, Canaan Lane)", "qr meadow" = "Quiet route (Whitehouse Loan, Braid Avenue, Canaan Lane)",
  "rose" = "Roseburn Path", "tel" = "Telford Path", "tow" = "Union Canal Towpath", "tri" = "Trinity Path", "vic" = "Victoria Path",
  "war" = "Warriston Path", "war tunnel" = "Warriston Path", "wol" = "Water of Leith Path", "wol(1)" = "Water of Leith Path",
  "ferry" = "Ferry Road Path", "york" = "York Place")
s$route <- unname(route_names[s$ride])
stopifnot(!anyNA(s$route))
# The Duddingston to Portobello ride is two paths: the east end of the Innocent Railway Path (it continues on from the inno ride), then Hope Lane
s <- s |> mutate(route = ifelse(ride == "dudporty", ifelse(grepl("Innocent", road), "Innocent Railway Path", "Hope Lane cycle path (to Portobello)"), route))
# The Seafield ride is two paths: the Seafield Road cycleway, then the western end of Portobello Promenade
s <- s |> mutate(route = ifelse(ride == "sea" & road == "Promenade", "Portobello Promenade", ifelse(ride == "sea", "Seafield Road (cycleway)", route)))
# The CCWEL and Picardy Place routes are cycle paths whichever street OpenStreetMap puts them beside
s <- s |> mutate(type = ifelse(grepl("^CCWEL|^Picardy", route), "Cycle path", type))

# ---- Ratings and comfort bands, calibrated on McKelvie Parade -------------------------------------------
# McKelvie Parade (the path beside Lower Granton Road) is newly laid and is the reference for a smooth path.
# Its 90th percentile is the top of "smooth" and of "not uncomfortable". The ISO 2631-1 comfort bands are fixed
# multiples of each other (1 : 2 : 3.2 : 5.1 : 7.9 from the first edge), so the same multiples are applied from there.
ref <- s$index[s$route == "McKelvie Parade (Lower Granton Road)" & s$road == "McKelvie Parade"]
smooth_max <- unname(quantile(ref, 0.9))
rough_min  <- 2 * smooth_max
iso_edges <- c(0.315, 0.63, 1, 1.6, 2.5) / 0.315 * smooth_max
comfort_levels <- c("Not uncomfortable", "A little uncomfortable", "Fairly uncomfortable", "Uncomfortable", "Very uncomfortable", "Extremely uncomfortable")
s <- s |> mutate(rating = factor(case_when(index <= smooth_max ~ "Smooth", index <= rough_min ~ "Bumpy", TRUE ~ "Rough"), levels = c("Smooth", "Bumpy", "Rough")),
                 comfort = cut(index, c(0, iso_edges, Inf), labels = comfort_levels))

routes <- s |> group_by(ride) |> summarise(km = n() * 0.02, median = median(index), pct_rough = mean(rating == "Rough"),
                                             pct_smooth = mean(rating == "Smooth"), kmh = median(kmh),
                                             where = paste(head(names(sort(table(name), decreasing = TRUE)), 3), collapse = " / "), .groups = "drop") |> arrange(median)
streets <- s |> filter(!is.na(name)) |> group_by(name, type) |> summarise(km = n() * 0.02, rides = n_distinct(ride), median = median(index),
                                                                          pct_rough = mean(rating == "Rough"), .groups = "drop") |> filter(km >= 0.2) |> arrange(desc(median))

saveRDS(s, file.path(here, "data/segments.rds"))
write.csv(s |> select(ride, lon0, lat0, lon1, lat1, kmh, index, peak, rating, road, type, surface2), file.path(here, "data/segments.csv"), row.names = FALSE)
write.csv(routes, file.path(here, "data/routes.csv"), row.names = FALSE)
write.csv(streets, file.path(here, "data/streets.csv"), row.names = FALSE)
saveRDS(list(b_speed = b_speed, b_ci = b_ci, smooth_max = smooth_max, rough_min = rough_min, iso_edges = iso_edges, n_ref = length(ref)), file.path(here, "data/params.rds"))

options(width = 200)
cat("speed exponent", round(b_speed, 2), "ci", round(b_ci, 2), "
")
cat("cutoffs", round(smooth_max, 2), round(rough_min, 2), "\n"); print(table(s$rating) / nrow(s))
print(as.data.frame(routes), digits = 3)
print(s |> group_by(type) |> summarise(km = n() * .02, med = median(index), rough = mean(rating == "Rough")))
print(s |> group_by(surface2) |> summarise(km = n() * .02, med = median(index), rough = mean(rating == "Rough")))
print(as.data.frame(head(streets, 15))); print(as.data.frame(tail(streets, 10)))
