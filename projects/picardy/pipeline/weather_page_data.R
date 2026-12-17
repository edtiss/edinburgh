# Figures for the "Cold, rain and the dark" part of the page. Run from the repository root after cycling_refine.R
# (it reuses that script's data set-up and main model). Writes projects/picardy/data/weather_page.csv and
# weather_seasons.csv. @edtiss
#
# Only rain is taken from the model: it changes day to day, so its effect is well pinned down. Cold and darkness
# rise and fall together over the year, so the model can't separate them, and stretched over a whole year it
# overstates them. The size of the season and the "best case" therefore come from real days, not the model.
src <- readLines("projects/picardy/pipeline/cycling_refine.R")
eval(parse(text = src[1:(grep("^models <- map", src) - 1)]))   # libraries, data `d`, specs, fit()
B <- fit(specs[[2]])
dir <- "projects/picardy/data"

# rain over the last 12 months: journeys if it had never rained, from the model
x <- filter(d, date > max(d$date) - 365)
dry <- mutate(x, lrain = 0, lrain_yday = 0)
p0 <- sum(predict(B, x, type = "response")); p1 <- sum(predict(B, dry, type = "response"))

# the season, from real counts: ordinary weekdays in midwinter (December and January) against the summers
# (June and July) either side, which also allows for the growth in between
wk <- read_csv("projects/picardy/model/days.csv", show_col_types = FALSE) |>
  filter(!weekend, !bank_holiday, !christmas, !school_hol)
summer <- wk |> filter(month(date) %in% 6:7) |> group_by(y = year(date)) |> summarise(summer = mean(count))
winter <- wk |> filter(month(date) %in% c(12, 1)) |> mutate(y = year(date) - (month(date) == 1)) |>
  group_by(y) |> summarise(winter = mean(count), days = n())
seasons <- winter |> inner_join(summer, by = "y") |> inner_join(rename(summer, after = summer), by = c("y" = "y")) |>
  select(-after) |> left_join(summer |> transmute(y = y - 1, next_summer = summer), by = "y") |>
  filter(!is.na(next_summer)) |>
  mutate(label = paste0(y, "-", substr(y + 1, 3, 4)), summers = (summer + next_summer) / 2, drop = 100 * (1 - winter / summers))
write_csv(seasons, file.path(dir, "weather_seasons.csv"))

# best case, from real counts: dry weekdays from May to September against the year's average weekday, in the
# years when cycling was not growing fast within the year
best <- map_dfr(2024:2025, function(yy) {
  w <- filter(wk, year(date) == yy); g <- filter(w, month(date) %in% 5:9, rain_waking < 0.2)
  tibble(year = yy, all = mean(w$count), good = mean(g$count), n = nrow(g), uplift = 100 * (good / all - 1))
})
counted <- sum(x$count)

out <- tibble(
  rain_year_pct = 100 * (1 - p0 / p1), rain_year_trips = p1 - p0, journeys_12m = counted,
  wet_day_pct = 100 * (exp(coef(B)[["lrain"]] * log1p(5)) - 1),
  rain_days_12m = sum(x$rain_waking > 0), wet_days_12m = sum(x$rain_waking >= 1), days_12m = nrow(x),
  season_drop_median = median(seasons$drop), season_drop_lo = min(seasons$drop), season_drop_hi = max(seasons$drop),
  best_lo = min(best$uplift), best_hi = max(best$uplift),
  best_trips_lo = counted * min(best$uplift) / 100, best_trips_hi = counted * max(best$uplift) / 100)
write_csv(out, file.path(dir, "weather_page.csv"))
print(seasons); print(best); print(out, width = 200)
