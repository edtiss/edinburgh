# The article analysis with routed walking and cycling distances in place of straight lines, and the two
# side by side. Run from the repository root, after route_commutes.R:
#   source("projects/commuting/pipeline/rerun_routed.R")
# Reruns script 03 of edinburgh_commuting on a COPY (that folder is only read): A straight line (a check,
# it reproduces the published figures), B routed with the walk / cycle limits taken from routed distances
# (what the website uses), C routed with the old straight-line limits. Only the walk / cycle test changes.
# Writes to pipeline/_work (not in git) and data/routing_comparison.csv. About 6 minutes a version; a
# finished one is reused (delete its folder in _work to redo it). @edtiss
suppressPackageStartupMessages({library(dplyr); library(tidyr)})
out <- "projects/commuting/pipeline/_work"
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh_commuting"
q <- readRDS(file.path(out, "point_routes.rds"))
s0 <- readRDS(file.path(src, "cache/shared_for_cycle_rail.rds"))
dest <- names(s0$la_of_iz)[s0$la_of_iz == "City of Edinburgh"]
f0 <- s0$flows %>% filter(d %in% dest, o %in% names(s0$iz_x))
old <- c(walk = 2.228909, cycle = 5.177005)
# 70th percentile of current walkers / cyclists; pairs too far apart to route count as longer
p70 <- function(col, mode) {
  x <- q %>% transmute(o, d, km = .data[[col]]) %>% left_join(f0 %>% select(o, d, n = all_of(mode)), by = c("o", "d")) %>% mutate(n = n / 10)
  far <- sum(f0[[mode]]) - sum(x$n)
  x <- x[order(x$km), ]; x$km[which(cumsum(x$n) >= 0.7 * (sum(x$n) + far))[1]]
}
lim <- list(walk = p70("walk_km", "On foot"), safer = p70("cycle_km", "Bicycle"), short = p70("cycle_short_km", "Bicycle"))
cat("routed limits (km):", sprintf("%s %.2f", names(lim), unlist(lim)), "\n")
bands <- function(W, C, col) q %>% group_by(o, d) %>%
  summarise(sw = mean(walk_km <= W), sc = mean(walk_km > W & .data[[col]] <= C), .groups = "drop")
straight <- f0 %>% transmute(o, d, km = ifelse(o == d, 0.9 * s0$iz_r[o], sqrt((s0$iz_x[o] - s0$iz_x[d])^2 + (s0$iz_y[o] - s0$iz_y[d])^2)) / 1000) %>%
  transmute(o, d, sw = as.numeric(km <= old[["walk"]]), sc = as.numeric(km > old[["walk"]] & km <= old[["cycle"]]))
variants <- list(
  A = list(label = "Straight line (published)", W = old[["walk"]], C = old[["cycle"]], b = straight),
  B = list(label = "Routed, new limits", W = lim$walk, C = lim$safer, b = bands(lim$walk, lim$safer, "cycle_km")),
  C = list(label = "Routed, old limits", W = old[["walk"]], C = old[["cycle"]], b = bands(old[["walk"]], old[["cycle"]], "cycle_km")))

swap <- function(x, from, to) { stopifnot(grepl(from, x, fixed = TRUE)); sub(from, to, x, fixed = TRUE) }
# possible_for(): walk / cycle by the share of each pair's points within the limit
code <- readLines(file.path(src, "scripts/02_bypass_analysis.R"))
a <- grep("^possible_for <- function", code); b <- a + which(code[-seq_len(a)] == "}")[1]
fn <- paste(code[a:b], collapse = "\n")
fn <- swap(fn, "  f <- f %>%\n    mutate(car_to = case_when(", paste0(
  "  f <- f %>% left_join(BANDS, by = c(\"o\", \"d\")) %>%\n",
  "    mutate(Walk_ = coalesce(sw, 0), Cycle_ = coalesce(sc, 0), Far_ = pmax(0, 1 - Walk_ - Cycle_)) %>% select(-sw, -sc) %>%\n",
  "    pivot_longer(c(Walk_, Cycle_, Far_), names_to = \"band\", values_to = \"bw\") %>% filter(bw > 1e-9) %>%\n",
  "    mutate(across(c(walk, cycle, pt, bus, train, car), ~ .x * bw))\n",
  "  f <- f %>%\n    mutate(car_to = case_when("))
