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
fps <- 30; ride <- 3; run <- 14; hold <- 3                          # seconds: to cross, of arrivals, still at the end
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
riders <- do.call(rbind, lapply(ids, function(w) data.frame(way = w, start = runif(count[[w]], 0, run),
  speed = longest / ride * runif(count[[w]], 0.8, 1.25), off = rnorm(count[[w]], -2.6, 0.7))))
# the moment each rider on a counted route goes past the counter
passed <- unlist(lapply(names(group)[group == "counter"], function(w) {
  l <- lines_[[w]]; gap <- (l$x - px(counter[1]))^2 + (l$y - py(counter[2]))^2; stopifnot(min(gap) < 100)
  r <- riders[riders$way == w, ]; r$start + l$s[which.min(gap)] / r$speed
}))
stopifnot(length(passed) == day$count)
finish <- max(riders$start + longest / riders$speed)

# ---- weather, stylised: each kind has its own tint; rain and snow in proportion to the fall; all drift with the wind ----
if (!is.null(wx)) {
  toward <- (wx$from + 180) * pi / 180; wind <- c(sin(toward), -cos(toward))      # screen y points down
  snow <- grepl("snow", wx$sky); wet <- !snow && wx$rain > 0
  many <- if (snow) 250 else if (wet) min(700, round(50 + 45 * wx$rain)) else 0
  drops <- data.frame(x = runif(many, 0, width), y = runif(many, 0, height))
  # a light grey-blue when it is dull; no wash on sunny days
  tint <- if (grepl("sunny", wx$sky)) NA else if (wx$sky == "fog") "#FFFFFF99" else if (snow) "#76767630" else
          if (wx$sky %in% c("cloudy", "drizzle")) "#7676761C" else "#76767638"
}
draw_weather <- function(t) {
  if (is.null(wx)) return(invisible())
  rect(0, 0, width, height, col = tint, border = NA)
  move <- function(p, speed, fall) list(x = (p$x + t * speed * wind[1]) %% width, y = (p$y + t * (speed * wind[2] + fall)) %% height)
  if (!nrow(drops)) return(invisible())
  if (snow) {
    r <- move(drops, wx$wind, 28)
    points(r$x, r$y, pch = 16, cex = 1.5, col = "#FFFFFFEE")
  } else {
    r <- move(drops, wx$wind * 3, 170)
    vx <- wx$wind * 3 * wind[1]; vy <- wx$wind * 3 * wind[2] + 170; v <- sqrt(vx^2 + vy^2)
    long <- if (wx$sky == "drizzle") 6 else 11
    segments(r$x, r$y, r$x - long * vx / v, r$y - long * vy / v, col = "#155F8388", lwd = 3.5)
  }
}
# ---- design: header and footer on paper, map between them, nothing written over the riders ----
# Bluesky serves video at 720 pixels wide at most, and often 360: keep type, dots and lines large
paper <- ed_colours$light$page; ink <- ed_colours$light$text; muted <- pal[["charcoal"]]; rule <- ed_colours$light$panel
# Georgia on Windows; on GitHub the workflow installs Caladea
serif <- c(intersect(c("Georgia", "Caladea", "DejaVu Serif"), systemfonts::system_fonts()$family), "serif")[1]; sans <- "sans"
# Source Sans, the site's text face, copied into fonts/SourceSans
source_sans <- function(x) file.path("fonts/SourceSans", x)
if (file.exists(source_sans("SourceSansPro.ttf"))) {
  systemfonts::register_font("Source Sans edtiss", plain = source_sans("SourceSansPro.ttf"), bold = source_sans("SourceSansProBold.ttf"))
  sans <- "Source Sans edtiss"
}
size <- 1080; k <- size / width; H <- 2 * round(height * k / 2); head_px <- 170; foot_px <- 214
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
shapes(green, "#8A904533"); shapes(plaza, "#D6D6CE66"); shapes(land, rule)
strokes(foot, rule, 0.9); strokes(road, pal[["white"]], 6.5); strokes(tram, "#76767666", 0.9); strokes(lane, "#5B8FA866", 3.4)
label <- function(lon, lat, t, turn = 0) text(px(lon), py(lat), toupper(t), srt = -turn, cex = 30 / 12, col = muted, font = 2, family = sans)
label(-3.18548, 55.95722, "Leith Walk", -40); label(-3.18786, 55.95650, "York Place", -14)
label(-3.18712, 55.95574, "Leith Street"); label(-3.18690, 55.95694, "Picardy Place", -17)
label(-3.18560, 55.95622, "Omni Centre"); label(-3.18797, 55.95712, "Broughton St", 52)
invisible(dev.off())
bg <- png::readPNG(file.path(out, "background.png"), native = TRUE)

