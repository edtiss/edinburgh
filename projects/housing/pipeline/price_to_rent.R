# Price to rent ratio: the average house price divided by a year of the average advertised two bedroom rent.
# Reads the downloads in the housing project (read only). Run from the repository root.  @edtiss
cache <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/cache"
rr <- read.csv(file.path(cache, "rents.csv")); rr <- rr[rr$Measure == "Mean" & rr$Beds == "2 Bedroom", ]
hp <- read.csv(file.path(cache, "ukhpi.csv")); hp$year <- as.integer(substr(hp$Date, 7, 10))
ratio <- function(rent_area, price_area) {
  p <- aggregate(AveragePrice ~ year, hp[hp$RegionName == price_area & hp$year <= 2025, ], mean)
  z <- merge(data.frame(year = rr$Year[rr$BRMA == rent_area], rent = as.numeric(rr$Value[rr$BRMA == rent_area])), p, by = "year")
  data.frame(year = z$year, ratio = z$AveragePrice / (12 * z$rent))
}
# Edinburgh prices against rents for the Lothian rental area, which is as local as the rent figures go
out <- merge(ratio("Lothian", "City of Edinburgh"), ratio("Scotland", "Scotland"), by = "year", suffixes = c("_edinburgh", "_scotland"))
stopifnot(!anyNA(out), nrow(out) == 16)
write.csv(out, "projects/housing/data/price_to_rent.csv", row.names = FALSE)
