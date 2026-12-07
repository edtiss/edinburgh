# The data behind the commuting charts, for the website to draw.
# Run from the repository root, after route_commutes.R and rerun_routed.R:
#   source("projects/commuting/pipeline/article_data_site.R")
# Reads the routed version of the article analysis (pipeline/_work/B, made by
# rerun_routed.R). The grouping and square counts follow the analysis's own
# 06_article_charts.R. Writes commute_waffle.csv, commute_sankey.csv,
# commute_roads.csv, switch_map.svg, article_roads.csv and congestion_zone.geojson
# to projects/commuting/data.
# @edtiss
local({
  suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr); library(sf)})
  src <- "projects/commuting/pipeline/_work/B"
  out <- "projects/commuting/data"
  d <- readRDS(file.path(src, "cache/article_chart_data.rds"))
  file.copy(file.path(src, c("outputs/tables/article_roads.csv", "outputs/congestion_zone.geojson")), out, overwrite = TRUE)

  # 1. squares of about 500 commuters, by home area, now and could ----
  modes <- c("Walk", "Cycle", "Public transport or cycle", "Bus, tram or subway", "Train", "Car")
  grp <- function(x) x %>% mutate(mode = as.character(mode), mode = if_else(mode %in% modes, mode, "Car"))
  area <- function(x) paste("From", recode(as.character(x), "Edinburgh, inside the bypass" = "inside the bypass",
    "Edinburgh, outside the bypass" = "the rest of Edinburgh", "Rest of Scotland" = "the rest of Scotland",
    "Scottish Borders" = "the Scottish Borders"))
  w <- bind_rows(grp(d$now) %>% mutate(panel = "Now"), grp(d$direct) %>% mutate(panel = "Could")) %>%
    mutate(council = factor(area(council), levels = unique(area(levels(d$now$council)))), mode = factor(mode, levels = modes)) %>%
    group_by(panel, council, mode) %>% summarise(n = sum(n), .groups = "drop")
  squares <- function(n, total) {          # largest-remainder rounding so each block adds up
    raw <- n / sum(n) * total; sq <- floor(raw); top <- order(raw - sq, decreasing = TRUE)[seq_len(total - sum(sq))]
    sq[top] <- sq[top] + 1; sq }
  size <- w %>% group_by(panel, council) %>% summarise(n = sum(n), .groups = "drop") %>%
    group_by(council) %>% summarise(total = max(1, round(max(n) / 500)))
  w %>% left_join(size, by = "council") %>% group_by(panel, council) %>% mutate(squares = squares(n, first(total))) %>%
    ungroup() %>% select(panel, area = council, mode, squares) %>% write_csv(file.path(out, "commute_waffle.csv"))

  # 1b. the Sankey diagram, now -> could: an ideal case, active travel first.
  # Everyone within walking distance walks; otherwise everyone within cycling
  # distance cycles; otherwise people on public transport stay on it, and car
  # commuters take it where at least 1 in 4 on their route already do; the rest
  # stay in the car. Anyone already walking or cycling further than that carries
  # on. "Within walking / cycling distance" is the share of a home-work pair's
  # routed trips inside the limit (BANDS, from rerun_routed.R); the 1-in-4 rule
  # is the analysis's own. Unlike the article, current bus, train and cycle
  # commuters can move too
  s <- list2env(readRDS(file.path(src, "cache/shared_for_cycle_rail.rds")))
  environment(s$keep_share) <- s
  car_modes <- c("Passenger in car or van", "Motorcycle, scooter or moped", "Taxi or private hire", "Other")
  uplift <- s$rto %>% filter(city == "City of Edinburgh") %>% select(council = LA_Name, uplift)
  f <- s$flows %>%
    filter(s$la_of_iz[d] %in% "City of Edinburgh", o %in% names(s$iz_x)) %>%
    mutate(council = unname(s$la_of_iz[o]),
           Walk = `On foot`, Cycle = Bicycle, Train = Train,
           `Bus, tram or subway` = `Bus, minibus or coach` + `Underground, subway or tram`,
           Drive = `Driving car or van`, `Passenger or other` = rowSums(across(all_of(car_modes))),
           pt = Train + `Bus, tram or subway`,
           pt_share = pt / pmax(pt + Drive + `Passenger or other` - Other, 1e-9),
           train_share = if_else(pt > 0, Train / pt, 0),
           keep = unname(s$keep_share(o, d))) %>%          # drops people with no fixed place of work
    filter(!is.na(council)) %>%
    left_join(uplift, by = "council") %>%
    mutate(weight = keep * coalesce(uplift, 1))
  by_from <- f %>% select(o, d, pt_share, train_share, weight, Walk, Cycle, Train, `Bus, tram or subway`, Drive, `Passenger or other`) %>%
    pivot_longer(Walk:`Passenger or other`, names_to = "from", values_to = "n") %>%
    left_join(s$BANDS, by = c("o", "d")) %>%
    mutate(n = n * weight, Walk_ = coalesce(sw, 0), Cycle_ = coalesce(sc, 0), Far_ = pmax(0, 1 - Walk_ - Cycle_)) %>%
    select(-sw, -sc) %>%
    pivot_longer(c(Walk_, Cycle_, Far_), names_to = "band", values_to = "part") %>% filter(part > 0, n > 0) %>%
    mutate(n = n * part, in_car = from %in% c("Drive", "Passenger or other"),
           to = case_when(band == "Walk_"                       ~ "Walk",
                          from == "Walk"                        ~ "Walk",
                          band == "Cycle_"                      ~ "Cycle",
                          !in_car                               ~ from,
                          pt_share >= s$pt_threshold            ~ "Public transport",
                          TRUE                                  ~ "Car"))
  # car commuters moving to public transport take the route's current bus/train mix
  sankey <- bind_rows(by_from %>% filter(to != "Public transport"),
                      by_from %>% filter(to == "Public transport") %>% mutate(to = "Train", n = n * train_share),
                      by_from %>% filter(to == "Public transport") %>% mutate(to = "Bus, tram or subway", n = n * (1 - train_share))) %>%
    group_by(from, to) %>% summarise(n = round(sum(n), 1), .groups = "drop") %>% filter(n > 0.5)
  # checks: the same people "now" as the waffle, and the same car commutes left
  now <- d$now %>% group_by(mode = recode(as.character(mode), "Car passenger" = "Passenger or other", "Other" = "Passenger or other")) %>%
    summarise(n = sum(n))
  mine <- sankey %>% group_by(mode = from) %>% summarise(mine = sum(n))
  stopifnot(nrow(inner_join(now, mine, by = "mode")) == nrow(now),
            abs(inner_join(now, mine, by = "mode") %>% mutate(gap = n - mine) %>% pull(gap)) < 5,
            abs(sum(sankey$n[sankey$to == "Car"]) - sum(d$direct$n[d$direct$mode == "Car unavoidable"])) < 5)
  write_csv(sankey, file.path(out, "commute_sankey.csv"))
  print(as.data.frame(sankey))
  print(as.data.frame(sankey %>% group_by(to) %>% summarise(n = sum(n)) %>% mutate(share = round(100 * n / sum(n), 1))))

  # 2. avoidable share of commuter car traffic, by road ----
  d$simple_df %>% transmute(order = as.integer(road), road = recode(as.character(road), "City centre (commutes into it)" = "Into the city centre"),
                            avoidable = direct, rest) %>%
    write_csv(file.path(out, "commute_roads.csv"))

  # 3. workplace circles and the possible congestion zone, as a picture the page can recolour ----
  xr <- unname(d$out_box[c(1, 3)]) + c(-8500, 6500)
  lowest <- min(st_bbox(d$circ_sf)[["ymin"]], min(d$lab_out$ly)) - 1500
  yr <- unname(c(lowest, d$out_box[[4]] + 1000))
  W <- 760; k <- W / diff(xr); H <- round(diff(yr) * k)
  px <- function(x) round((x - xr[1]) * k, 1); py <- function(y) round((yr[2] - y) * k, 1)
  path <- function(g) {
    xy <- st_coordinates(g)
    ring <- interaction(as.data.frame(xy[, -(1:2), drop = FALSE]), drop = TRUE)
    paste(vapply(split(seq_len(nrow(xy)), ring), function(i)
      paste0("M", paste(px(xy[i, 1]), py(xy[i, 2]), sep = ",", collapse = "L"), "Z"), ""), collapse = "")
  }
  base <- st_simplify(st_geometry(d$edi_iz), dTolerance = 30, preserveTopology = TRUE)
  circ <- vapply(seq_len(nrow(d$circ_sf)), function(i) {
    bb <- st_bbox(d$circ_sf[i, ]); r <- (bb[["xmax"]] - bb[["xmin"]]) / 2
    sprintf('<circle class="b%d" cx="%s" cy="%s" r="%s"><title>%d%% could switch, of around %s car commuters</title></circle>',
            as.integer(d$circ_sf$bin[i]), px(bb[["xmin"]] + r), py((bb[["ymin"]] + bb[["ymax"]]) / 2), round(r * k, 1),
            as.integer(round(100 * d$circ_sf$share_A[i])), format(round(d$circ_sf$drivers[i], -1), big.mark = ",", trim = TRUE))
  }, "")
  L <- d$lab_out
  anchor <- c("0" = "start", "0.5" = "middle", "1" = "end")
  labs <- vapply(seq_len(nrow(L)), function(i) {
    lines <- strsplit(L$label[i], "\n")[[1]]; x <- px(L$lx[i]); y <- py(L$ly[i]) - (length(lines) - 1) * 8 + 5
    paste0('<line x1="', px(L$x[i]), '" y1="', py(L$y[i]), '" x2="', x, '" y2="', py(L$ly[i]), '"/>',
           '<circle class="pin" cx="', px(L$x[i]), '" cy="', py(L$y[i]), '" r="2.5"/>',
           '<text x="', x, '" y="', y, '" text-anchor="', anchor[[as.character(L$hj[i])]], '">',
           paste0('<tspan x="', x, '" dy="', c(0, rep(16, length(lines) - 1)), '">', gsub("&", "&amp;", lines), "</tspan>", collapse = ""), "</text>")
  }, "")
  writeLines(c(sprintf('<svg class="edc-map" viewBox="0 0 %d %d" role="img" aria-label="Edinburgh workplace areas, coloured by the share of car commuters who could switch, with a possible congestion zone">', W, H),
    paste0('<path class="land" d="', paste(vapply(seq_along(base), function(i) path(base[i]), ""), collapse = ""), '"/>'),
    circ,
    paste0('<path class="zone" d="', path(st_geometry(d$circ_zone)), '"/>'),
    '<g class="labels">', labs, "</g></svg>"), file.path(out, "switch_map.svg"), useBytes = TRUE)
  message("Wrote commute_waffle.csv, commute_roads.csv and switch_map.svg")
})
