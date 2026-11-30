# The data behind the three Medium article charts, for the website to draw.
# Run from the repository root:
#   source("projects/commuting/pipeline/article_data_site.R")
# Only reads the analysis repo (edtiss/edinburgh-commuting, cache/article_chart_data.rds,
# made by its script 03). The grouping and square counts follow its 06_article_charts.R.
# Writes commute_waffle.csv, commute_sankey.csv, commute_roads.csv and switch_map.svg
# to projects/commuting/data.
# @edtiss
local({
  suppressPackageStartupMessages({library(dplyr); library(readr); library(sf)})
  src <- "E:/emtis/Documents/R code/on GitHub/edinburgh_commuting"
  out <- "projects/commuting/data"
  d <- readRDS(file.path(src, "cache/article_chart_data.rds"))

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

  # 1b. the same switch as flows, now -> could, for the Sankey diagram. Only car
  # commutes move, so where they go is the gap between "now" and "could". Run the
  # analysis's own possible_for() on drivers alone to split them from passengers
  # and others (cache/shared_for_cycle_rail.rds, made by its script 02)
  suppressPackageStartupMessages({library(tidyr); library(purrr)})
  s <- list2env(readRDS(file.path(src, "cache/shared_for_cycle_rail.rds")))
  environment(s$keep_share) <- s; environment(s$possible_for) <- s
  could <- function(count) suppressMessages(s$possible_for("City of Edinburgh", "Edinburgh", adjust = TRUE, inside = s$wb, count = count)) %>%
    group_by(to = as.character(mode)) %>% summarise(n = sum(n))
  all_could <- could("commuters"); drivers <- could("drivers")
  stopifnot(abs(sum(all_could$n) - sum(d$direct$n)) < 1)      # the same people as the waffle
  now <- d$now %>% group_by(mode = as.character(mode)) %>% summarise(n = sum(n))
  stay <- now %>% filter(!mode %in% c("Drive", "Car passenger", "Other")) %>% transmute(from = mode, to = mode, n)
  moved <- all_could %>% left_join(stay %>% select(to, kept = n), by = "to") %>%
    transmute(to, all = n - coalesce(kept, 0)) %>%             # everyone who was in a car, by where they go
    left_join(drivers %>% rename(drive = n), by = "to") %>% mutate(drive = coalesce(drive, 0))
  sankey <- bind_rows(stay,
                      moved %>% transmute(from = "Drive", to, n = drive),
                      moved %>% transmute(from = "Passenger or other", to, n = all - drive)) %>%
    # active travel first: walk, then cycle, then public transport, then car.
    # possible_for() already tries walking first; its "Public transport or cycle"
    # commutes are within cycling distance, so they go to cycling. Its "Public
    # transport" ones are all too far to cycle
    mutate(to = recode(to, "Car unavoidable" = "Car", "Public transport or cycle" = "Cycle")) %>%
    group_by(from, to) %>% summarise(n = round(sum(n), 1), .groups = "drop") %>% filter(n > 0.5)
  stopifnot(abs(sum(sankey$n) - sum(now$n)) < 5, all(sankey$n > 0),
            abs(sum(sankey$n[sankey$from == "Drive"]) - now$n[now$mode == "Drive"]) < 5)
  write_csv(sankey, file.path(out, "commute_sankey.csv"))
  print(as.data.frame(sankey))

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
    sprintf('<circle class="b%d" cx="%s" cy="%s" r="%s"><title>%d%% could switch, of about %s car commuters</title></circle>',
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
