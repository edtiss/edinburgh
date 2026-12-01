# Households in each named low traffic area, for the map's label pop-ups.
# Run from the repository root:  Rscript projects/neighbourhoods/pipeline/make_ltn_households.R
# Adds a "households" list (same order as "areas") to maps/neighbourhoods-streets.json and writes data/ltn_areas.csv.
# Needs the local census postcode index (households per postcode). @edtiss
hh <- read.csv(unz("E:/emtis/Downloads/census_2022_index.zip", "Census_2022_Index/Postcode_To_OA.csv")); names(hh) <- c("postcode", "oa", "households", "people")
sq <- function(x) gsub(" ", "", toupper(x))
p <- read.csv("projects/neighbourhoods/data/low_traffic_postcodes.csv"); p <- p[p$low_traffic == 1 & !is.na(p$area) & p$area != "", ]
p$households <- hh$households[match(sq(p$postcode), sq(hh$postcode))]; stopifnot(!anyNA(p$households))
a <- aggregate(households ~ area, p, sum)
write.csv(a[order(a$area), ], "projects/neighbourhoods/data/ltn_areas.csv", row.names = FALSE)
f <- "maps/neighbourhoods-streets.json"
d <- jsonlite::read_json(f, simplifyVector = FALSE)
nm <- unlist(d$areas); m <- match(nm, a$area); cat("areas without a count:", sum(is.na(m)), "of", length(nm), "\n")
d$households <- I(ifelse(is.na(m), 0, a$households[m]))
jsonlite::write_json(d, f, auto_unbox = TRUE)
cat(round(file.size(f) / 1e6, 2), "MB\n"); print(head(a[order(-a$households), ], 5))
