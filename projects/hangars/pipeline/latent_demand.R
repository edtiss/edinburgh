# Latent demand for cycle hangars. The idea: demand comes from seeing hangars, so the parts of the city that have lots
# of them now show how much demand there could be if there were lots of them everywhere.
#   1. For every census output area, count the hangars and the households in flats around it.
#   2. In the areas with plenty of hangars, work out how many per 100 flat households want a space.
#   3. Apply that rate to every household in a flat in the city. The headline upper figure uses the rate where hangars
#      are densest (over 10 per 1,000 flats); the lower one scales it down where fewer people cycle to work today.
# Run from the repository root:  Rscript projects/hangars/pipeline/latent_demand.R
# Writes the tables behind the Latent demand tab to projects/hangars/data/. Experimental. @edtiss
# Reads local copies, not stored here: Census 2022 postcode index, tables UV402 and UV701, postcode locations and the
# council's 2026 hangar file.
suppressPackageStartupMessages(library(sf))
root <- "E:/emtis/Documents/R code/"
out <- "projects/hangars/data"
AROUND <- 500       # metres round an output area that count as "around it" (300 and 800 are run as checks)
DENSEST <- 10       # hangars per 1,000 households in flats: the densest areas today, which set the headline rate
PLENTY <- 5         # other levels of plenty shown for comparison (with 3 and 7)
sq <- function(x) gsub(" ", "", toupper(x))
metres <- function(d) { xy <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 27700)); d$x <- xy[, 1]; d$y <- xy[, 2]; d }

# ---- households in flats by output area ----
oa_ed <- read.csv(paste0(root, "on GitHub/edinburgh-housing/inputs/edinburgh_output_areas.csv"))$OA2022
pc <- read.csv(unz("E:/emtis/Downloads/census_2022_index.zip", "Census_2022_Index/Postcode_To_OA.csv"))
names(pc) <- c("postcode", "oa", "households", "people")
pc <- pc[pc$oa %in% oa_ed & pc$households > 0, ]
at <- read.csv(paste0(root, "local only/Hangars/ukpostcodes.csv"))
i <- match(sq(pc$postcode), sq(at$postcode)); pc$lat <- at$latitude[i]; pc$lon <- at$longitude[i]
pc <- pc[!is.na(pc$lat) & pc$lat > 55 & pc$lat < 57, ]
uv <- function(n) {
  f <- list.files(paste0(root, "local only/census2022-oa"), paste0("^", n), full.names = TRUE)
  r <- readLines(f); m <- read.csv(text = r[grep('^"S00', r)], header = FALSE, na.strings = "-"); m[is.na(m)] <- 0; m[!duplicated(m$V1), ]
}
ac <- uv("UV402"); tw <- uv("UV701")
j <- function(m) match(pc$oa, m$V1)
pc$flat <- pc$households * pmin(1, ac$V7 / ac$V2)[j(ac)]
pc$cyc  <- (tw$V9 / pmax(1, tw$V2 - tw$V3))[j(tw)]          # cycled to work, of those not working at home
pc <- metres(pc[pc$flat > 0, ])
per_oa <- function(v) as.vector(rowsum(v * pc$flat, pc$oa))
o <- data.frame(oa = sort(unique(pc$oa)), flats = as.vector(rowsum(pc$flat, pc$oa)))
for (v in c("x", "y", "cyc")) o[[v]] <- per_oa(pc[[v]]) / o$flats

# ---- hangars and requests ----
x <- readxl::read_excel(paste0(root, "local only/Hangars/both.xlsx"), sheet = "Existing hangars")   # one row per hangar
x <- x[!is.na(x$`Hangar ID`) & !is.na(x$Easting), ]; x$x <- x$Easting; x$y <- x$Northing
s <- read.csv("projects/hangars/data/hangars.csv"); s <- metres(s[!is.na(s$spaces_filled_26), ])    # one row per site
r <- read.csv("projects/hangars/data/requests.csv"); r <- metres(r[!is.na(r$lat), ])
today <- sum(s$total_demand_26_adj) + sum(r$Requests_26)
flats <- sum(o$flats)

# ---- 1. what is around each output area ----
around <- function(W) {
  within <- function(a) sqrt(outer(o$x, a$x, "-")^2 + outer(o$y, a$y, "-")^2) <= W
  near_flats <- drop(within(o) %*% o$flats)
  data.frame(density = 1000 * rowSums(within(x)) / near_flats,                          # hangars per 1,000 flats around
             want = 100 * (drop(within(s) %*% s$total_demand_26_adj) + drop(within(r) %*% r$Requests_26)) / near_flats,
             requests = 100 * drop(within(r) %*% r$Requests_26) / near_flats)
}
third <- cut(o$cyc, c(-1, quantile(o$cyc, c(1/3, 2/3)), 2), labels = c("least cycling", "middle", "most cycling"))