fn <- swap(fn, "km <= walk_km                           ~ \"Walk\"", "band == \"Walk_\" ~ \"Walk\"")
fn <- swap(fn, "km <= cycle_km & pt_share >= pt_threshold ~", "band != \"Far_\" & pt_share >= pt_threshold ~")
fn <- swap(fn, "km <= cycle_km                          ~ \"Cycle\"", "band != \"Far_\" ~ \"Cycle\"")

# 03: where one home-work pair can now split across categories, split its drivers the same way
helper <- 'split_join <- function(od, cats) {
  w <- cats %>% group_by(o, d, cat) %>% summarise(w = sum(car), .groups = "drop") %>% group_by(o, d) %>%
    mutate(tot = sum(w)) %>% ungroup() %>% filter(tot > 0) %>% transmute(o, d, cat, w = w / tot)
  od %>% left_join(w, by = c("o", "d"), relationship = "many-to-many") %>% mutate(car = car * coalesce(w, 1)) %>%
    select(-w) %>% filter(car > 0)
}'
s3 <- paste(readLines(file.path(src, "scripts/03_cycle_rail_analysis.R"), encoding = "UTF-8"), collapse = "\n")
s3 <- swap(s3, "transmute(o, d, cat = case_when(car_to", "transmute(o, d, car, cat = case_when(car_to")
s3 <- swap(s3, "left_join(cats, by = c(\"o\", \"d\")) %>%", "split_join(cats) %>%")
s3 <- swap(s3, "left_join(select(art_pairs, o, d, cat), by = c(\"o\", \"d\")) %>%", "split_join(art_pairs) %>%")
s3 <- paste(helper, s3, 'saveRDS(list(zp = zp, zone_iz = zone_iz, zone_iz_now = zone_iz_now, art_pairs = art_pairs, art_roads = art_roads), "cache/compare_extra.rds")', sep = "\n")

for (v in names(variants)) {
  box <- file.path(out, v)
  if (file.exists(file.path(box, "cache/compare_extra.rds"))) next
  message("==== ", v, ": ", variants[[v]]$label)
  for (p in c("scripts", "cache", "data/intermediate", "data/raw/boundaries")) dir.create(file.path(box, p), showWarnings = FALSE, recursive = TRUE)
  for (p in c("scripts", "cache", "data/intermediate", "data/raw/boundaries"))
    file.copy(list.files(file.path(src, p), full.names = TRUE), file.path(box, p), recursive = TRUE)
  raw <- list.files(file.path(src, "data/raw"), full.names = TRUE); raw <- raw[!grepl("gpkg$", raw) & !dir.exists(raw)]
  file.copy(raw, file.path(box, "data/raw"))
  dir.create(file.path(box, "outputs"), showWarnings = FALSE)
  unlink(file.path(box, "cache", c("road_options.rds", "article_base.rds", "new_park_ride.rds", "article_chart_data.rds")))
  sh <- s0; env <- new.env(parent = globalenv()); eval(parse(text = fn), env)
  sh$possible_for <- env$possible_for; environment(sh$possible_for) <- globalenv()
  sh$BANDS <- variants[[v]]$b
  saveRDS(sh, file.path(box, "cache/shared_for_cycle_rail.rds"))
  writeLines(s3, file.path(box, "scripts/03_test.R"), useBytes = TRUE)
  old_wd <- setwd(box)
  log <- system2(file.path(R.home("bin"), "Rscript.exe"), c("-e", shQuote('source("scripts/03_test.R", encoding = "UTF-8")', type = "cmd")), stdout = "run.log", stderr = "run.log")
  setwd(old_wd)
  if (log != 0) stop(v, " failed: see ", file.path(box, "run.log"))
}

