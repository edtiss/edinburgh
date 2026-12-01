# Which council ward each 2022 census output area in Edinburgh is in: the ward most of its households' postcodes fall in.
# oa_wards() returns a data frame with columns oa and ward. Needs local copies of the census postcode index and a
# postcode location list (not stored in this repository). @edtiss
oa_wards <- function(root = "E:/emtis/Documents/R code/") {
  suppressPackageStartupMessages(library(sf))
  oa_ed <- read.csv(paste0(root, "on GitHub/edinburgh-housing/inputs/edinburgh_output_areas.csv"))$OA2022
  pc <- read.csv(unz("E:/emtis/Downloads/census_2022_index.zip", "Census_2022_Index/Postcode_To_OA.csv"))
  names(pc) <- c("postcode", "oa", "households", "people")
  pc <- pc[pc$oa %in% oa_ed & pc$households > 0, ]
  at <- read.csv(paste0(root, "local only/Hangars/ukpostcodes.csv"))
  sq <- function(x) gsub(" ", "", toupper(x))
  i <- match(sq(pc$postcode), sq(at$postcode)); pc$lat <- at$latitude[i]; pc$lon <- at$longitude[i]
  pc <- pc[!is.na(pc$lat) & pc$lat > 55 & pc$lat < 57, ]
  w <- st_make_valid(st_transform(st_read("projects/hangars/data/wards.geojson", quiet = TRUE), 27700))
  pts <- st_transform(st_as_sf(pc, coords = c("lon", "lat"), crs = 4326), 27700)
  pc$ward <- w$Ward_Name[st_nearest_feature(pts, w)]
  h <- aggregate(households ~ oa + ward, pc, sum)
  h <- h[order(h$oa, -h$households), ]
  h[!duplicated(h$oa), c("oa", "ward")]
}
