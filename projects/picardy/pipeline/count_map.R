# Close-up map of the top of Leith Walk: where cyclists went in the hand count of 5 September 2024,
# and where the automatic counter is. Street shapes are from OpenStreetMap (saved in
# data/picardy_streets.json). Writes data/count_map.svg, drawn by the page in light or dark
# (assets/edtiss.scss, .edc-count). Run from the repository root. @edtiss
j <- jsonlite::fromJSON("projects/picardy/data/picardy_streets.json", simplifyVector = FALSE)
W <- c(-3.18870, -3.18485); S <- c(55.95548, 55.95756)            # west-east, south-north
counter <- c(-3.186243, 55.956598)                                # Cycling Scotland site EDH0280
kx <- 111320 * cos(mean(S) * pi / 180); width <- 400; s <- width / (diff(W) * kx); height <- round(diff(S) * 111320 * s)
px <- function(lon) (lon - W[1]) * kx * s
py <- function(lat) height - (lat - S[1]) * 111320 * s
path <- function(lon, lat, close = FALSE) paste0("M", paste(sprintf("%.1f %.1f", px(lon), py(lat)), collapse = "L"), if (close) "Z")
xy <- function(e) list(lon = vapply(e$geometry, `[[`, 0, "lon"), lat = vapply(e$geometry, `[[`, 0, "lat"))
land <- road <- lane <- tram <- character()
flow <- list(counter = character(), york = character(), road = character())
for (e in Filter(function(e) e$type == "way", j$elements)) {
  g <- xy(e); t <- e$tags
  if (!is.null(t$building)) { land <- c(land, path(g$lon, g$lat, TRUE)); next }
  if (!is.null(t$railway)) { tram <- c(tram, path(g$lon, g$lat)); next }
  cyc <- identical(t$highway, "cycleway") || identical(t$bicycle, "designated")
  if (cyc) lane <- c(lane, path(g$lon, g$lat))
  else if (isTRUE(t$highway %in% c("primary", "secondary", "tertiary", "unclassified", "residential", "service", "trunk"))) road <- c(road, path(g$lon, g$lat))
}
# pavements, crossings, greenery and street furniture
foot <- green <- plaza <- zebra <- arrows <- dots <- character()
for (e in j$elements) {
  t <- e$tags
  if (e$type == "node") {
    cls <- if (identical(t$natural, "tree")) "tree" else if (identical(t$highway, "traffic_signals")) "signal" else if (identical(t$highway, "bus_stop")) "stop"
    if (!is.null(cls)) dots <- c(dots, sprintf('<circle class="%s" cx="%.1f" cy="%.1f" r="%s"/>', cls, px(e$lon), py(e$lat), c(tree = 2, signal = 1.3, stop = 1.7)[[cls]]))
    next
  }
  g <- xy(e); closed <- length(g$lon) > 3 && g$lon[1] == g$lon[length(g$lon)] && g$lat[1] == g$lat[length(g$lat)]
  if (!is.null(t$building)) next
  if (closed && (isTRUE(t$leisure %in% c("garden", "park")) || isTRUE(t$natural == "scrub") || isTRUE(t$landuse == "grass"))) green <- c(green, path(g$lon, g$lat, TRUE))
  if (closed && identical(t$highway, "pedestrian")) plaza <- c(plaza, path(g$lon, g$lat, TRUE))
  if (identical(t$footway, "crossing")) zebra <- c(zebra, path(g$lon, g$lat))
  else if (isTRUE(t$highway %in% c("footway", "steps", "pedestrian")) && !closed) foot <- c(foot, path(g$lon, g$lat))
  if (identical(t$oneway, "yes") && isTRUE(t$highway %in% c("primary", "secondary", "tertiary"))) {   # which way traffic goes
    x <- px(g$lon); y <- py(g$lat); d <- c(0, cumsum(sqrt(diff(x)^2 + diff(y)^2))); L <- max(d)
    if (L > 30) { at <- approx(d, x, L / 2)$y; bt <- approx(d, y, L / 2)$y; i <- max(which(d <= L / 2))
      a <- atan2(y[i + 1] - y[i], x[i + 1] - x[i]) * 180 / pi
      arrows <- c(arrows, sprintf('<path class="arrow" transform="translate(%.1f %.1f) rotate(%.0f)" d="M-3 -3L1 0L-3 3"/>', at, bt, a)) }
  }
}

