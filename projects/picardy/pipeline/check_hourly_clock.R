# Checks the hourly counts' clock, before and after the fix used in cycling_hourly.R. Run from the repository root.
# 1. For each month, which whole-hour shift best lines its weekday profile up with the April 2024+ profile?
# 2. At each clock change, how far do the morning and evening peaks move (fortnight either side), against
#    placebo dates with no clock change? After the fix both should be about zero everywhere. @edtiss
library(tidyverse)
raw <- read_csv("projects/picardy/data/picardy_hourly.csv", show_col_types = FALSE)
days <- read_csv("projects/picardy/model/days.csv", show_col_types = FALSE) |> select(date, weekend, bank_holiday, school_hol)
prep <- function(fixed) raw |>
  mutate(utc = force_tz(time_utc, "UTC"),
         time = utc + if_else(fixed & utc < as.POSIXct("2023-10-24", tz = "UTC") & dst(with_tz(utc, "Europe/London")), 3600, 0),
         date = as_date(time), hour = hour(time)) |>
  inner_join(days, by = "date") |> filter(!weekend, !bank_holiday, !school_hol)
prof <- function(x) { p <- x |> count(hour, wt = count) |> right_join(tibble(hour = 0:23), by = "hour") |> arrange(hour)
  p$n[is.na(p$n)] <- 0; p$n / sum(p$n) }
centre <- function(x, lo, hi) { y <- filter(x, hour >= lo, hour <= hi); sum((y$hour + 0.5) * y$count) / sum(y$count) }
bst <- function(dt) dst(as.POSIXct(paste(dt, "12:00"), tz = "Europe/London"))
changes <- tibble(date = seq(as.Date("2021-08-01"), as.Date("2026-12-10"), by = "day")) |> mutate(b = bst(date)) |> filter(b != lag(b))

for (fixed in c(FALSE, TRUE)) {
  w <- prep(fixed); ref <- prof(filter(w, date >= "2024-04-01"))
  months <- w |> group_by(mo = floor_date(date, "month")) |> group_modify(function(x, k) {
    sc <- sapply(-2:2, function(s) sum(abs(prof(x)[((0:23 - s) %% 24) + 1] - ref)))
    tibble(best_shift = (-2:2)[which.min(sc)]) })
  jumps <- map_dfr(changes$date, function(c0) {
    b <- filter(w, date >= c0 - 14, date < c0); a <- filter(w, date > c0, date <= c0 + 14)
    if (n_distinct(b$date) < 3 || n_distinct(a$date) < 3) return(tibble())
    tibble(change = c0, am_min = round(60 * (centre(a, 5, 11) - centre(b, 5, 11))), pm_min = round(60 * (centre(a, 14, 21) - centre(b, 14, 21)))) })
  cat("\n=====", if (fixed) "AFTER the fix" else "BEFORE the fix", "=====\nMonths by best shift:\n"); print(table(months$best_shift))
  cat("Peak movement at each clock change (minutes):\n"); print(jumps)
}
