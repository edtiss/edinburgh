# Sort each data zone into one of five transport zones: city centre, job hubs, walking, bus, suburbs.
# 1. Start four zones from ward groups picked by eye from the ward-level tables; k-means then moves each data zone
#    to the zone it is nearest on the measures (Morningside, Southside, Inverleith, Corstorphine left to sort themselves).
# 2. Job hubs: outside the city centre, in intermediate zones with at least 1.6 jobs per resident worker, the data zones
#    the one data zone with fewest households a hectare - the hospital, campus, business park or industrial estate itself.
# Run after make_zones.R and shapes.R.  @edtiss
suppressPackageStartupMessages({library(dplyr); library(sf)})
w <- readRDS("projects/clusters/data/zones_work.rds"); d <- w$d; vars <- w$vars
seed <- c("City Centre" = "centre",
          "Leith Walk" = "walking", "Leith" = "walking", "Fountainbridge / Craiglockhart" = "walking",
          "Sighthill / Gorgie" = "bus", "Forth" = "bus", "Craigentinny / Duddingston" = "bus",
          "Almond" = "suburbs", "Colinton / Fairmilehead" = "suburbs", "Drum Brae / Gyle" = "suburbs",
          "Pentland Hills" = "suburbs", "Liberton / Gilmerton" = "suburbs", "Portobello / Craigmillar" = "suburbs")
names(seed) <- gsub(" ", "", names(seed)); d$seed <- unname(seed[gsub(" ", "", d$ward)])
x <- scale(d[vars]); x[is.na(x)] <- 0
z <- c("centre", "walking", "bus", "suburbs")
ctr <- t(sapply(z, function(g) colMeans(x[which(d$seed == g), , drop = FALSE])))
set.seed(1); km <- kmeans(x, ctr, iter.max = 50)
d$zone <- z[km$cluster]
sh <- st_read("projects/clusters/data/data_zone_shapes.geojson", quiet = TRUE) |> st_drop_geometry()
d <- d |> left_join(sh, "dz") |> mutate(hh_ha = hh / ha)
central <- c("Old Town, Princes Street and Leith Street", "Tollcross", "Dean Village", "Meadows", "New Town West",
             "New Town East and Gayfield", "Canongate, St. Leonards and Dumbiedykes")
hub <- d |> filter(jobs_ratio >= 1.6, !iz_name %in% central) |> group_by(iz) |> slice_min(hh_ha, n = 1) |> pull(dz)
d$zone[d$dz %in% hub] <- "job hubs"
# Sites: nine small areas picked by the jobs rule (drawn over every clustering and left out of it), and the city centre,
# flagged here for the map only: its households ARE clustered, and its jobs are drawn as a faint blob. The centre is the central wider areas above that pass the same jobs test (all seven do,
# with 1.9 to 10.8 jobs per resident worker).
d$site <- ifelse(d$dz %in% hub, "jobs site", ifelse(d$iz_name %in% central & d$jobs_ratio >= 1.6, "city centre", ""))
z <- c("centre", "job hubs", "walking", "bus", "suburbs")

# Jobs: people who travel to work in each intermediate zone (census flows, home workers left out, in-commuters
# from outside the city counted). Shared out to data zones in line with resident workers who travel, except
# that in a jobs area the site takes every job above the usual level (the median jobs per travelling
# worker in areas outside the centre without a jobs site).
od <- readRDS("projects/commuting/pipeline/_work/A/cache/od_long.rds")
izj <- od |> filter(!`Method of travel` %in% c("All", "Work from home", "No code required")) |>
  group_by(iz = `Destination area code`) |> summarise(iz_jobs = sum(Count))
d <- d |> left_join(izj, "iz") |> mutate(iz_jobs = coalesce(iz_jobs, 0))
hub_iz <- unique(d$iz[d$dz %in% hub])
base <- d |> filter(!iz %in% hub_iz, !iz_name %in% central) |> group_by(iz) |>
  summarise(r = first(iz_jobs) / sum(trav)) |> pull(r) |> median()
d <- d |> group_by(iz) |> mutate(
  jobs = if (first(iz) %in% hub_iz) ifelse(dz %in% hub, first(iz_jobs) - base * sum(trav[!dz %in% hub]), base * trav)
         else first(iz_jobs) * trav / sum(trav)) |> ungroup()
cat("Base jobs per travelling worker:", round(base, 2), "| jobs counted:", round(sum(d$jobs)), "of", sum(izj$iz_jobs[izj$iz %in% d$iz]), "\n")

write.csv(d |> select(dz, dz_name, iz_name, ward, zone, site, households = hh, people, jobs, ha, jobs_ratio, lat, lon, all_of(vars), coll_gbp = coll),
          "projects/clusters/data/data_zones.csv", row.names = FALSE)
p <- d |> group_by(zone) |> summarise(areas = n(), households = sum(hh), people = sum(people), jobs = round(sum(jobs)), ha = round(sum(ha)),
  no_car = sum(no_car)/sum(households), flats = sum(flats)/sum(households), social = sum(social)/sum(households), private = sum(private)/sum(households),
  wfh = sum(home)/sum(workers), walk = sum(walk)/sum(trav), cycle = sum(cycle)/sum(trav), bus = sum(bus)/sum(trav), rail = sum(rail)/sum(trav), car = sum(car)/sum(trav),
  walk15 = sum(walk15)/sum(households), lowtraf = sum(lowtraf)/sum(households), coll_per_hh = round(sum(coll)/sum(households)), coll_m = round(sum(coll)/1e6)) |>
  mutate(across(no_car:lowtraf, ~ round(100 * .))) |> arrange(match(zone, z))
write.csv(p, "projects/clusters/data/zone_profiles.csv", row.names = FALSE)
options(width = 300); print(as.data.frame(p), row.names = FALSE)
cat("\nJob hubs:\n"); print(d |> filter(zone == "job hubs") |> transmute(dz_name, hh, ha = round(ha), jobs = round(jobs_ratio, 1)) |> as.data.frame(), row.names = FALSE)
for (g in z) cat("\n", g, ":", paste(head(names(sort(table(d$iz_name[d$zone == g]), decreasing = TRUE)), 14), collapse = "; "), "\n")
