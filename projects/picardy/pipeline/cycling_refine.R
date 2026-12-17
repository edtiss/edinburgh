# Refinements to the darkness "vibe" model (cycling_dark_lag.R). Run from the repository root. Writes to
# projects/picardy/model/refine/. Takes ~15 minutes (month-by-month checks and the bootstrap). @edtiss
#
#  1. Calendar: real university semesters, the Fringe, school and local holidays (all via days.csv); cloud cover.
#  2. Distributed lags: instead of picking a 60-day average, let the data choose how much each past day's darkness
#     (0-89 days back) and temperature (0-59 days back) matter, as smooth curves over the lag.
#  3. Autumn vs spring: at the same level of recent darkness, is riding lower while the days are getting longer
#     (habits lost in autumn slow to come back) than while they are getting shorter?
#  4. Honest ranges: days next to each other are alike, so the usual ranges are too narrow. Refit on whole calendar
#     months drawn at random with replacement (block bootstrap) and take the middle 95% of the results.
library(tidyverse); library(mgcv)
source("R/edtiss_style.R")
out <- "projects/picardy/model/refine"; dir.create(out, showWarnings = FALSE)
lat <- 55.956598; lon <- -3.186243
set.seed(2026)

# ---- daily darkness and temperature from well before the counts start ---------------------------------------
clock <- function(x) hour(x) + minute(x) / 60
sun <- suncalc::getSunlightTimes(date = seq(as.Date("2021-03-01"), as.Date("2026-12-31"), by = "day"),
                                 lat = lat, lon = lon, keep = c("dawn", "dusk"), tz = "Europe/London") |>
  as_tibble() |>
  transmute(date, dark_trip = pmax(pmin(pmax(clock(dawn) - 7.5, 0), 1.5) / 1.5, pmin(pmax(18.5 - clock(dusk), 0), 2) / 2))
tf <- file.path(out, "temp_daily.csv")
if (!file.exists(tf)) {
  r <- httr::GET("https://archive-api.open-meteo.com/v1/archive", httr::timeout(120), query = list(
    latitude = lat, longitude = lon, start_date = "2021-03-01", end_date = format(Sys.Date() - 6),
    timezone = "Europe/London", daily = "temperature_2m_mean"))
  httr::stop_for_status(r)
  w <- jsonlite::fromJSON(httr::content(r, as = "text", encoding = "UTF-8"))$daily
  write_csv(tibble(date = as.Date(w$time), temp_mean = w$temperature_2m_mean), tf)
}
series <- sun |> left_join(read_csv(tf, show_col_types = FALSE), by = "date") |> arrange(date) |>
  mutate(dark_trip_60 = zoo::rollmeanr(dark_trip, 60, fill = NA), temp_30 = zoo::rollmeanr(temp_mean, 30, fill = NA),
         # are the days getting shorter (summer solstice to winter solstice) or longer?
         darkening = yday(date) >= 172 & yday(date) < 355)