# the three ways through, traced along those streets
route <- function(...) { m <- matrix(c(...), ncol = 2, byrow = TRUE); path(m[, 1], m[, 2]) }
pick <- function(filter, keep) {                      # the parts of matching ways inside a corridor
  out <- character()
  for (e in Filter(function(e) e$type == "way" && !is.null(e$tags$highway) && filter(e$tags), j$elements)) {
    g <- xy(e)
    n <- ceiling(sqrt(diff(g$lon)^2 + diff(g$lat)^2) / 0.00005); at <- c(1, unlist(lapply(seq_along(n), function(i) i + seq_len(max(n[i], 1)) / max(n[i], 1))))
    g <- list(lon = approx(seq_along(g$lon), g$lon, at)$y, lat = approx(seq_along(g$lat), g$lat, at)$y)   # long straight stretches get points along them
    k <- keep(g$lon, g$lat)
    r <- rle(k); end <- cumsum(r$lengths); start <- end - r$lengths + 1
    for (i in which(r$values)) { a <- start[i]; b <- end[i]; if (b > a) out <- c(out, path(g$lon[a:b], g$lat[a:b])) }
  }
  out
}
is_cycle <- function(t) identical(t$highway, "cycleway") || identical(t$bicycle, "designated")
line_at <- function(lon, x, y) approx(x, y, lon, rule = 2)$y
# east side lane (past the counter): south-east of the line from the junction's foot to Leith Walk
east <- pick(is_cycle, function(lon, lat) (lon > -3.18662 | (lat < 55.95598 & lon > -3.18672)) & lat < line_at(lon, c(-3.18662, -3.18625, -3.1852, -3.1847), c(55.9566, 55.95668, 55.9575, 55.9579)))
# lane beside the tram, from York Place to the crossing by the counter
york <- pick(is_cycle, function(lon, lat) lon <= -3.18630 & abs(lat - line_at(lon, c(-3.1890, -3.1883, -3.1878, -3.1874, -3.1870, -3.1867, -3.1865, -3.1863), c(55.95640, 55.95650, 55.95657, 55.95662, 55.95668, 55.95673, 55.95674, 55.95668))) < 0.00006)
# the road along the north side
north <- pick(function(t) t$highway %in% c("primary", "trunk", "secondary", "tertiary"),
              function(lon, lat) lat > line_at(lon, c(-3.1890, -3.1873, -3.1866, -3.1860, -3.1852), c(55.95668, 55.95674, 55.95681, 55.95691, 55.95735)))
draw <- function(d, class, extra = "") paste0('<path class="', class, '"', extra, ' d="', paste(d, collapse = ""), '"/>')
text <- function(lon, lat, label, class = "street", anchor = "middle", turn = 0)
  sprintf('<text class="%s" text-anchor="%s" transform="translate(%.1f %.1f) rotate(%s)">%s</text>', class, anchor, px(lon), py(lat), turn, label)
