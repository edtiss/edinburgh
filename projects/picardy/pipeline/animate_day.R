# Test animation: one day's cyclists moving across the top of Leith Walk, split by the hand count of
# 5 September 2024, with that day's weather. One dot is one cyclist. Streets from OpenStreetMap.
# Run from the repository root:
#   Rscript projects/picardy/pipeline/animate_day.R          (add "still" for a single frame)
# Writes projects/picardy/animation/. @edtiss
still <- "still" %in% commandArgs(TRUE)
source("projects/picardy/pipeline/weather.R")

# geometry and the three traced flows, taken from the page's map script (everything before it writes the SVG)
src <- readLines("projects/picardy/pipeline/count_map.R", encoding = "UTF-8")
eval(parse(text = src[seq_len(grep("^svg <- paste0", src) - 1)], encoding = "UTF-8"))
rm(text)   # the map script has its own SVG text(); the frames need the drawing one

url <- paste0("https://api.usmart.ai/org/d1b773fa-d2bd-4830-b399-ecfd18e832f3/5421f510-69b1-4deb-a319-135289598388/",
              "latest/urql?limit(10000,0)&sort(-startTime)&eq(location,Edinburgh%2C%20Picardy%20Place)")
raw <- jsonlite::fromJSON(httr::content(httr::GET(url, httr::timeout(120)), as = "text", encoding = "UTF-8"))
d <- data.frame(date = as.Date(substr(raw$startTime, 1, 10)), count = raw$count)[raw$class == "cycle" & raw$count > 0, ]
# the newest day, or the one post_bluesky.R asks for when an earlier record takes the headline
wanted <- Sys.getenv("OMNI_DATE")
day <- if (nzchar(wanted)) d[d$date == as.Date(wanted), ][1, ] else d[which.max(d$date), ]
stopifnot(!is.na(day$count))
wx <- day_weather(day$date)

# the day hour by hour, from the same counter (the endpoint pull_hourly.R uses). Times are clock times.
hourly <- tryCatch({
  r <- httr::POST("https://umove.usmart.ai/api/cycle/hourly-data", httr::timeout(120), encode = "json",
                  body = list(mode = list("cycle"), area = list(), provider = list(), siteID = list("EDH0280"),
                              fillSmallGaps = "", year = format(day$date, "%Y")))
  x <- jsonlite::fromJSON(httr::content(r, as = "text", encoding = "UTF-8"))
  t <- as.POSIXct(x$date / 1000, origin = "1970-01-01", tz = "UTC")
  i <- format(t, "%Y-%m-%d", tz = "UTC") == format(day$date)
  v <- tapply(x$value[i], factor(as.integer(format(t[i], "%H", tz = "UTC")), levels = 0:23), sum, default = 0)
  if (sum(v) > 0) as.vector(v)
}, error = function(e) NULL)
clock <- !is.null(hourly)                                            # without the hours, no clock is shown
if (!clock) { message("No hourly counts; spreading the day evenly."); hourly <- c(rep(0, 6), rep(1, 18)) }
# the hours scaled to the daily total (they normally match exactly)
hourly <- diff(c(0, round(cumsum(hourly) * day$count / sum(hourly))))
source("R/colours.R")                                                # the site's colours
col <- c(counter = pal[["blue"]], york = pal[["yellow"]], road = pal[["maroon"]])

pts <- function(p) lapply(p, function(s) matrix(as.numeric(unlist(strsplit(sub("Z$", "", sub("^M", "", s)), "[L ]"))), ncol = 2, byrow = TRUE))

# ---- routes: shortest way along OSM streets, strongly preferring the traced flow ----
ways <- Filter(function(e) e$type == "way" && !is.null(e$tags$highway) && !isTRUE(e$tags$highway == "steps"), j$elements)
edges <- do.call(rbind, lapply(ways, function(e) {
  g <- xy(e); x <- px(g$lon); y <- py(g$lat); m <- length(x); if (m < 2) return(NULL)
  carriageway <- isTRUE(e$tags$highway %in% c("primary", "secondary", "tertiary", "trunk", "unclassified", "residential", "service"))
  f <- data.frame(x1 = x[-m], y1 = y[-m], x2 = x[-1], y2 = y[-1], road = carriageway, cyc = is_cycle(e$tags))
  b <- data.frame(x1 = f$x2, y1 = f$y2, x2 = f$x1, y2 = f$y1, road = f$road, cyc = f$cyc)
  rbind(f, b)   # stylised: both directions follow the line drawn on the hand count map
}))
key <- function(x, y) sprintf("%.1f %.1f", x, y)
edges$a <- key(edges$x1, edges$y1); edges$b <- key(edges$x2, edges$y2)
edges$len <- sqrt((edges$x2 - edges$x1)^2 + (edges$y2 - edges$y1)^2)
nodes <- unique(rbind(data.frame(k = edges$a, x = edges$x1, y = edges$y1), data.frame(k = edges$b, x = edges$x2, y = edges$y2)))
nodes <- nodes[!duplicated(nodes$k), ]

