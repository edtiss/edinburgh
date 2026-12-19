# Darkness, hour by hour. Uses Cycling Scotland's hourly counts at Picardy Place (pull_hourly.R), which are in
# local clock time. Run from the repository root; writes to projects/picardy/model/hourly/. @edtiss
#
# Test A, the clock changes, hour by hour. In autumn, mornings get lighter and evenings darker overnight; in spring
# the reverse. Midday (10:00-15:59) is light either side, so it is the control: each part of the day is compared with
# that day's midday riders. If people decide on the whole round trip, morning riding should fall after the autumn
# change even though mornings get lighter, because the ride home is now in the dark.
#
# Test B, every hour of every day. A fixed effect for each day soaks up everything that is the same all day: the
# weather "vibe", season, holidays, growth. What is left is how riders spread across the hours of a day, and whether
# a dark hour has fewer riders than the same clock hour on light days in the same week of the year.
library(tidyverse); library(fixest)
source("R/edtiss_style.R")
out <- "projects/picardy/model/hourly"; dir.create(out, showWarnings = FALSE)
lat <- 55.956598; lon <- -3.186243

days <- read_csv("projects/picardy/model/days.csv", show_col_types = FALSE) |>
  select(date, bank_holiday, christmas, school_hol, uni, festival, weekend, dow)
# Timestamp fix. Until the 2023/24 winter the counter's hour labels were UTC all year; from 31 March 2024 they are
# local clock time. Found by lining up each month's weekday profile with the 2024-26 profile: every summer month up
# to September 2023 fits best moved one hour later, every winter month and everything from April 2024 fits as it is
# (see pipeline/check_hourly_clock.R). Winter needs nothing (UTC = GMT), so the exact switch day doesn't matter.
# Fix: summer-time hours before 31 March 2024 move one hour later. Days are then local calendar days.
h <- read_csv("projects/picardy/data/picardy_hourly.csv", show_col_types = FALSE) |>
  mutate(utc = force_tz(time_utc, "UTC"),
         fix = utc < as.POSIXct("2023-10-24", tz = "UTC") & dst(with_tz(utc, "Europe/London")),
         time = utc + if_else(fix, 3600, 0),
         date = as_date(time), hour = hour(time)) |>
  semi_join(days, by = "date")                                                            # only days the counter flags as valid

# hourly weather, cached
wf <- file.path(out, "weather_hourly.csv")
if (!file.exists(wf)) {
  r <- httr::GET("https://archive-api.open-meteo.com/v1/archive", httr::timeout(120), query = list(
    latitude = lat, longitude = lon, start_date = "2021-07-01", end_date = format(max(h$date)),
    timezone = "Europe/London", wind_speed_unit = "mph", hourly = "temperature_2m,precipitation,wind_speed_10m,cloud_cover"))
  httr::stop_for_status(r)
  as_tibble(jsonlite::fromJSON(httr::content(r, as = "text", encoding = "UTF-8"))$hourly) |>
    mutate(time = ymd_hm(time), date = as_date(time), hour = hour(time)) |> select(-time) |>
    distinct(date, hour, .keep_all = TRUE) |> write_csv(wf)
}
source("projects/picardy/pipeline/gauge_rain.R")
wx <- use_gauge(read_csv(wf, show_col_types = FALSE))   # rain from the Botanics gauge

# share of each clock hour before civil dawn or after civil dusk
sun <- suncalc::getSunlightTimes(date = unique(h$date), lat = lat, lon = lon, keep = c("dawn", "dusk"), tz = "Europe/London") |>
  transmute(date, dawn = hour(dawn) + minute(dawn) / 60, dusk = hour(dusk) + minute(dusk) / 60)
h <- h |> left_join(sun, by = "date") |> left_join(wx, by = c("date", "hour")) |> left_join(days, by = "date") |>
  mutate(dark = pmin(pmax(dawn - hour, 0), 1) + pmin(pmax(hour + 1 - dusk, 0), 1),
         dark = pmin(dark, 1),
         rain = log1p(precipitation), week = isoweek(date), daytype = if_else(weekend | bank_holiday, "weekend", "weekday"))

# ---- Test A: clock changes, each part of the day against midday ------------------------------------------------
parts <- function(hr) case_when(hr %in% 7:9 ~ "Morning 7-10am", hr %in% 10:15 ~ "midday", hr %in% 16:18 ~ "Evening 4-7pm",
                                hr %in% 19:21 ~ "Late 7-10pm", TRUE ~ NA_character_)
bst <- function(dt) dst(as.POSIXct(paste(dt, "12:00"), tz = "Europe/London"))
changes <- tibble(date = seq(min(h$date), max(h$date), by = "day")) |> mutate(b = bst(date)) |>
  filter(b != lag(b)) |> transmute(change = date, season = if_else(b, "Spring forward", "Autumn back"))