badge <- function(lon, lat, share, label, colour, dy) {                # label: one or more lines
  w <- 4.3 * max(nchar(label)) + 12; h <- 18 + 10 * length(label)
  paste0(sprintf('<g class="badge"><rect x="%.1f" y="%.1f" width="%.0f" height="%.0f" rx="4" style="stroke:%s"/>', px(lon) - w / 2, py(lat) + dy, w, h, colour),
         sprintf('<text text-anchor="middle" x="%.1f" y="%.1f"><tspan class="share">%s</tspan></text>', px(lon), py(lat) + dy + 13, share),
         paste0(sprintf('<text text-anchor="middle" x="%.1f" y="%.1f">%s</text>', px(lon), py(lat) + dy + 24 + 10 * (seq_along(label) - 1), label), collapse = ""), "</g>")
}
# a two-headed arrow lying along a route, at the part of it nearest to lon, lat
twoway <- function(route, lon, lat, class) {
  best <- list(d = Inf)
  for (p in route) {
    m <- matrix(as.numeric(unlist(strsplit(sub("^M", "", p), "[L ]"))), ncol = 2, byrow = TRUE)
    for (i in seq_len(nrow(m) - 1)) {
      v <- m[i + 1, ] - m[i, ]; u <- max(0, min(1, sum((c(px(lon), py(lat)) - m[i, ]) * v) / max(sum(v^2), 1e-9)))
      at <- m[i, ] + u * v; d <- sum((at - c(px(lon), py(lat)))^2)
      if (d < best$d) best <- list(d = d, at = at, a = atan2(v[2], v[1]) * 180 / pi)
    }
  }
  sprintf('<path class="twoway %s" transform="translate(%.1f %.1f) rotate(%.0f)%s" d="M-5 -1.8L-7.6 0L-5 1.8M5 -1.8L7.6 0L5 1.8"/>', class, best$at[1], best$at[2], best$a, "")
}
svg <- paste0(
  sprintf('<svg class="edc-count" viewBox="0 0 %d %d" role="img" aria-label="Map of Picardy Place: 57%% of cyclists passed the counter, 26%% went by York Place without passing it, 17%% used the road without passing it">', width, height),
  '<style>@import url("https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;700&display=swap");</style>',
  draw(green, "green"), draw(plaza, "plaza"), draw(land, "land"), draw(foot, "foot"), draw(road, "road"), draw(zebra, "zebra"), draw(tram, "tram"), draw(lane, "lane"),
  draw(east, "flow", ' style="stroke:var(--ed-s1);stroke-width:4.5"'),
  draw(york, "flow", ' style="stroke:var(--ed-highlight);stroke-width:3.5"'),
  draw(north, "flow", ' style="stroke:var(--ed-harm);stroke-width:3"'),
  paste(arrows, collapse = ""), paste(dots, collapse = ""),
  twoway(east, -3.18560, 55.95696, "on-blue"), twoway(east, -3.18645, 55.95622, "on-blue"),
  twoway(york, -3.18760, 55.95657, "on-yellow"), twoway(york, -3.18668, 55.95672, "on-yellow"),
  text(-3.18548, 55.95722, "Leith Walk", turn = -40), text(-3.18786, 55.95650, "York Place", turn = -14),
  text(-3.18672, 55.95586, "Leith Street", anchor = "end"), text(-3.18790, 55.95704, "Broughton St", turn = 52),
  text(-3.18690, 55.95692, "Picardy Place", turn = -17),
  text(-3.18566, 55.95620, "Omni Centre", class = "place"), text(-3.18778, 55.95590, "St Mary's Cathedral", class = "place minor"),
  text(-3.18716, 55.95579, "St James Quarter", class = "place minor"), text(-3.18728, 55.95603, "Little King St", class = "street minor", turn = -32),
  text(-3.18690, 55.95668, "Tram stop", class = "place minor", turn = -14),
  badge(-3.18566, 55.95649, "57%", "passed the counter", "var(--ed-s1)", 4),
  badge(-3.18752, 55.95632, "26%", c("to or from York Place,", "not passing the counter"), "var(--ed-highlight)", 0),
  badge(-3.18650, 55.95730, "17%", c("on the road,", "not passing the counter"), "var(--ed-harm)", 4),
  sprintf('<circle class="counter" cx="%.1f" cy="%.1f" r="4.5"/>', px(counter[1]), py(counter[2])),
  sprintf('<line class="leader" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"/>', px(counter[1]) + 4.5, py(counter[2]), px(-3.18590), py(counter[2])),
  text(-3.18587, counter[2] - 0.000025, "Counter", class = "name", anchor = "start"),
  "</svg>")
writeLines(svg, "projects/picardy/data/count_map.svg", useBytes = TRUE)
