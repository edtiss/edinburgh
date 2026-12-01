# 01_ingest.R - raw phone rides -> 20 m road segments with a roughness score
# Run from anywhere: Rscript 01_ingest.R
suppressMessages({library(dplyr); library(readr); library(sf); library(tibble)})
here <- "E:/emtis/Documents/R code/on GitHub/bounce"
osm_file <- "E:/emtis/Documents/R code/on GitHub/ltn/cache/osm.rds"   # OpenStreetMap roads (name, type, surface)
dir.create(file.path(here, "analysis/data"), showWarnings = FALSE)

SEG <- 20          # segment length in metres (same as the RoadBounce report)
MIN_KMH <- 10      # below this the bike is queueing, turning or stopped
MAX_KMH <- 45

# ---- 1. Which files are rides? ------------------------------------------------------------
files <- list.files(here, pattern = "[.]csv$", full.names = TRUE)
info <- tibble(path = files, file = basename(files),
               hash = unname(tools::md5sum(files)),
               first = vapply(files, function(f) readLines(f, n = 2)[2], ""))
rides <- info |>
  filter(grepl("^time,ax,ay,az,Latitude", first)) |>   # the raw phone export; drops the 2024-10-03 aT file
  mutate(copy = grepl("[(][0-9][)]", file)) |>           # "name(1).csv" style duplicates
  arrange(copy, file) |>
  distinct(hash, .keep_all = TRUE) |>                  # identical files kept once
  mutate(ride = sub("[.]csv$", "", file) |> trimws())

# ---- 2. One ride -> table of 20 m segments ------------------------------------------------
to_xy <- function(lon, lat) st_coordinates(st_transform(st_as_sf(data.frame(lon, lat), coords = c("lon", "lat"), crs = 4326), 27700))

# Vertical direction in the phone's own axes: the main direction of vibration, almost identical in all 58 files
# (about 80% of the variance each time; found by principal components on the moving samples).
VERTICAL <- c(0.00, -0.38, 0.925); VERTICAL <- VERTICAL / sqrt(sum(VERTICAL^2))

# ISO 2631-1 Wk weighting for vertical vibration, 0.5 to 12 Hz (above 12 Hz the 30 Hz phones run out of signal)
wk_f <- c(0.5, 0.63, 0.8, 1, 1.25, 1.6, 2, 2.5, 3.15, 4, 5, 6.3, 8, 10, 12.5)
wk_w <- c(0.418, 0.459, 0.477, 0.482, 0.484, 0.494, 0.531, 0.631, 0.804, 0.967, 1.039, 1.054, 1.036, 0.988, 0.902)
wk_filter <- function(x, fs = 50) {
  n <- length(x); x <- x - mean(x)
  f <- (0:(n - 1)) * fs / n; f <- pmin(f, fs - f)               # frequency of each FFT bin, mirrored
  w <- approx(wk_f, wk_w, f, rule = 2)$y; w[f < 0.5 | f > 12] <- 0
  Re(fft(fft(x) * w, inverse = TRUE)) / n
}