near_flow <- function(flow) {
  f <- do.call(rbind, pts(flow)); mx <- (edges$x1 + edges$x2) / 2; my <- (edges$y1 + edges$y2) / 2
  vapply(seq_along(mx), function(i) min((f[, 1] - mx[i])^2 + (f[, 2] - my[i])^2) < 9, TRUE)
}
nearest <- function(lon, lat, ok) { s <- nodes[nodes$k %in% ok, ]; s$k[which.min((s$x - px(lon))^2 + (s$y - py(lat))^2)] }
shortest <- function(from, to, cost) {
  dist <- setNames(rep(Inf, nrow(nodes)), nodes$k); prev <- setNames(rep(NA_character_, nrow(nodes)), nodes$k)
  done <- setNames(rep(FALSE, nrow(nodes)), nodes$k); dist[from] <- 0
  out <- split(seq_len(nrow(edges)), edges$a)
  repeat {
    open <- which(!done & is.finite(dist)); if (!length(open)) stop("no route")
    u <- nodes$k[open[which.min(dist[open])]]; if (u == to) break
    done[u] <- TRUE
    for (i in out[[u]]) { v <- edges$b[i]; nd <- dist[[u]] + cost[i]; if (nd < dist[[v]]) { dist[v] <- nd; prev[v] <- u } }
  }
  path <- to; while (path[1] != from) path <- c(prev[[path[1]]], path)
  as.matrix(nodes[match(path, nodes$k), c("x", "y")])
}
route_between <- function(flow, a, b, roads_only = FALSE) {
  cost <- edges$len * ifelse(near_flow(flow), 1, 6)
  if (roads_only) cost[!edges$road] <- cost[!edges$road] * 50
  ok <- if (roads_only) edges$a[edges$road] else edges$a[edges$cyc]
  shortest(nearest(a[1], a[2], ok), nearest(b[1], b[2], ok), cost)
}
source("projects/picardy/pipeline/junction_routes.R", local = TRUE, encoding = "UTF-8")

# ---- one dot per cyclist ----
set.seed(1)
fps <- 30; ride <- 3; per_hour <- 1; hold <- 3; first <- 6          # seconds to cross, per hour, still at the end; from 6am
along <- function(m) {
  s <- c(0, cumsum(sqrt(rowSums(diff(m)^2)))); keep <- !duplicated(s)
  list(s = s[keep], x = m[keep, 1], y = m[keep, 2])
}
# share of all cyclists at the junction, %, by route number on the diagram; 1, 3 and 6a pass the counter
share <- c("1" = 32, "2" = 13, "3" = 2, "4" = 6, "5" = 0.5, "6a" = 14.5, "6b" = 14.5, "7" = 2, "8a" = 13, "8b" = 2.5)
group <- c("1" = "counter", "2" = "york", "3" = "counter", "4" = "road", "5" = "road", "6a" = "counter",
           "6b" = "road", "7" = "road", "8a" = "york", "8b" = "road")
ids <- sub(" .*", "", vapply(moves, `[[`, "", 1))
lines_ <- setNames(lapply(moves, function(m) along(m[[3]])), ids)
# the counter total fixes the scale; half of Leith Street to Leith Walk riders go round on the road (6b)
counted <- sum(share[group[names(share)] == "counter"])
count <- setNames(round(day$count * share / counted), names(share))
count[["1"]] <- day$count - count[["3"]] - count[["6a"]]          # the counter total is exact
n <- vapply(c(york = "york", road = "road"), function(g) sum(count[names(group)[group == g]]), 0)
longest <- max(vapply(lines_, function(l) max(l$s), 0))
# each rider gets an hour of the day. Riders who pass the counter take exactly the counted hours; the rest follow
# the same pattern. Those before 6am are not drawn but are already on the counter when the clock starts.
pool <- rep(0:23, hourly)[sample.int(day$count)]
counter_ids <- ids[group[ids] == "counter"]
when <- split(pool, rep(factor(counter_ids, counter_ids), count[counter_ids]))
riders <- do.call(rbind, lapply(ids, function(w) {
  h <- if (group[[w]] == "counter") when[[w]] else sample(0:23, count[[w]], replace = TRUE, prob = hourly)
  h <- h[h >= first]; m <- length(h); l <- lines_[[w]]
  speed <- longest / ride * runif(m, 0.8, 1.25)
  # the point on the route that happens at the rider's time: the counter, or else half way
  mark <- if (group[[w]] == "counter") l$s[which.min((l$x - px(counter[1]))^2 + (l$y - py(counter[2]))^2)] else max(l$s) / 2
  at <- (h - first + runif(m)) * per_hour
  data.frame(way = rep(w, m), start = at - mark / speed, speed = speed, off = rnorm(m, -2.6, 0.7), at = at)
}))
passed <- riders$at[riders$way %in% counter_ids]
before <- sum(hourly[seq_len(first)])
stopifnot(before + length(passed) == day$count)
finish <- max((24 - first) * per_hour, riders$start + longest / riders$speed)

