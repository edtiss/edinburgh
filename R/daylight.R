# Hours between sunrise and sunset at a latitude (NOAA solar equations; agrees with suncalc to a few minutes).
daylight_hours <- function(date, lat = 55.9533) {
  n <- as.POSIXlt(date)$yday + 1; g <- 2 * pi / 365 * (n - 1)
  decl <- 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) +
    0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
  phi <- lat * pi / 180
  h <- acos((cos(90.833 * pi / 180) - sin(phi) * sin(decl)) / (cos(phi) * cos(decl)))
  2 * h * 180 / pi / 15
}
