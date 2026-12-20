# How hills change cycling speed, shared by every project. source() this after 02 has run.
# From Parkin and Rotheram (2010), GPS tracks of 16 commuters in Leeds: 21.6 kph on the flat, 1.44 kph slower for each 1% up, 0.86 kph quicker for each 1% down.
# Used here as a share of the speed on the flat, so it can be applied to a slower everyday cyclist. Their hills ran from around 8% down to 9% up, so it is
# held level below 7% down, and never goes under 0.3 (3 mph for a 10 mph cyclist, which is getting off and pushing).
hill_speed <- function(slope) { s <- pmax(slope, -7); pmax(0.3, ifelse(s > 0, 1 - 1.44 / 21.6 * s, 1 - 0.86 / 21.6 * s)) }
# for every street edge: the flat distance that would take as long, going each way (there = a to b)
hill_edges <- function(file = "projects/cycling-hills/pipeline/_work/streets.rds") { library(data.table); z <- readRDS(file); p <- z$pieces
  merge(z$edges, p[, .(there = sum(plen / hill_speed(slope)), back = sum(plen / hill_speed(-slope)), climb = sum(pmax(0, slope) * plen) / 100, drop = sum(pmax(0, -slope) * plen) / 100), edge], by = "edge") }