hol_days <- days$date[days$school_hol]   # school holidays change the shape of the day (Edinburgh October week falls just before the change)
pd <- h |> mutate(part = parts(hour)) |> filter(!is.na(part)) |>
  group_by(date, daytype, part) |> summarise(count = sum(count), rain = log1p(sum(precipitation)), dark = mean(dark), .groups = "drop")
mid <- pd |> filter(part == "midday") |> select(date, mid = count, mid_rain = rain)
cc <- map_dfr(seq_len(nrow(changes)), function(i) {
  pd |> filter(part != "midday", abs(as.numeric(date - changes$change[i])) <= 14, !date %in% hol_days) |>
    mutate(event = format(changes$change[i]), season = changes$season[i], after = date >= changes$change[i],
           days = as.numeric(date - changes$change[i]))
}) |> inner_join(mid, by = "date") |> filter(mid > 0, count > 0)
# change in riders in each part of the day relative to midday, with each change event allowed its own level and trend
clock_hourly <- cc |> group_by(season, daytype, part) |> group_modify(function(x, k) {
  if (n_distinct(x$event) < 2) return(tibble())
  m <- fepois(count ~ after + rain + mid_rain | event[days], offset = ~ log(mid), data = x, vcov = "hetero")   # only 5-6 changes each: too few to cluster on
  ct <- coeftable(m)["afterTRUE", ]
  tibble(pct = 100 * (exp(ct[1]) - 1), lo = 100 * (exp(ct[1] - 1.96 * ct[2]) - 1), hi = 100 * (exp(ct[1] + 1.96 * ct[2]) - 1),
         dark_before = mean(x$dark[!x$after]), dark_after = mean(x$dark[x$after]), changes = n_distinct(x$event))
}) |> ungroup()
write_csv(clock_hourly, file.path(out, "clock_by_hour.csv"))
print(clock_hourly, n = 50, width = 200)

# ---- Test B: hourly, with a fixed effect for each day ----------------------------------------------------------
hb <- h |> filter(hour %in% 6:22, !is.na(dark), !is.na(rain))
b1 <- fepois(count ~ dark + rain + temperature_2m + wind_speed_10m | date + hour^daytype, data = hb, cluster = ~ date)
b2 <- fepois(count ~ dark + rain + temperature_2m + wind_speed_10m | date + hour^daytype^week, data = hb, cluster = ~ week)
hb <- mutate(hb, commute_hour = hour %in% c(7:9, 16:18))
b3 <- fepois(count ~ dark:daytype + dark:commute_hour + rain + temperature_2m + wind_speed_10m |
               date + hour^daytype^week, data = hb, cluster = ~ week)
etable(b1, b2, b3) |> print()
eff <- function(m, label) { ct <- coeftable(m); ct <- ct[grepl("dark", rownames(ct)), , drop = FALSE]
  tibble(model = label, term = rownames(ct), pct = 100 * (exp(ct[, 1]) - 1),
         lo = 100 * (exp(ct[, 1] - 1.96 * ct[, 2]) - 1), hi = 100 * (exp(ct[, 1] + 1.96 * ct[, 2]) - 1)) }
hourly_dark <- bind_rows(eff(b1, "Day fixed effects; hour of day pattern fixed all year"),
                         eff(b2, "Day fixed effects; hour of day pattern by week of year"),
                         eff(b3, "As above, split by day type and commuting hours"))
write_csv(hourly_dark, file.path(out, "hourly_dark.csv")); print(hourly_dark, width = 200)

# ---- chart: share of the day's riders by hour, fortnight before and after the autumn change, weekdays -------------
prof <- map_dfr(filter(changes, season == "Autumn back")$change, function(c0)
  h |> filter(daytype == "weekday", !school_hol, abs(as.numeric(date - c0)) <= 14, date != c0) |> mutate(when = if_else(date < c0, "Fortnight before", "Fortnight after"))) |>
  group_by(when, date) |> mutate(share = count / sum(count)) |> group_by(when, hour) |> summarise(share = mean(share), .groups = "drop")
p <- ggplot(prof, aes(hour, 100 * share, colour = fct_rev(when))) + geom_line(linewidth = 1) + geom_point(size = 1.6) +
  scale_colour_manual(values = c("Fortnight before" = jco[1], "Fortnight after" = jco[4]), name = NULL) +
  scale_x_continuous(breaks = seq(0, 23, 3), labels = \(x) sprintf("%02d:00", x)) +
  scale_y_continuous(labels = \(x) paste0(x, "%")) +
  labs(title = "Darker evenings, same timetable",
       subtitle = "Share of weekday riders by hour, fortnight either side of the\nautumn clock change, 2021-2026, school holidays left out",
       caption = "Source: Cycling Scotland hourly counts at Picardy Place. Chart: @edtiss") +
  theme_edtiss()
ggsave(file.path(out, "autumn_profile.png"), p, width = 7, height = 4.4, dpi = 200, device = ragg::agg_png)