d <- read_csv("projects/picardy/model/days.csv", show_col_types = FALSE) |>
  select(date, count, dow, bank_holiday, christmas, school_hol, uni, festival, t, rain_waking, rain_yday, wind_day, snow,
         temp_day, cloud_day) |>
  left_join(series, by = "date") |>
  mutate(dow = factor(dow, levels = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")),
         lrain = log1p(rain_waking), lrain_yday = log1p(rain_yday), snowy = snow > 0, cloud = cloud_day / 100,
         temp_anom = temp_day - temp_30, block = floor_date(date, "month")) |>
  filter(!is.na(temp_30), !is.na(dark_trip_60), !is.na(rain_yday), date >= min(series$date) + 90)

# lag matrices: column j holds the value j days before each date
lagmat <- function(x, dates, n) {
  idx <- match(dates, series$date)
  sapply(0:(n - 1), function(j) series[[x]][idx - j])
}
d$DL <- matrix(0:89, nrow(d), 90, byrow = TRUE); d$DD <- lagmat("dark_trip", d$date, 90)
d$TL <- matrix(0:59, nrow(d), 60, byrow = TRUE); d$TT <- lagmat("temp_mean", d$date, 60)
stopifnot(!anyNA(d$DD), !anyNA(d$TT))

# ---- models -------------------------------------------------------------------------------------------------
cal <- "count ~ s(t, k = 20) + dow + bank_holiday + christmas + school_hol + uni + festival + lrain + lrain_yday + wind_day + snowy"
specs <- c(
  "A Previous best (60-day darkness, 30-day temperature)" = paste(cal, "+ temp_30 + temp_anom + dark_trip_60"),
  "B Plus cloud cover"                                     = paste(cal, "+ cloud + temp_30 + temp_anom + dark_trip_60"),
  "C Distributed lags for darkness and temperature"        = paste(cal, "+ cloud + temp_anom + s(DL, by = DD, k = 6) + s(TL, by = TT, k = 6)"),
  "D Previous best, autumn vs spring"                      = paste(cal, "+ cloud + temp_30 + temp_anom + dark_trip_60 + dark_trip_60:darkening"),
  "E No darkness at all"                                   = paste(cal, "+ cloud + temp_30 + temp_anom"))
fit <- function(f, data = d) gam(as.formula(f), family = nb(), data = data, method = "REML")
cv <- function(f) {
  p <- map_dfr(unique(d$block), function(b) {
    m <- fit(f, filter(d, block != b)); te <- filter(d, block == b)
    tibble(count = te$count, pred = as.numeric(predict(m, te, type = "response")))
  })
  median(abs(p$pred / p$count - 1))
}
models <- map(specs, fit)
pct_ci <- function(m, v, scale = 1) {
  b <- coef(m)[[v]] * scale; se <- sqrt(vcov(m)[v, v]) * abs(scale)
  c(pct = 100 * (exp(b) - 1), lo = 100 * (exp(b - 1.96 * se) - 1), hi = 100 * (exp(b + 1.96 * se) - 1))
}
steps <- tibble(model = names(specs), aic = map_dbl(models, AIC), cv_error = map_dbl(specs, cv))
write_csv(steps, file.path(out, "steps.csv")); print(steps, width = 200)

B <- models[[2]]; D <- models[[4]]
key <- bind_rows(
  tibble(effect = "Season of dark trips vs light (60-day darkness 1 vs 0)", !!!as.list(pct_ci(B, "dark_trip_60"))),
  tibble(effect = "Month 5C colder (30-day temperature)",                      !!!as.list(pct_ci(B, "temp_30", -5))),
  tibble(effect = "Day 5C colder than the month",                              !!!as.list(pct_ci(B, "temp_anom", -5))),
  tibble(effect = "Overcast vs clear day (cloud 100% vs 0%)",                  !!!as.list(pct_ci(B, "cloud"))),
  tibble(effect = "Festival (Fringe) days",                                    !!!as.list(pct_ci(B, "festivalTRUE"))),
  tibble(effect = "University in session",                                     !!!as.list(pct_ci(B, "uniTRUE"))),
  tibble(effect = "School holiday",                                            !!!as.list(pct_ci(B, "school_holTRUE"))),
  tibble(effect = "Wet day, 5 mm",                                             !!!as.list(pct_ci(B, "lrain", log1p(5)))),
  tibble(effect = "Autumn vs spring: extra effect of darkness while days shorten", !!!as.list(pct_ci(D, "dark_trip_60:darkeningTRUE"))))
write_csv(key, file.path(out, "key_effects.csv")); print(key, width = 200)

# ---- distributed lag curves (model C): effect of one more day of fully dark trips / 1C warmer, by how long ago --
C <- models[[3]]
lag_curve <- function(lagvar, byvar, n, label) {
  nd <- d[rep(1, n), ]
  nd[[lagvar]] <- matrix(0:(n - 1), n, ncol(d[[lagvar]]))[, 1:ncol(d[[lagvar]]), drop = FALSE]
  # evaluate the smooth at each lag with by-value 1: use the term's own basis
  sm <- C$smooth[[which(map_lgl(C$smooth, ~ .x$term == lagvar))]]
  X <- PredictMat(sm, data.frame(setNames(list(0:(n - 1)), lagvar), setNames(list(rep(1, n)), byvar)))
  cols <- sm$first.para:sm$last.para
  f <- X %*% coef(C)[cols]; se <- sqrt(rowSums((X %*% vcov(C)[cols, cols]) * X))
  tibble(what = label, lag = 0:(n - 1), b = as.numeric(f), se = se)
}
curves <- bind_rows(lag_curve("DL", "DD", 90, "Darkness (one day of fully dark trips)"),
                    lag_curve("TL", "TT", 60, "Temperature (one day 1C warmer)"))
cum <- curves |> group_by(what) |> summarise(total = sum(b),
                                              # rough range for the total, from the coefficient covariance
                                              .groups = "drop")
for (w in unique(curves$what)) {
  lagvar <- if (grepl("Dark", w)) "DL" else "TL"; byvar <- if (lagvar == "DL") "DD" else "TT"; n <- if (lagvar == "DL") 90 else 60
  sm <- C$smooth[[which(map_lgl(C$smooth, ~ .x$term == lagvar))]]
  X <- colSums(PredictMat(sm, data.frame(setNames(list(0:(n - 1)), lagvar), setNames(list(rep(1, n)), byvar))))
  cols <- sm$first.para:sm$last.para
  cum$se[cum$what == w] <- sqrt(as.numeric(t(X) %*% vcov(C)[cols, cols] %*% X))
}
cum <- cum |> mutate(scale = if_else(grepl("Dark", what), 1, -5),   # darkness: a full season dark vs light; temperature: 5C colder throughout
                     pct = 100 * (exp(total * scale) - 1), lo = 100 * (exp((total - 1.96 * se) * scale) - 1),
                     hi = 100 * (exp((total + 1.96 * se) * scale) - 1))
write_csv(curves, file.path(out, "lag_curves.csv")); write_csv(cum, file.path(out, "lag_totals.csv")); print(cum, width = 200)

p <- curves |> group_by(what) |> mutate(share = b / sum(b), lo = (b - 1.96 * se) / sum(b), hi = (b + 1.96 * se) / sum(b)) |>
  ggplot(aes(lag, 100 * share)) +
  geom_hline(yintercept = 0, colour = "grey80") +
  geom_ribbon(aes(ymin = 100 * pmin(lo, hi), ymax = 100 * pmax(lo, hi)), fill = jco[5], alpha = 0.35) +
  geom_line(colour = jco[1], linewidth = 1) +
  facet_wrap(~ what, scales = "free") +
  labs(title = "How long ago does the weather and the dark still count?",
       subtitle = "Share of the total effect carried by each day before, with 95% range",
       x = "Days before", caption = "Source: Cycling Scotland counter at Picardy Place; Open-Meteo. Chart: @edtiss") +
  theme_edtiss() + theme(axis.title.x = element_text())
ggsave(file.path(out, "lag_curves.png"), p, width = 8, height = 4.2, dpi = 200, device = ragg::agg_png)

# ---- block bootstrap by month for model B ---------------------------------------------------------------------
months <- unique(d$block)
boot <- map_dfr(1:200, function(i) {
  pick <- sample(months, length(months), replace = TRUE)
  bd <- map_dfr(seq_along(pick), \(k) mutate(filter(d, block == pick[k]), boot_block = k))
  m <- tryCatch(fit(specs[[2]], bd), error = function(e) NULL)
  if (is.null(m)) return(tibble())
  tibble(rep = i, dark_trip_60 = coef(m)[["dark_trip_60"]], temp_30 = coef(m)[["temp_30"]], temp_anom = coef(m)[["temp_anom"]],
         lrain = coef(m)[["lrain"]], cloud = coef(m)[["cloud"]])
})
write_csv(boot, file.path(out, "bootstrap.csv"))
q <- function(x, s = 1) 100 * (exp(quantile(x * s, c(0.025, 0.975))) - 1)
honest <- tibble(
  effect = c("Season of dark trips vs light", "Month 5C colder", "Day 5C colder than the month", "Wet day, 5 mm", "Overcast vs clear"),
  model_range = c(sprintf("%.0f%% to %.0f%%", key$lo[1], key$hi[1]), sprintf("%.0f%% to %.0f%%", key$lo[2], key$hi[2]),
                  sprintf("%.0f%% to %.0f%%", key$lo[3], key$hi[3]), sprintf("%.0f%% to %.0f%%", key$lo[8], key$hi[8]),
                  sprintf("%.0f%% to %.0f%%", key$lo[4], key$hi[4])),
  bootstrap_range = c(paste(sprintf("%.0f%%", q(boot$dark_trip_60)), collapse = " to "),
                      paste(sprintf("%.0f%%", sort(q(boot$temp_30, -5))), collapse = " to "),
                      paste(sprintf("%.0f%%", sort(q(boot$temp_anom, -5))), collapse = " to "),
                      paste(sprintf("%.0f%%", q(boot$lrain, log1p(5))), collapse = " to "),
                      paste(sprintf("%.0f%%", q(boot$cloud)), collapse = " to ")),
  reps = nrow(boot))
write_csv(honest, file.path(out, "honest_ranges.csv")); print(honest, width = 200)
