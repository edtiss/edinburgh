# Figures for the "Unusual days" part of the page. Run from the repository root after cycling_model_data.R.
# Writes projects/picardy/data/unusual_days.csv (one row per event) and unusual_tram.csv. @edtiss
#
# Each day is compared with what the daily model (weather, darkness, holidays, growth; cycling_refine.R) expects.
# The model is fitted without the weeks the Leith trams were off after the Princes Street fire, so it can't learn
# that period as normal. Causes come from news and council sources, listed on the page.
src <- readLines("projects/picardy/pipeline/cycling_refine.R")
eval(parse(text = src[1:(grep("^models <- map", src) - 1)]))
dir <- "projects/picardy/data"

tram_off <- c(as.Date("2026-07-09"), as.Date("2026-08-28"))   # Princes Street fire to full tram service again
gap <- d$date >= tram_off[1] & d$date <= tram_off[2]
B <- gam(as.formula(specs[[2]]), family = nb(), data = d[!gap, ], method = "REML")
d$expected <- as.numeric(predict(B, d, type = "response"))

one <- function(event, dates) {
  x <- filter(d, date %in% as.Date(dates))
  tibble(event = event, first = min(x$date), days = nrow(x), count = sum(x$count), expected = sum(x$expected),
         pct = 100 * (sum(x$count) / sum(x$expected) - 1), rain = max(x$rain_waking), temp = min(x$temp_day))
}
xmas <- d$date[format(d$date, "%m-%d") == "12-25"]
between <- d$date[format(d$date, "%m-%d") %in% c("12-27", "12-28", "12-29", "12-30")]
events <- bind_rows(
  one("eowyn", "2025-01-24"),
  one("freeze", "2022-12-10"),
  one("bert", "2024-11-23"),
  one("wettest", d$date[which.max(d$rain_waking)]),
  one("christmas_day", xmas),
  one("between", between))
write_csv(events, file.path(dir, "unusual_days.csv"))

same <- function(y) d$date >= as.Date(paste0(y, format(tram_off[1], "-%m-%d"))) & d$date <= as.Date(paste0(y, format(tram_off[2], "-%m-%d")))
aug <- gap & month(d$date) == 8
tram <- tibble(
  gap_pct = 100 * (sum(d$count[gap]) / sum(d$expected[gap]) - 1),
  july_pct = 100 * (sum(d$count[gap & month(d$date) == 7]) / sum(d$expected[gap & month(d$date) == 7]) - 1),
  august_pct = 100 * (sum(d$count[aug]) / sum(d$expected[aug]) - 1),
  other_years_pct = 100 * (sum(d$count[same(2024) | same(2025)]) / sum(d$expected[same(2024) | same(2025)]) - 1),
  from = tram_off[1], to = tram_off[2])
write_csv(tram, file.path(dir, "unusual_tram.csv"))
print(events, width = 200); print(tram, width = 200)