process <- function(path, ride) {
  d <- read_csv(path, skip = 1, show_col_types = FALSE, name_repair = "minimal", col_select = 1:7, progress = FALSE)
  names(d) <- c("t", "ax", "ay", "az", "lat", "lon", "spd")
  d <- d |> filter(is.finite(t))

  # GPS fixes: the position only changes when a new fix arrives (about once a second)
  g <- d |> filter(lat != 0, lon != 0)
  g <- g[c(TRUE, diff(g$lat) != 0 | diff(g$lon) != 0), ]
  if (nrow(g) < 20) return(NULL)
  xy <- to_xy(g$lon, g$lat)
  g$x <- xy[, 1]; g$y <- xy[, 2]
  g$chain <- c(0, cumsum(sqrt(diff(g$x)^2 + diff(g$y)^2)))

  # accelerometer on a uniform 50 Hz grid (averaging handles the 900 Hz files, interpolation the 30 Hz ones)
  a <- d |> mutate(k = floor(t * 50)) |> group_by(k) |>
    summarise(ax = mean(ax), ay = mean(ay), az = mean(az), .groups = "drop")
  grid <- tibble(k = min(a$k):max(a$k)) |> left_join(a, by = "k")
  for (v in c("ax", "ay", "az")) grid[[v]] <- approx(grid$k, grid[[v]], grid$k, rule = 2)$y
  grid$t <- grid$k / 50 + 0.01
  # vertical acceleration: the phone sat in the same mount every ride, so one fixed direction is used
  vert <- as.numeric(as.matrix(grid[, c("ax", "ay", "az")]) %*% VERTICAL)
  # ISO 2631-1 vertical frequency weighting (Wk), 0.5 to 12 Hz, applied in the frequency domain
  grid$z <- wk_filter(vert)
  grid$mag2 <- grid$z^2

  # position of every sample (only inside the GPS record)
  grid <- grid |> filter(t >= min(g$t), t <= max(g$t))
  grid$chain <- approx(g$t, g$chain, grid$t)$y
  grid$bin <- floor(grid$chain / SEG)

  bins <- grid |> group_by(bin) |>
    summarise(n = n(), t0 = min(t), t1 = max(t), c0 = min(chain), c1 = max(chain),
              rms = sqrt(mean(mag2)), rmq = mean(mag2^2)^0.25, peak = sqrt(max(mag2)), .groups = "drop") |>
    mutate(kmh = (c1 - c0) / pmax(t1 - t0, 0.01) * 3.6)
  # the segment's end points on the ground
  ch <- g$chain; ok <- !duplicated(ch)
  at <- function(c, v) approx(ch[ok], v[ok], c, rule = 2)$y
  # rms of about 0 means the phone stopped logging for that stretch
  bins |> filter(n >= 25, c1 - c0 >= 0.6 * SEG, kmh >= MIN_KMH, kmh <= MAX_KMH, rms > 0.05) |>
    mutate(ride = ride, chain0 = bin * SEG, chain1 = (bin + 1) * SEG,
           x0 = at(chain0, g$x), y0 = at(chain0, g$y), x1 = at(chain1, g$x), y1 = at(chain1, g$y)) |>
    select(ride, chain0, kmh, n, rms, rmq, peak, x0, y0, x1, y1)
}

seg <- bind_rows(Map(process, rides$path, rides$ride))

# ---- 3. Match each segment to an OpenStreetMap road ---------------------------------------
ways <- readRDS(osm_file)$ways |>
  filter(highway %in% c("motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential", "living_street",
                        "service", "cycleway", "footway", "path", "pedestrian", "track", "busway")) |>
  mutate(has_surface = grepl('"surface"=>"', other_tags, fixed = TRUE),
         surface = ifelse(has_surface, sub('".*', "", sub('.*"surface"=>"', "", other_tags)), NA),
         cyc_lane = grepl('cycleway', other_tags, fixed = TRUE) & grepl('"(lane|track|shared_lane|opposite_lane)"', other_tags)) |>
  select(osm_id, name, highway, surface, cyc_lane) |> st_transform(27700)

mid <- st_as_sf(tibble(x = (seg$x0 + seg$x1) / 2, y = (seg$y0 + seg$y1) / 2), coords = c("x", "y"), crs = 27700)
near <- st_nearest_feature(mid, ways)
dist <- as.numeric(st_distance(mid, ways[near, ], by_element = TRUE))
m <- st_drop_geometry(ways[near, ])
seg <- bind_cols(seg, m) |> mutate(match_m = dist) |>
  mutate(across(c(osm_id, name, highway, surface, cyc_lane), ~ ifelse(match_m > 15, NA, .x)))

# ---- 4. Longitude/latitude for the maps ---------------------------------------------------
p0 <- st_coordinates(st_transform(st_as_sf(seg, coords = c("x0", "y0"), crs = 27700, remove = FALSE), 4326))
p1 <- st_coordinates(st_transform(st_as_sf(seg, coords = c("x1", "y1"), crs = 27700, remove = FALSE), 4326))
seg <- seg |> mutate(lon0 = p0[, 1], lat0 = p0[, 2], lon1 = p1[, 1], lat1 = p1[, 2])

saveRDS(seg, file.path(here, "analysis/data/segments_raw.rds"))
cat(nrow(rides), "rides,", nrow(seg), "segments,", round(nrow(seg) * SEG / 1000), "km\n")
print(seg |> count(ride, sort = TRUE) |> head(5))
print(seg |> count(highway, sort = TRUE)); print(seg |> count(surface, sort = TRUE))
