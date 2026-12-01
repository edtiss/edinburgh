# Commuting by council ward, Scotland's Census 2022: the people who travel to work, by mode, counted twice:
# "from" = where they live, "to" = where they work. Added up from intermediate zone pairs, each zone placed in the
# ward most of its data zones are in. People who mainly work from home are left out.
# Run from the repository root:  Rscript projects/commuting/pipeline/make_wards.R
# Needs local copies (not stored in this repository) of the census origin-destination table and the data zone lookup. @edtiss
od <- "E:/emtis/Documents/R code/local only/OD/"
x <- as.data.frame(readRDS(paste0(od, "cache/od_long.rds"))); names(x) <- c("dn", "dc", "on", "oc", "mode", "n")
z <- read.csv(paste0(od, "DataZone2022lookup_2025-10-28.csv")); z <- z[z$LA_Name == "City of Edinburgh", ]
z$ward <- trimws(gsub(" ?/ ?", " / ", z$MMWard_Name))
t <- table(z$IZ22_Code, z$ward); zone <- data.frame(zone = rownames(t), ward = colnames(t)[apply(t, 1, which.max)])   # the ward with most of the zone's data zones
group <- c("Driving car or van" = "Drive", "Passenger in car or van" = "Passenger", "Taxi or private hire" = "Passenger",
           "On foot" = "Walk", "Bicycle" = "Cycle", "Bus, minibus or coach" = "Bus", "Train" = "Train or tram",
           "Underground, subway or tram" = "Train or tram", "Motorcycle, scooter or moped" = "Other", "Other" = "Other")
x <- x[x$mode %in% names(group), ]; x$mode <- group[x$mode]
side <- function(code, dir) {
  a <- x[x[[code]] %in% zone$zone, ]; a$ward <- zone$ward[match(a[[code]], zone$zone)]
  s <- aggregate(n ~ ward + mode, a, sum); data.frame(direction = dir, s)
}
w <- rbind(side("oc", "from"), side("dc", "to"))
write.csv(w[order(w$direction, w$ward, w$mode), ], "projects/commuting/data/wards.csv", row.names = FALSE)
print(round(tapply(w$n, list(w$direction, w$mode), sum)))
print(sort(tapply(w$n[w$direction == "to"], w$ward[w$direction == "to"], sum), decreasing = TRUE))