fmt <- function(x) format(round(x), big.mark = ",", trim = TRUE)
date_text <- paste(format(day$date, "%A"), as.integer(format(day$date, "%d")), format(day$date, "%B %Y"))
# the site's icon (assets/castle.svg), drawn in frame pixels with its top left corner at x, y
castle <- function(x, y, size) {
  u <- size / 64; edge <- "#2b3138"
  part <- function(px_, py_, fill) polygon(X(x + px_ * u), Y(y + py_ * u), col = fill, border = edge, lwd = 2)
  tower <- c(4, 4, 8, 8, 11, 11, 15, 15, 18, 18, 22, 22); tops <- c(46, 20, 20, 25, 25, 20, 20, 25, 25, 20, 20, 46)
  part(tower, tops, pal[["maroon"]]); part(tower + 38, tops, pal[["blue"]])
  part(c(22, 22, 26, 26, 30, 30, 34, 34, 38, 38, 42, 42), c(46, 6, 6, 11, 11, 6, 6, 11, 11, 6, 6, 46), pal[["yellow"]])
  part(c(3, 3, 9, 9, 15, 15, 21, 21, 29, 29, 35, 35, 43, 43, 49, 49, 55, 55, 61, 61),
       c(60, 42, 42, 46, 46, 42, 42, 46, 46, 42, 42, 46, 46, 42, 42, 46, 46, 42, 42, 60), pal[["grey"]])
  slit <- function(left, right, foot, top) { a <- seq(pi, 0, length.out = 20); r <- (right - left) / 2
    part(c(left, left + r - r * -cos(a), right), c(foot, top + r - r * sin(a), foot), edge) }
  slit(9.5, 13.1, 38, 30); slit(50.9, 54.5, 38, 30); slit(29.8, 34.2, 28, 18); slit(26, 38, 60, 48)
}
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
    points(x - sin(h) * r$off[on], y + cos(h) * r$off[on], pch = 16, cex = 1.75, col = col[[group[[w]]]])   # negative offset = keeping left
  }
  points(px(counter[1]), py(counter[2]), pch = 21, cex = 4, lwd = 6, bg = paper, col = ink)

  # header and footer cover anything that has strayed off the map
  rect(0, top, width, 0, col = paper, border = NA); rect(0, height, width, bottom, col = paper, border = NA)
  stroke(0, head_px, size, head_px, rule, 1.5); stroke(0, head_px + H, size, head_px + H, rule, 1.5)
  castle(30, 22, 72)
  say(116, 80, "Cycling past the Omni Centre", 52, face = 2, family = serif)
  say(36, 138, date_text, 38, muted)
  if (!is.null(wx)) {
    temp <- paste0(round(wx$low), if (wx$low < 0) " to " else "\u2013", round(wx$high), "\u00b0C")
    say(size - 36, 140, temp, 40, side = 1)
    icon(size - 36 - strwidth(temp, cex = 40 / 12, family = sans) * k - 52, 126)
  }
  base <- head_px + H
  say(36, base + 100, fmt(sum(passed <= t)), 104, col[["counter"]], face = 2)
  say(40, base + 146, "passed the counter", 34, muted)
  key <- function(y, colour, label) { points(X(544), Y(y - 11), pch = 16, cex = 2.8, col = colour); say(574, y, label, 34) }
  key(base + 52, col[["counter"]], "Past the counter")
  key(base + 100, col[["york"]], paste0("York Place lane, around ", fmt(round(n[["york"]], -1))))
  key(base + 148, col[["road"]], paste0("On the road, around ", fmt(round(n[["road"]], -1))))
  say(36, base + 194, "Routes are estimates. Cycling Scotland, Open-Meteo, \u00a9 OpenStreetMap.", 24, muted)
  say(size - 36, base + 194, "@edtiss", 24, ink, face = 2, side = 1)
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
