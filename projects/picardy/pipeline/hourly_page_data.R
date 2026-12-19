# Small tables for the "A day on the lane" and "Cold, rain and the dark" parts of the page, from the hourly counts
# (pull_hourly.R), the daily model tables (cycling_model_data.R) and the model results (cycling_hourly.R,
# cycling_refine.R). Run from the repository root after those; the page only reads what this writes. @edtiss
library(tidyverse); library(fixest)
dir <- "projects/picardy/data"; mod <- "projects/picardy/model"

days <- read_csv(file.path(mod, "days.csv"), show_col_types = FALSE) |>
  select(date, dow, weekend, bank_holiday, christmas, school_hol)
# hour labels were UTC all year until 23 October 2023: summer-time hours before then move one hour later
# (see check_hourly_clock.R)
h <- read_csv(file.path(dir, "picardy_hourly.csv"), show_col_types = FALSE) |>
  mutate(utc = force_tz(time_utc, "UTC"),
         time = utc + if_else(utc < as.POSIXct("2023-10-24", tz = "UTC") & dst(with_tz(utc, "Europe/London")), 3600, 0),
         date = as_date(time), hour = hour(time), y = year(date)) |>
  inner_join(days, by = "date") |> filter(!christmas)
work <- filter(h, !weekend, !bank_holiday, !school_hol)      # ordinary working weekdays
wend <- filter(h, weekend)
per_day <- function(x, hours) sum(x$count[x$hour %in% hours]) / n_distinct(x$date)

# 1. the shape of a day, over the last 12 months
recent <- filter(h, date > max(h$date) - 365)
profile <- bind_rows(
  filter(recent, !weekend, !bank_holiday, !school_hol) |> mutate(day = "Weekday"),
  filter(recent, dow == "Sat") |> mutate(day = "Saturday"),
  filter(recent, dow == "Sun") |> mutate(day = "Sunday")) |>
  group_by(day, hour) |> summarise(riders = mean(count), .groups = "drop")
write_csv(profile, file.path(dir, "hourly_profile.csv"))

# 2. commuters: weekday riders 6-10am, less the weekend's 6-10am riders (who are mostly not going to work)
commuters <- map_dfr(2022:max(h$y), function(yy) {
  w <- filter(work, y == yy); e <- filter(wend, y == yy)
  tibble(year = yy, weekday_am = per_day(w, 6:9), weekend_am = per_day(e, 6:9), weekday_total = per_day(w, 0:23),
         days = n_distinct(w$date), last = max(w$date))
}) |> mutate(commuters = weekday_am - weekend_am)
write_csv(commuters, file.path(dir, "hourly_commuters.csv"))

# by day of the week, last 12 months
we_recent <- per_day(filter(recent, weekend), 6:9)
by_day <- filter(recent, !weekend, !bank_holiday, !school_hol) |> group_by(dow) |>
  group_modify(~ tibble(commuters = per_day(.x, 6:9) - we_recent)) |> ungroup() |>
  mutate(dow = factor(dow, levels = c("Mon", "Tue", "Wed", "Thu", "Fri"))) |> arrange(dow)
write_csv(by_day, file.path(dir, "hourly_commuters_by_day.csv"))

# 3. after midnight: riders between midnight and 5am on Saturday and Sunday mornings, by year
nights <- wend |> filter(y >= 2022) |> group_by(year = y) |> summarise(riders = per_day(pick(everything()), 0:4))
write_csv(nights, file.path(dir, "hourly_nights.csv"))

# 4. growth by time of day, 2022 to the last 12 months
part <- function(hr) case_when(hr < 6 ~ "Night", hr < 10 ~ "Morning", hr < 16 ~ "Daytime", hr < 20 ~ "Evening", TRUE ~ "Late evening")
growth <- bind_rows(filter(h, y == 2022) |> mutate(when = "2022"), recent |> mutate(when = "Last 12 months")) |>
  mutate(part = part(hour), day = if_else(weekend, "Weekend", "Weekday")) |>
  group_by(when, day, part) |> summarise(riders = sum(count) / n_distinct(date), .groups = "drop") |>
  pivot_wider(names_from = when, values_from = riders) |> mutate(times = `Last 12 months` / `2022`)
write_csv(growth, file.path(dir, "hourly_growth.csv"))

# 5. one-off facts
source("projects/picardy/pipeline/gauge_rain.R")
wx <- use_gauge(read_csv(file.path(mod, "hourly", "weather_hourly.csv"), show_col_types = FALSE))   # rain from the Botanics gauge
hw <- left_join(h, wx, by = c("date", "hour")) |>
  mutate(heavy = precipitation >= 1, light = precipitation > 0 & precipitation < 1, wkd = !weekend) |>
  filter(hour %in% 7:21, !is.na(precipitation))
r <- fepois(count ~ heavy + light | date + hour^wkd, data = hw, cluster = ~ date)  # same day, same hour pattern
rec <- slice_max(h, count, n = 1, with_ties = FALSE)
dark <- read_csv(file.path(mod, "hourly", "hourly_dark.csv"), show_col_types = FALSE)[1, ]
clock <- read_csv(file.path(mod, "hourly", "clock_by_hour.csv"), show_col_types = FALSE) |>
  filter(season == "Autumn back", daytype == "weekday", part == "Evening 4-7pm")
facts <- tibble(
  record_hour_count = rec$count, record_hour_date = rec$date, record_hour_start = rec$hour,
  rain_heavy_pct = 100 * (exp(coef(r)[["heavyTRUE"]]) - 1), rain_light_pct = 100 * (exp(coef(r)[["lightTRUE"]]) - 1),
  dark_hour_pct = dark$pct, dark_hour_lo = dark$lo, dark_hour_hi = dark$hi,
  clock_evening_pct = clock$pct, clock_evening_lo = clock$lo, clock_evening_hi = clock$hi, clock_changes = clock$changes,
  first = min(h$date), last = max(h$date))
write_csv(facts, file.path(dir, "hourly_facts.csv"))

# 6. the daily model's main effects, with the honest (block bootstrap) ranges, for the page
key <- read_csv(file.path(mod, "refine", "key_effects.csv"), show_col_types = FALSE)
boot <- read_csv(file.path(mod, "refine", "bootstrap.csv"), show_col_types = FALSE)
q <- function(b) 100 * (exp(quantile(b, c(0.025, 0.975))) - 1)
effects <- tibble(
  effect = c("dark", "cold_month", "wet", "cold_day", "festival", "school_hol"),
  label  = c("A season of dark commutes", "A month 5°C colder", "A wet day (5 mm)", "A day 5°C colder than the month", "Fringe days", "School holidays"),
  pct = key$pct[c(1, 2, 8, 3, 5, 7)],
  lo  = c(q(boot$dark_trip_60)[1], sort(q(-5 * boot$temp_30))[1], q(log1p(5) * boot$lrain)[1], sort(q(-5 * boot$temp_anom))[1], key$lo[5], key$lo[7]),
  hi  = c(q(boot$dark_trip_60)[2], sort(q(-5 * boot$temp_30))[2], q(log1p(5) * boot$lrain)[2], sort(q(-5 * boot$temp_anom))[2], key$hi[5], key$hi[7]))
write_csv(effects, file.path(dir, "weather_effects.csv"))

print(commuters); print(by_day); print(nights); print(growth); print(facts, width = 200); print(effects)