# ---- weather, stylised: rain and snow in proportion to the fall, drifting with the wind; no wash over the map ----
if (!is.null(wx)) {
  toward <- (wx$from + 180) * pi / 180; wind <- c(sin(toward), -cos(toward))      # screen y points down
  snow <- grepl("snow", wx$sky); wet <- !snow && wx$rain > 0
  many <- if (snow) 90 else if (wet) min(180, round(20 + 12 * wx$rain)) else 0
  drops <- data.frame(x = runif(many, 0, width), y = runif(many, 0, height))
}
draw_weather <- function(t) {
  if (is.null(wx)) return(invisible())
  move <- function(p, speed, fall) list(x = (p$x + t * speed * wind[1]) %% width, y = (p$y + t * (speed * wind[2] + fall)) %% height)
  if (!nrow(drops)) return(invisible())
  if (snow) {
    r <- move(drops, wx$wind, 28)
    points(r$x, r$y, pch = 16, cex = 1.5, col = "#5B8FA8AA")
  } else {
    r <- move(drops, wx$wind * 3, 170)
    vx <- wx$wind * 3 * wind[1]; vy <- wx$wind * 3 * wind[2] + 170; v <- sqrt(vx^2 + vy^2)
    long <- if (wx$sky == "drizzle") 6 else 11
    segments(r$x, r$y, r$x - long * vx / v, r$y - long * vy / v, col = "#155F8344", lwd = 2.5)
  }
}
# ---- design: header and footer on paper, map between them, nothing written over the riders ----
# Bluesky serves video at 720 pixels wide at most, and often 360: keep type, dots and lines large
# the video is on plain white with neutral greys, not the site's off-white
paper <- pal[["white"]]; ink <- ed_colours$light$text; muted <- pal[["charcoal"]]; rule <- "#E4E4E4"
sans <- "sans"
# Source Sans, the site's text face, copied into fonts/SourceSans
source_sans <- function(x) file.path("fonts/SourceSans", x)
if (file.exists(source_sans("SourceSansPro.ttf"))) {
  systemfonts::register_font("Source Sans edtiss", plain = source_sans("SourceSansPro.ttf"), bold = source_sans("SourceSansProBold.ttf"))
  sans <- "Source Sans edtiss"
}
size <- 1080; k <- size / width; H <- 2 * round(height * k / 2); head_px <- 170; foot_px <- 368
top <- -head_px / k; bottom <- height + foot_px / k
out <- "projects/picardy/animation"
dir.create(file.path(out, "frames"), recursive = TRUE, showWarnings = FALSE)
open_png <- function(file, from = 0, to = height, px_high = H) {
  ragg::agg_png(file, width = size, height = px_high, background = paper, res = 72)
  par(mar = c(0, 0, 0, 0), xaxs = "i", yaxs = "i", lend = "round", ljoin = "round", family = sans)
  plot.new(); plot.window(c(0, width), c(to, from))
}
# positions and type sizes below are in pixels of the finished frame; y counts from the top of the frame
X <- function(p) p / k
Y <- function(p) top + p / k
say <- function(x, y, label, px, colour = ink, face = 1, family = sans, side = 0)
  text(X(x), Y(y), label, adj = c(side, 0), cex = px / 12, col = colour, font = face, family = family)

