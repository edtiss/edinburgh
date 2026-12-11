# Is ten sample journeys per pair of areas enough? Routes a sample of home-work area pairs with every
# combination of the ten home and ten workplace points (100 journeys) and compares the share of each
# pair's drivers who could walk or cycle with the ten paired journeys the website uses.
# Run from the repository root, after route_commutes.R:
#   source("projects/commuting/pipeline/check_100_journeys.R")      (around half an hour)
# Rebuilds the same network and points as route_commutes.R (same seed), reads its point_routes.rds,
# and writes pipeline/_work/check_100_pairs.csv and check_100_summary.csv (not in git). @edtiss
code <- readLines("projects/commuting/pipeline/route_commutes.R", encoding = "UTF-8")
stop_at <- grep("^t0 <- Sys.time\\(\\)", code) - 1
eval(parse(text = code[1:stop_at], encoding = "UTF-8"))      # network, graphs, points, q (10 a pair), route_len()

q10 <- readRDS(file.path(out, "point_routes.rds"))
stopifnot(identical(q10$a, q$a), identical(q10$b, q$b))      # same points as the published run

# limits used on the website (rerun_routed.R, version B: 70th percentile of today's routed commutes)
LIM <- c(walk = 2.74, cycle = 6.36)

# sample 500 pairs, weighted by car drivers, from pairs with any drivers (the figures count drivers)
fl <- s$flows |> select(o, d, car = `Driving car or van`)
cand <- pairs |> inner_join(fl, by = c("o", "d")) |> filter(car > 0)
set.seed(2027); pick <- cand[sample(nrow(cand), 500, prob = cand$car), ]
message(nrow(cand), " pairs with drivers; sampled 500 covering ", sum(pick$car), " of ", sum(cand$car), " drivers")

# every home point with every workplace point
q100 <- pick[rep(seq_len(nrow(pick)), each = K * K), c("o", "d")]
q100$i <- rep(rep(seq_len(K), each = K), nrow(pick)); q100$j <- rep(seq_len(K), K * nrow(pick))
q100$a <- home_pts[cbind(match(q100$o, zones), q100$i)]
q100$b <- work_pts[cbind(match(q100$d, zones), q100$j)]
q <- q100                                                    # route_len() reads q
t0 <- Sys.time()
q100$walk_km <- route_len(W, "len"); q100$cycle_km <- route_len(B, "time")
message("Routed ", nrow(q100), " journeys in ", round(difftime(Sys.time(), t0, units = "mins"), 1), " minutes")

bands <- function(x) x |> group_by(o, d) |>
  summarise(walk = mean(walk_km <= LIM[["walk"]]), cycle = mean(walk_km > LIM[["walk"]] & cycle_km <= LIM[["cycle"]]), .groups = "drop")
cmp <- pick |> select(o, d, car) |>
  left_join(bands(semi_join(q10, pick, by = c("o", "d"))) |> rename(walk10 = walk, cycle10 = cycle), by = c("o", "d")) |>
  left_join(bands(q100) |> rename(walk100 = walk, cycle100 = cycle), by = c("o", "d")) |>
  mutate(switch10 = walk10 + cycle10, switch100 = walk100 + cycle100)
write.csv(cmp, file.path(out, "check_100_pairs.csv"), row.names = FALSE)

w <- function(x) sum(x * cmp$car)
summ <- data.frame(
  measure = c("Pairs sampled", "Drivers in the sample", "Drivers who could walk: 10 journeys", "Drivers who could walk: 100 journeys",
              "Drivers who could cycle: 10 journeys", "Drivers who could cycle: 100 journeys",
              "Drivers who could switch: 10 journeys", "Drivers who could switch: 100 journeys",
              "Typical gap for one pair, switch share (points)", "Largest gap for one pair (points)", "Pairs differing by 20 points or more"),
  value = c(nrow(cmp), sum(cmp$car), w(cmp$walk10), w(cmp$walk100), w(cmp$cycle10), w(cmp$cycle100), w(cmp$switch10), w(cmp$switch100),
            round(100 * median(abs(cmp$switch10 - cmp$switch100)), 1), round(100 * max(abs(cmp$switch10 - cmp$switch100))),
            sum(abs(cmp$switch10 - cmp$switch100) >= 0.2)))
write.csv(summ, file.path(out, "check_100_summary.csv"), row.names = FALSE)
print(summ)
