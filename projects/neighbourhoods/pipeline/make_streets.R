# The streets drawn in the map's "Low traffic" and "Both" views, coloured by the experimental street test.
# Run from the repository root, after make_data.R:  Rscript projects/neighbourhoods/pipeline/make_streets.R
# Reads local results of the separate street test (not stored in this repository) and writes
# maps/neighbourhoods-streets.json. @edtiss
suppressPackageStartupMessages({library(sf); library(data.table)})
test <- "E:/emtis/Documents/R code/on GitHub/ltn/cache/"
r <- readRDS(paste0(test, "result.rds")); l <- readRDS(paste0(test, "ltns.rds")); s <- r$seg
d <- jsonlite::read_json("maps/neighbourhoods.json", simplifyVector = FALSE)

# each postcode: where it is, and whether its basic needs are in reach (cycling, walking)
basic <- unlist(d$levels[[1]]) + 1                 # which of the distances are the basic needs
stopifnot(length(basic) == 6)
pc <- rbindlist(lapply(d$postcodes, function(p) {
  m <- unlist(p[8:19])[basic]
  data.table(lat = p[[1]], lon = p[[2]], cycle = all(m <= unlist(d$limits$cycle)[basic]),
             walk = all(m <= unlist(d$limits$walk)[basic]))
}), idcol = "code")
at <- st_transform(st_as_sf(pc, coords = c("lon", "lat"), crs = 4326), 27700)

# the same streets as the working map, kept only near Edinburgh homes
show <- which(r$tested & (s$car | s$unfiltered | s$highway == "pedestrian") &
                !(s$highway == "service" & is.na(s$name) & !(s$seg %in% r$pc$segment)))
show <- show[lengths(st_is_within_distance(r$geom[show], at, 150)) > 0]
k <- match(show, l$seg$seg)
low <- l$seg$colour[k] %in% c(2L, 3L)             # proposals (1) are not shown as low traffic
area <- ifelse(l$seg$colour[k] == 3L, l$seg$ltn_name[k], NA)

# a street takes the basic needs answer of most of its own homes, or of the nearest postcode if it has none
nearest <- st_nearest_feature(r$geom[show], at)
own <- data.table(seg = r$pc$segment, code = gsub(" ", "", toupper(r$pc$postcode)), h = r$pc$households)
own <- merge(own, pc[, .(code, cycle, walk)], by = "code")
own <- own[, .(cycle = sum(h * cycle) > sum(h) / 2, walk = sum(h * walk) > sum(h) / 2), seg]
j <- match(show, own$seg)
cycle <- ifelse(is.na(j), pc$cycle[nearest], own$cycle[j])
walk <- ifelse(is.na(j), pc$walk[nearest], own$walk[j])
# 0 not low traffic; 1 low traffic only; 2 also basic needs by bike; 3 also basic needs on foot
code <- ifelse(!low, 0L, ifelse(walk, 3L, ifelse(cycle, 2L, 1L)))

# lines packed as short text (the "encoded polyline" format), thinned to within 3 m
pack <- function(m) {
  v <- round(m * 1e5); v <- rbind(v[1, , drop = FALSE], diff(v))
  n <- as.vector(t(v[, 2:1, drop = FALSE])); n <- ifelse(n < 0, -2 * n - 1, 2 * n)
  paste(vapply(n, function(x) {
    out <- integer(0)
    while (x >= 32) { out <- c(out, 32 + x %% 32 + 63); x <- x %/% 32 }
    intToUtf8(c(out, x + 63))
  }, ""), collapse = "")
}
g <- st_transform(st_simplify(r$geom[show], dTolerance = 3), 4326)
x <- data.table(code, area = ifelse(low, area, NA), name = ifelse(low, s$name[show], NA), line = vapply(g, function(m) pack(unclass(m)), ""))
groups <- x[, .(lines = list(line)), .(code, area, name)]
areas <- sort(unique(na.omit(groups$area)))
# each group: [code, area (-1 none), street name, lines]
out <- list(areas = I(areas), groups = lapply(seq_len(nrow(groups)), function(i) list(
  groups$code[i], if (is.na(groups$area[i])) -1 else match(groups$area[i], areas) - 1,
  if (is.na(groups$name[i])) "" else groups$name[i], I(groups$lines[[i]]))))
jsonlite::write_json(out, "maps/neighbourhoods-streets.json", auto_unbox = TRUE)
message(length(show), " street pieces in ", nrow(groups), " groups, ",
        round(file.size("maps/neighbourhoods-streets.json") / 1e6, 2), " MB")
print(table(code))