# ---- 2 and 3. the rate where there are plenty, applied to the whole city ----
benchmarks <- do.call(rbind, lapply(c(AROUND, 300, 800), \(W) { a <- around(W); do.call(rbind, lapply(c(3, PLENTY, 7), \(p) {
  top <- a$density >= p
  mean_of <- function(v, k) sum(v[k] * o$flats[k]) / sum(o$flats[k])
  rate <- mean_of(a$want, top)
  like <- sapply(levels(third), \(t) mean_of(a$want, top & third == t))    # outer areas matched to areas that cycle as much
  data.frame(metres_around = W, plenty_is = p, flats_in_those_areas = round(sum(o$flats[top])), want_per_100_flats = round(rate, 1),
             city_wide = round(rate / 100 * flats, -2), city_wide_like_for_like = round(sum(like[third] * o$flats) / 100, -2),
             hangars_to_supply_city_like_that = round(mean_of(a$density, top) * flats / 1000, -1))
})) }))

a <- around(AROUND)
band <- cut(a$density, c(-1, 0, 1, 3, 5, 7, 10, Inf), labels = c("none", "up to 1", "1 to 3", "3 to 5", "5 to 7", "7 to 10", "over 10"))
add <- function(v) as.vector(tapply(v * o$flats, band, sum) / tapply(o$flats, band, sum))
bands <- data.frame(hangars_per_1000_flats_around = levels(band), output_areas = as.vector(table(band)), flats = round(as.vector(tapply(o$flats, band, sum))),
                    want_per_100_flats = round(add(a$want), 1), requests_per_100_flats = round(add(a$requests), 1))

# ---- the headline range ----
# upper: every household in a flat wants a space as often as in the densest areas today
# lower: that rate scaled by how much each output area cycles to work compared with those densest areas
range_at <- function(W) {
  a <- around(W); top <- a$density > DENSEST
  mean_of <- function(v) sum(v[top] * o$flats[top]) / sum(o$flats[top])
  rate <- mean_of(a$want); cyc <- mean_of(o$cyc)
  list(upper = rate / 100 * o$flats, lower = rate / 100 * o$flats * o$cyc / cyc,
       row = data.frame(metres_around = W, areas = sum(top), flats_in_those_areas = round(sum(o$flats[top])), want_per_100_flats = round(rate, 1),
                        cycle_to_work_there = round(cyc, 3), cycle_to_work_all_flats = round(sum(o$cyc * o$flats) / flats, 3),
                        lower = round(sum(rate / 100 * o$flats * o$cyc / cyc), -2), upper = round(rate / 100 * flats, -2)))
}
head_range <- range_at(AROUND)
bounds <- rbind(head_range$row, range_at(300)$row)          # at 800 m almost nowhere is that dense

# by ward
wards <- st_make_valid(st_transform(st_read("projects/hangars/data/wards.geojson", quiet = TRUE), 27700))
ward_of <- function(d) factor(wards$Ward_Name[st_nearest_feature(st_as_sf(d[, c("x", "y")], coords = c("x", "y"), crs = 27700), wards)], wards$Ward_Name)
by_ward <- function(v, w) { t <- tapply(v, w, sum); t[is.na(t)] <- 0; round(as.vector(t)) }
each <- read.csv("projects/hangars/data/provided.csv")$spaces_each                      # spaces in a hangar
ward <- data.frame(ward = wards$Ward_Name, flats = by_ward(o$flats, ward_of(o)),
                   spaces_now = by_ward(rep(each, nrow(x)), ward_of(as.data.frame(x))),
                   want_today = by_ward(c(s$total_demand_26_adj, r$Requests_26), c(ward_of(s), ward_of(r))))
ward$could_want_lower <- by_ward(head_range$lower, ward_of(o))
ward$could_want_upper <- by_ward(head_range$upper, ward_of(o))
ward <- ward[order(-ward$could_want_upper), ]

cat("output areas:", nrow(o), " households in flats:", round(flats), " want a space today:", round(today), "\n")
print(bounds, row.names = FALSE); print(bands, row.names = FALSE); print(benchmarks, row.names = FALSE); print(ward, row.names = FALSE)
write.csv(bounds, file.path(out, "latent_range.csv"), row.names = FALSE)
write.csv(bands, file.path(out, "latent_density.csv"), row.names = FALSE)
write.csv(ward, file.path(out, "latent_wards.csv"), row.names = FALSE)
