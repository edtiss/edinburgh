# Transport zones: Edinburgh's 2022 data zones grouped by how people live and travel, using measures from the other projects.
# Run from the repository root:  Rscript projects/clusters/pipeline/make_zones.R
# Needs the local census output-area tables, the OA -> data zone lookup and the commuting origin-destination cache. @edtiss
suppressPackageStartupMessages({library(dplyr); library(sf)})
cen <- "../../local only/census2022-oa/"
rd <- function(f) { x <- read.csv(paste0(cen, f), skip = 3, check.names = FALSE, encoding = "UTF-8"); names(x)[1] <- "oa"; x <- x[grepl("^S00", x$oa), ]
                    x[-1] <- lapply(x[-1], function(v) as.numeric(gsub("-", "0", v))); x }
car <- rd("UV405 - Car or van availability.csv"); car <- data.frame(oa = car$oa, hh = car[[2]], no_car = car[[3]])
acc <- rd("UV402 - Accommodation type - Households.csv"); acc <- data.frame(oa = acc$oa, flats = acc[[7]])
ten <- rd("UV404 - Household tenure - Households.csv"); ten <- data.frame(oa = ten$oa, social = ten[[8]], private = ten[[9]])
com <- rd("UV701 - Method of travel to work.csv")
com <- data.frame(oa = com$oa, workers = com[[2]], home = com[[3]], car = com[[4]] + com[[5]] + com[[6]],
                  walk = com[[8]], cycle = com[[9]], bus = com[[10]], rail = com[[11]] + com[[12]])
nb <- read.csv("projects/neighbourhoods/data/output_areas.csv") |>
  select(oa, walk15 = basic_walking, lowtraf = low_traffic, lat, lon)
lk <- read.csv(unz("../../../../Downloads/oa22_dz22_iz22.zip", "OA22_DZ22_IZ22.csv"))
names(lk) <- c("oa", "dz", "iz")
dzn <- read.csv("../../local only/OD/DataZone2022lookup_2025-10-28.csv") |>
  select(dz = DZ22_Code, dz_name = DZ22_Name, iz_name = IZ22_Name, ward = MMWard_Name)
# residents, from the census postcode index
pc <- read.csv(unz("../../../../Downloads/census_2022_index.zip", "Census_2022_Index/Postcode_To_OA.csv"))
names(pc) <- c("postcode", "oa", "households", "people")
pp <- aggregate(people ~ oa, pc, sum)

oa <- Reduce(function(x, y) merge(x, y, by = "oa"), list(car, acc, ten, com, lk, pp)) |> inner_join(nb, "oa")

# collisions: junction and street-stretch values (KSI basis) given to the nearest output area
pts <- bind_rows(read.csv("projects/junction-costs/data/junction_costs.csv") |> select(lon, lat, v = value_ksi_basis_gbp),
                 read.csv("projects/junction-costs/data/segment_costs.csv") |> select(lon, lat, v = value_ksi_basis_gbp))
oas <- st_transform(st_as_sf(oa, coords = c("lon", "lat"), crs = 4326), 27700)
cp <- st_transform(st_as_sf(pts, coords = c("lon", "lat"), crs = 4326), 27700)
pts$oa <- oa$oa[st_nearest_feature(cp, oas)]
oa <- oa |> left_join(pts |> group_by(oa) |> summarise(coll = sum(v)), "oa") |> mutate(coll = coalesce(coll, 0))

# cycle hangar requests (2026, by postcode) given to the nearest output area. Requests only exist where people
# know of or can reach a hangar scheme, so this reflects supply as well as want.
rq <- read.csv("projects/hangars/data/requests.csv") |> filter(!is.na(lat), !is.na(lon))
rq$oa <- oas$oa[st_nearest_feature(st_transform(st_as_sf(rq, coords = c("lon", "lat"), crs = 4326), 27700), oas)]
oa <- oa |> left_join(rq |> group_by(oa) |> summarise(req = sum(Requests_26, na.rm = TRUE)), "oa") |> mutate(req = coalesce(req, 0))

# jobs per resident worker, by intermediate zone (2022 census flows)
od <- readRDS("projects/commuting/pipeline/_work/A/cache/od_long.rds") |> filter(`Method of travel` == "All")
jobs <- full_join(od |> group_by(iz = `Destination area code`) |> summarise(jin = sum(Count)),
                  od |> group_by(iz = `Origin area code`) |> summarise(jout = sum(Count)), "iz") |>
  mutate(jobs_ratio = coalesce(jin, 0) / jout)

d <- oa |> group_by(dz, iz) |>
  summarise(across(c(hh, people, no_car, flats, social, private, workers, home, car, walk, cycle, bus, rail, walk15, lowtraf, coll, req), sum),
            lat = mean(lat), lon = mean(lon), .groups = "drop") |>
  filter(hh >= 50) |>
  mutate(trav = workers - home,
         p_nocar = no_car / hh, p_flats = flats / hh, p_social = social / hh, p_private = private / hh,
         p_walk = walk / trav, p_cycle = cycle / trav, p_bus = bus / trav, p_rail = rail / trav, p_car = car / trav,
         p_walk15 = walk15 / hh, p_lowtraf = lowtraf / hh, coll_hh = log1p(coll / hh),
         p_workers = workers / people, hang = log1p(100 * req / hh)) |>
  left_join(jobs |> select(iz, jobs_ratio), "iz") |> mutate(jobs_log = log(jobs_ratio)) |>
  left_join(dzn, "dz")

# the ten measures: jobs, car ownership, tenure, house type, commute method, workers per head,
# hangar requests, collisions, low traffic neighbourhoods, 20-minute walking neighbourhoods
vars <- c("jobs_log", "p_nocar", "p_social", "p_private", "p_flats", "p_walk", "p_cycle", "p_bus", "p_rail", "p_car",
          "p_workers", "hang", "coll_hh", "p_lowtraf", "p_walk15")
x <- scale(d[vars]); x[is.na(x)] <- 0
h <- hclust(dist(x), "ward.D2")
saveRDS(list(d = d, vars = vars, h = h), "projects/clusters/data/zones_work.rds")
cat(nrow(d), "data zones,", length(vars), "measures; people per DZ median", median(d$people), "\n")
