# Plain profile table for each cluster at each level (households, jobs, shares, example places), for the write-up.
# Writes data/cluster_profiles.csv and prints it. Run from the repository root after tiers.R.  @edtiss
suppressPackageStartupMessages(library(dplyr))
dir <- "projects/clusters/data/"
w <- readRDS(paste0(dir, "zones_work.rds")); tr <- read.csv(paste0(dir, "tiers.csv")); gt <- read.csv(paste0(dir, "group_traits.csv"))
d <- w$d |> select(dz, iz_name, hh, people, no_car, flats, social, private, workers, trav, walk, cycle, bus, car, walk15, lowtraf, req, coll) |>
  inner_join(tr |> select(dz, hub, jobs, matches("^t[0-9]$")), "dz") |> filter(!hub)
out <- list()
for (k in 2:5) { d$g <- d[[paste0("t", k)]]
  p <- d |> group_by(cluster = g) |> summarise(areas = n(), households = sum(hh), jobs = round(sum(jobs), -2),
    no_car = round(100 * sum(no_car) / sum(hh)), flats = round(100 * sum(flats) / sum(hh)), social = round(100 * sum(social) / sum(hh)), private = round(100 * sum(private) / sum(hh)),
    walk = round(100 * sum(walk) / sum(trav)), cycle = round(100 * sum(cycle) / sum(trav)), bus = round(100 * sum(bus) / sum(trav)), car = round(100 * sum(car) / sum(trav)),
    workers_per_100 = round(100 * sum(workers) / sum(people)), walk10 = round(100 * sum(walk15) / sum(hh)), quiet = round(100 * sum(lowtraf) / sum(hh)),
    hangar_per_1000 = round(1000 * sum(req) / sum(hh), 1), collision_gbp = round(sum(coll) / sum(hh), -1),
    places = paste(head(names(sort(table(iz_name), decreasing = TRUE)), 4), collapse = "; "), .groups = "drop") |>
    mutate(share = round(100 * households / sum(households)), label = sapply(cluster, function(g) paste(gt$phrase[gt$groups == k & gt$group == g & gt$label], collapse = " · ")), clusters = k)
  out[[k]] <- p }
res <- bind_rows(out); write.csv(res, paste0(dir, "cluster_profiles.csv"), row.names = FALSE)
options(width = 400); for (k in 3:5) { cat("\n=====", k, "clusters =====\n"); print(as.data.frame(res[res$clusters == k, ] |> select(-clusters)), row.names = FALSE) }