# line icons, drawn on one grid with one stroke weight
cloud <- function(cx, cy, r, colour, fill = paper) {                  # cx, cy, r in pixels
  parts <- list(c(-0.9, 0.3, 0.7), c(-0.1, -0.3, 1), c(1, 0.2, 0.8))
  a <- seq(0, 2 * pi, length.out = 240)
  p <- do.call(rbind, lapply(seq_along(parts), function(i) {
    q <- parts[[i]]; m <- cbind(q[1] + q[3] * cos(a), q[2] + q[3] * sin(a))
    hidden <- Reduce(`|`, lapply(parts[-i], function(o) (m[, 1] - o[1])^2 + (m[, 2] - o[2])^2 < o[3]^2 - 1e-6))
    m[!hidden & m[, 2] <= 1 & !(m[, 1] > -0.9 & m[, 1] < 1 & m[, 2] > 0.3), ]
  }))
  p <- rbind(p, cbind(seq(-0.9, 1, length.out = 40), 1))
  p <- p[order(atan2(p[, 2] - 0.2, p[, 1])), ]
  polygon(X(cx + r * p[, 1]), Y(cy + r * p[, 2]), col = fill, border = colour, lwd = 4.5)
}
stroke <- function(x1, y1, x2, y2, colour, w = 4.5) segments(X(x1), Y(y1), X(x2), Y(y2), col = colour, lwd = w)
sun <- function(cx, cy, r) {
  a <- seq(0, 7) * pi / 4
  stroke(cx + 1.55 * r * cos(a), cy + 1.55 * r * sin(a), cx + 2.05 * r * cos(a), cy + 2.05 * r * sin(a), pal[["yellow"]])
  symbols(X(cx), Y(cy), circles = X(r), add = TRUE, inches = FALSE, fg = pal[["yellow"]], bg = paper, lwd = 4.5)
}
icon <- function(cx, cy) {
  grey <- pal[["grey"]]; blue <- pal[["blue"]]
  if (wx$sky == "sunny") return(sun(cx, cy, 17))
  if (wx$sky == "sunny spells") { sun(cx + 12, cy - 11, 13); return(cloud(cx - 5, cy + 8, 22, grey)) }
  if (wx$sky == "fog") { cloud(cx, cy - 9, 21, grey)
    return(stroke(cx - c(30, 22), cy + c(21, 32), cx + c(26, 32), cy + c(21, 32), grey)) }
  cloud(cx, cy - 8, 23, grey)
  if (grepl("snow", wx$sky)) for (d in c(-20, 0, 20)) for (a in c(0, pi / 3, 2 * pi / 3))
    stroke(cx + d - 6 * cos(a), cy + 28 - 6 * sin(a), cx + d + 6 * cos(a), cy + 28 + 6 * sin(a), blue, 2.5)
  else if (wx$rain > 0) stroke(cx + c(-15, 2, 19), cy + 22, cx + c(-20, -3, 14), cy + 35, blue)
}

# ---- background map, drawn once ----
open_png(file.path(out, "background.png"))
shapes <- function(p, fill) for (m in pts(p)) polygon(m, col = fill, border = NA)
strokes <- function(p, colour, w) for (m in pts(p)) lines(m, col = colour, lwd = w * k * 0.75)
rect(0, 0, width, height, col = paper, border = NA)
# only buildings, streets and cycle lanes: no greenery, pavements or tram lines
shapes(land, "#EFEFEF")
strokes(road, "#F4F4F4", 6.5); strokes(lane, "#5B8FA844", 3.4)
label <- function(lon, lat, t, turn = 0) text(px(lon), py(lat), toupper(t), srt = -turn, cex = 23 / 12, col = "#58593FB0", font = 1, family = sans)
label(-3.18548, 55.95722, "Leith Walk", -40); label(-3.18786, 55.95650, "York Place", -14)
label(-3.18712, 55.95574, "Leith Street")
label(-3.18560, 55.95622, "Omni Centre")
invisible(dev.off())
bg <- png::readPNG(file.path(out, "background.png"), native = TRUE)