# ---- the figures side by side ----
car_modes <- c("Driving car or van", "Passenger in car or van", "Motorcycle, scooter or moped", "Taxi or private hire", "Other")
keep_share <- s0$keep_share; environment(keep_share) <- list2env(s0)
up <- s0$rto %>% filter(city == "City of Edinburgh") %>% select(LA_Name, uplift)
base <- f0 %>% mutate(LA_Name = unname(s0$la_of_iz[o]), weight = unname(keep_share(o, d))) %>% left_join(up, by = "LA_Name") %>%
  filter(!is.na(LA_Name)) %>%
  mutate(weight = weight * coalesce(uplift, 1), car = rowSums(across(all_of(car_modes))),
         bt = `Bus, minibus or coach` + `Underground, subway or tram`, pt = bt + Train,
         motorised = pt + car - Other, pt_share = ifelse(motorised > 0, pt / motorised, 0),
         bus_share = ifelse(motorised > 0, bt / motorised, 0), train_share = ifelse(motorised > 0, Train / motorised, 0),
         ptok = pt_share >= s0$pt_threshold)
res <- list()
for (v in names(variants)) {
  box <- file.path(out, v)
  d <- readRDS(file.path(box, "cache/article_chart_data.rds")); x <- readRDS(file.path(box, "cache/compare_extra.rds"))
  zp <- x$zp; zin <- zp %>% filter(d %in% x$zone_iz)      # the road-bounded zone the article quotes
  r <- c("Walking limit, km" = variants[[v]]$W, "Cycling limit, km" = variants[[v]]$C,
         "Car drivers into Edinburgh" = sum(zp$car), "Drivers who could switch" = sum(zp$car[zp$avoid]),
         "Drivers with no alternative" = sum(zp$car[!zp$avoid]), "Drivers who could walk" = sum(zp$car[zp$car_to == "Walk"]),
         "Zone: areas" = length(x$zone_iz), "Zone: drivers into it" = sum(zin$car), "Zone: % who could switch" = 100 * sum(zin$car[zin$avoid]) / sum(zin$car),
         "Zone switchers: % from inside bypass" = 100 * sum(zin$car[zin$avoid & zin$o %in% s0$wb]) / sum(zin$car[zin$avoid]))
  # alternatives for the drivers who could switch (04_alternatives_by_method.R)
  y <- base %>% left_join(variants[[v]]$b, by = c("o", "d")) %>%
    mutate(sw = coalesce(sw, 0), sc = coalesce(sc, 0), drv = `Driving car or van` * weight, avoid = ifelse(ptok, 1, sw + sc))
  alt <- function(z) 100 * sum(y$drv * z) / sum(y$drv * y$avoid)
  r <- c(r, "Switchers who could walk, %" = alt(y$sw), "Switchers who could cycle, %" = alt(y$sw + y$sc),
         "Switchers with public transport, %" = alt(y$ptok), "...bus, %" = alt(y$ptok & y$bus_share >= s0$pt_threshold),
         "...train, %" = alt(y$ptok & y$train_share >= s0$pt_threshold))
  share <- function(t, m) 100 * sum(t$n[as.character(t$mode) %in% m]) / sum(t$n)
  for (m in c("Walk", "Cycle", "Public transport or cycle", "Bus, tram or subway", "Train", "Car unavoidable"))
    r[paste0("Squares chart could: ", sub("Car unavoidable", "Car", m), ", %")] <- share(d$direct, m)
  # the website's ideal case: everyone who could walk does, then cycle, then public transport, then drive
  long <- y %>% transmute(sw, sc, ptok, train_share = ifelse(pt > 0, Train / pt, 0), weight, Walk = `On foot`, Cycle = Bicycle,
                          Train = Train, Bus = bt, Car = car) %>%
    pivot_longer(Walk:Car, names_to = "from", values_to = "n") %>% mutate(n = n * weight, far = 1 - sw - sc)
  tot <- sum(long$n); get <- function(from, v) long[[v]][long$from %in% from]
  walk <- with(long, sum(n * ifelse(from == "Walk", 1, sw)))
  cyc <- with(long, sum(n * ifelse(from == "Walk", 0, ifelse(from == "Cycle", 1 - sw, sc))))
  car <- with(long, sum(n * far * (from == "Car" & !ptok)))
  r <- c(r, "Ideal case: walk, %" = 100 * walk / tot, "Ideal case: cycle, %" = 100 * cyc / tot,
         "Ideal case: public transport, %" = 100 * (tot - walk - cyc - car) / tot, "Ideal case: car, %" = 100 * car / tot)
  # direct (shortest) against safer-street cycle routes, same cycling limit, drivers beyond walking
  W <- variants[[v]]$W; C <- variants[[v]]$C
  if (v == "B") {
    k <- q %>% filter(walk_km > W) %>% group_by(o, d) %>% summarise(direct_only = sum(cycle_short_km <= C & cycle_km > C) / 10,
      both = sum(cycle_km <= C) / 10, .groups = "drop")
    m <- y %>% inner_join(k, by = c("o", "d"))
    ok <- q %>% filter(is.finite(cycle_km), cycle_short_km > 0.5)
    direct <<- c("Safer route length against direct route, median %" = 100 * (median(ok$cycle_km / ok$cycle_short_km) - 1),
                 "Drivers (beyond walking) within the limit on the safer route" = sum(m$drv * m$both),
                 "Drivers within the limit only on the direct route" = sum(m$drv * m$direct_only))
  }
  rd <- x$art_roads
  r <- c(r, setNames(100 * (rd$centre + rd$elsewhere), paste0("Road avoidable, %: ", rd$road)))
  centre <- d$simple_df %>% filter(grepl("City centre", road))
  r <- c(r, "Road avoidable, %: City centre (commutes into it)" = 100 * centre$direct)
  res[[variants[[v]]$label]] <- r
}
tab <- data.frame(Figure = names(res[[1]]), check.names = FALSE)
for (n in names(res)) tab[[n]] <- round(unname(res[[n]][tab$Figure]), ifelse(grepl("km", tab$Figure), 2, 0))
write.csv(tab, file.path(out, "comparison.csv"), row.names = FALSE)
print(tab, right = FALSE, row.names = FALSE)
cat("\nDirect against safer cycle routes (new routed limits):\n"); print(round(direct))
zones <- lapply(setNames(names(variants), sapply(variants, `[[`, "label")), \(v) sort(unname(s0$iz_name[readRDS(file.path(out, v, "cache/compare_extra.rds"))$zone_iz])))
for (n in names(zones)[-1]) cat("\nZone,", n, "\n  added:", paste(setdiff(zones[[n]], zones[[1]]), collapse = "; "),
                                "\n  dropped:", paste(setdiff(zones[[1]], zones[[n]]), collapse = "; "), "\n")

# ---- how far single areas move, straight line against routed ----
by_area <- function(v, col) readRDS(file.path(out, v, "cache/compare_extra.rds"))$zp %>%
  group_by(area = .data[[col]]) %>% summarise(drivers = sum(car), share = 100 * sum(car[avoid]) / sum(car))
areas <- bind_rows(lapply(c("Workplace areas" = "d", "Home areas" = "o"), \(col)
  inner_join(by_area("A", col), by_area("B", col), by = "area", suffix = c("", "_routed")) %>% filter(drivers >= 100) %>%
    mutate(gap = abs(share_routed - share)) %>%
    summarise(areas = n(), median_gap = median(gap), within_5 = 100 * mean(gap <= 5), max_gap = max(gap))), .id = "by")
cat("\nSingle areas with 100+ drivers, share who could switch, straight against routed (percentage points):\n"); print(as.data.frame(areas))
write.csv(areas, "projects/commuting/data/routing_areas.csv", row.names = FALSE)
write.csv(tab, "projects/commuting/data/routing_comparison.csv", row.names = FALSE)
