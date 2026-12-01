# Junction collision costs by council ward and by who was injured, from the junction points already in data/.
# Run from the repository root:  Rscript projects/junction-costs/pipeline/make_wards.R
# Writes projects/junction-costs/data/cost_by_ward.csv. A junction takes the ward it is in, or the nearest. @edtiss
suppressPackageStartupMessages(library(sf))
w <- st_make_valid(st_transform(st_read("projects/hangars/data/wards.geojson", quiet = TRUE), 27700))
j <- read.csv("projects/junction-costs/data/junction_cost_by_injured.csv")
p <- st_transform(st_as_sf(j, coords = c("lon", "lat"), crs = 4326), 27700)
j$ward <- w$Ward_Name[st_nearest_feature(p, w)]
out <- aggregate(cost_gbp ~ ward + hurt, j, sum)
write.csv(out[order(out$ward, out$hurt), ], "projects/junction-costs/data/cost_by_ward.csv", row.names = FALSE)
t <- tapply(out$cost_gbp, out$ward, sum); print(round(sort(t, decreasing = TRUE) / 1e6, 1)); cat(round(sum(t) / 1e6, 1), "m in total\n")