fmt <- function(x) format(round(x), big.mark = ",", trim = TRUE)
date_text <- paste(format(day$date, "%A"), as.integer(format(day$date, "%d")), format(day$date, "%B %Y"))
frame <- function(t, file) {
  open_png(file, top, bottom, head_px + H + foot_px)
  rasterImage(bg, 0, height, width, 0)
  draw_weather(t)
  for (w in ids) {
    r <- riders[riders$way == w, ]; l <- lines_[[w]]
    at <- (t - r$start) * r$speed; on <- at >= 0 & at <= max(l$s); if (!any(on)) next
    x <- approx(l$s, l$x, at[on])$y; y <- approx(l$s, l$y, at[on])$y
    a <- pmax(at[on] - 1, 0); b <- pmin(at[on] + 1, max(l$s))
    h <- atan2(approx(l$s, l$y, b)$y - approx(l$s, l$y, a)$y, approx(l$s, l$x, b)$y - approx(l$s, l$x, a)$y)
    points(x - sin(h) * r$off[on], y + cos(h) * r$off[on], pch = 16, cex = 1.55, col = col[[group[[w]]]])   # negative offset = keeping left
  }
  points(px(counter[1]), py(counter[2]), pch = 21, cex = 3.4, lwd = 5, bg = paper, col = ink)

  # header and footer cover anything that has strayed off the map
  rect(0, top, width, 0, col = paper, border = NA); rect(0, height, width, bottom, col = paper, border = NA)
  say(48, 82, "Cycling past the Omni Centre", 50, face = 2)
  say(48, 130, date_text, 30, muted)
  if (!is.null(wx)) {
    temp <- paste0(round(wx$low), if (wx$low < 0) " to " else "\u2013", round(wx$high), "\u00b0C")
    say(size - 48, 130, temp, 30, muted, side = 1)
    icon(size - 48 - strwidth(temp, cex = 30 / 12, family = sans) * k - 56, 108)
  }
  # over the map's empty corners: the day's total, bottom right, and the key, bottom left
  base <- head_px + H
  panel <- function(x1, y1, x2, y2) rect(X(x1), Y(y2), X(x2), Y(y1), col = "#FFFFFFF2", border = NA)
  panel(836, base - 126, size - 24, base - 24)
  say(size - 48, base - 68, fmt(before + sum(passed <= t)), 60, col[["counter"]], face = 2, side = 1)
  say(size - 48, base - 40, "cyclists counted", 21, muted, side = 1)
  panel(24, base - 176, 356, base - 24)
  key <- function(y, colour, label) { points(X(52), Y(y - 9), pch = 16, cex = 1.9, col = colour); say(74, y, label, 25) }
  key(base - 134, col[["counter"]], "Counted")
  key(base - 94, col[["york"]], "York Place (estimate)")
  key(base - 54, col[["road"]], "Road (estimate)")

  # the day, hour by hour, across the full width: one dot for each counted rider, flashing as they pass
  if (clock) {
    x0 <- 48; x1 <- size - 48; y1 <- base + 282; tall <- 200
    hours <- hourly[(first + 1):24]; peak <- max(1, hours)
    per_row <- max(2, ceiling(peak / 30)); pitch <- min(6.6, tall / ceiling(peak / per_row))
    wide <- (x1 - x0) / (24 - first)                                   # one hour
    gx <- function(h) x0 + wide * (h - first)
    say(x0, base + 48, "Counted each hour", 30, face = 2)
    stroke(x0, y1, x1, y1, rule, 2)
    for (h in c(6, 9, 12, 15, 18, 21, 24))
      say(gx(h), y1 + 32, sprintf("%02d:00", h %% 24), 22, muted, side = (h - first) / (24 - first))
    at <- sort(passed); at <- at[at <= t]
    if (length(at)) {
      hr <- floor(at / per_hour); i <- ave(at, hr, FUN = seq_along) - 1   # hour, and place in that hour's stack
      dx <- gx(first + hr) + wide / 2 + min(5.6, 0.82 * wide / per_row) * (i %% per_row - (per_row - 1) / 2)
      dy <- y1 - pitch * (i %/% per_row + 0.7)
      new <- pmax(0, 1 - (t - at) / 0.35)                                # 1 as the rider passes, fading to 0
      points(X(dx), Y(dy), pch = 16, cex = 0.62, col = col[["counter"]])
      on <- new > 0
      if (any(on)) points(X(dx[on]), Y(dy[on]), pch = 16, cex = 0.62 + 1.3 * new[on],
                          col = grDevices::adjustcolor(pal[["blue_light"]], 0.7))
    }
  }

  say(48, base + 350, "Routes are estimates. Cycling Scotland, Open-Meteo, \u00a9 OpenStreetMap.", 19, muted)
  say(size - 48, base + 350, "@edtiss", 25, ink, face = 2, side = 1)
  invisible(dev.off())
}

if (still) {
  frame(8, file.path(out, "still.png"))
} else {
  times <- c(seq(0, finish, 1 / fps), rep(finish, hold * fps))
  files <- file.path(out, "frames", sprintf("%04d.png", seq_along(times)))
  for (i in seq_along(times)) frame(times[i], files[i])
  av::av_encode_video(files, file.path(out, "omni_day.mp4"), framerate = fps, vfilter = "format=yuv420p", verbose = FALSE)
  unlink(file.path(out, "frames"), recursive = TRUE)
}
unlink(file.path(out, "background.png"))
cat("cyclists drawn:", paste(names(n), n, collapse = ", "), "\n")
