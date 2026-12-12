# Rough data zone shapes: Voronoi cells around each output area's population-weighted centre, clipped to the council
# boundary (the wards) and merged by data zone. No official 2022 data zone boundaries are held locally. @edtiss
suppressPackageStartupMessages({library(sf); library(dplyr)})
lk <- read.csv(unz("../../../../Downloads/oa22_dz22_iz22.zip", "OA22_DZ22_IZ22.csv")); names(lk) <- c("oa", "dz", "iz")
ed <- st_union(st_make_valid(st_transform(st_read("projects/hangars/data/wards.geojson", quiet = TRUE), 27700)))
pw <- st_read("../../local only/OD/OutputArea2022_PWC.shp", quiet = TRUE) |> st_transform(27700)
names(pw)[1] <- "oa"
pw <- pw[lengths(st_intersects(pw, ed)) > 0, ] |> left_join(lk, "oa")
v <- st_collection_extract(st_voronoi(st_union(pw), envelope = st_buffer(ed, 2000)))
v <- st_sf(geometry = v) |> st_join(pw["dz"]) |> st_intersection(ed)
dz <- v |> group_by(dz) |> summarise() |> mutate(ha = as.numeric(st_area(geometry)) / 1e4)
st_write(st_transform(dz, 4326), "projects/clusters/data/data_zone_shapes.geojson", delete_dsn = TRUE, quiet = TRUE)
cat(nrow(dz), "data zone shapes\n")
