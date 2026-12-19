# Daily cycle counts at Picardy Place joined to weather, daylight and holidays, for the cycling model
# (cycling_model.R). Writes projects/picardy/model/days.csv. Run from the repository root. @edtiss
#
# Counts:   Cycling Scotland counter EDH0280 (Omni Centre lane), daily, via usmart. Days the counter
#           flags as not valid are dropped; corrected counts are used where Cycling Scotland gives one.
# Weather:  temperature, wind, snow and cloud from the Open-Meteo historical archive (ERA5-based, CC BY 4.0), hourly,
#           for the counter location. Rain from the SEPA gauge at the Royal Botanic Garden (pull_rain.R).
# Daylight: suncalc, sun times at the counter, in UK clock time (so the clock changes show up).
# Holidays: gov.uk bank holidays for Scotland, plus the Christmas break 23 Dec to 3 Jan.
library(tidyverse); library(lubridate); library(httr); library(jsonlite)
lat <- 55.956598; lon <- -3.186243
source("projects/picardy/pipeline/gauge_rain.R")
out <- "projects/picardy/model"; dir.create(out, showWarnings = FALSE)

# ---- counts -------------------------------------------------------------------------------------
url <- paste0("https://api.usmart.ai/org/d1b773fa-d2bd-4830-b399-ecfd18e832f3/5421f510-69b1-4deb-a319-135289598388/",
              "latest/urql?limit(10000,0)&sort(-startTime)&eq(location,Edinburgh%2C%20Picardy%20Place)")
raw <- fromJSON(content(GET(url), as = "text", encoding = "UTF-8"))
counts <- raw |>
  filter(class == "cycle", validCountsDetected) |>
  transmute(date = as_date(startTime), count = coalesce(countCorrected, count)) |>
  distinct(date, .keep_all = TRUE) |>
  filter(date >= as_date("2021-08-01"), count > 0) |>
  anti_join(read_csv("projects/picardy/data/counter_faults.csv", show_col_types = FALSE), by = "date")   # days the counter misbehaved

# ---- hourly weather -----------------------------------------------------------------------------
w <- GET("https://archive-api.open-meteo.com/v1/archive", timeout(120), query = list(
  latitude = lat, longitude = lon, start_date = format(min(counts$date) - 40), end_date = format(max(counts$date)),
  timezone = "Europe/London", wind_speed_unit = "mph",
  hourly = "temperature_2m,precipitation,rain,snowfall,wind_speed_10m,wind_gusts_10m,cloud_cover"))
stop_for_status(w)
h <- as_tibble(fromJSON(content(w, as = "text", encoding = "UTF-8"))$hourly) |>
  mutate(time = ymd_hm(time), date = as_date(time), hour = hour(time)) |>
  use_gauge()   # rain from the Botanics gauge instead (gauge_rain.R)

# hours people ride to and from work (local clock time)
am <- 7:9; pm <- 16:18; day_hours <- 7:19
wx <- h |> group_by(date) |> summarise(
  rain_day      = sum(precipitation, na.rm = TRUE),                       # whole day, mm
  rain_waking   = sum(precipitation[hour %in% day_hours], na.rm = TRUE),  # 7am to 8pm
  rain_commute  = sum(precipitation[hour %in% c(am, pm)], na.rm = TRUE),  # 7-10am and 4-7pm
  rain_am       = sum(precipitation[hour %in% am], na.rm = TRUE),
  wet_hours     = sum(precipitation[hour %in% day_hours] >= 0.2, na.rm = TRUE),  # hours with any real rain
  snow          = sum(snowfall, na.rm = TRUE),
  temp_day      = mean(temperature_2m[hour %in% day_hours]),
  temp_am       = mean(temperature_2m[hour %in% am]),
  wind_day      = mean(wind_speed_10m[hour %in% day_hours]),
  gust_max      = max(wind_gusts_10m[hour %in% day_hours]),
  cloud_day     = mean(cloud_cover[hour %in% day_hours]),
  .groups = "drop") |>
  arrange(date) |>
  mutate(temp_30   = zoo::rollmeanr(temp_day, 30, fill = NA),   # how warm it has been lately: the "vibe"
         temp_7    = zoo::rollmeanr(temp_day, 7, fill = NA),
         temp_anom = temp_day - temp_30,                         # warmer or colder than lately
         rain_yday = lag(rain_waking),
         rain_week = zoo::rollsumr(lag(rain_waking), 7, fill = NA))

# ---- daylight -----------------------------------------------------------------------------------
sun <- suncalc::getSunlightTimes(date = seq(min(counts$date), max(counts$date), by = "day"), lat = lat, lon = lon,
                                 keep = c("sunrise", "sunset", "dawn", "dusk"), tz = "Europe/London")
clock <- function(x) hour(x) + minute(x) / 60 + second(x) / 3600   # local clock time, hours
sun <- as_tibble(sun) |> transmute(
  date,
  daylight   = as.numeric(difftime(sunset, sunrise, units = "hours")),
  sunrise    = clock(sunrise), sunset = clock(sunset),
  bst        = dst(as.POSIXct(paste(date, "12:00"), tz = "Europe/London")),
  # hours of the commute windows (7:30-9:00 and 16:30-18:30) spent after dusk or before dawn (civil twilight)
  dark_am    = pmin(pmax(clock(dawn) - 7.5, 0), 1.5),
  dark_pm    = pmin(pmax(18.5 - clock(dusk), 0), 2))

# ---- holidays -----------------------------------------------------------------------------------
bh <- fromJSON(content(GET("https://www.gov.uk/bank-holidays.json"), as = "text", encoding = "UTF-8"))$scotland$events |>
  transmute(date = as_date(date), title)
# Easter Monday is a local holiday in Edinburgh though not a Scottish bank holiday: Good Friday + 3 days
# plus Edinburgh's own local holidays (autumn holiday, May holiday, Victoria Day, spring holiday), and school
# holidays, from projects/picardy/data/edinburgh_holidays.csv (council session dates; sources in the file)
eh <- read_csv("projects/picardy/data/edinburgh_holidays.csv", show_col_types = FALSE) |>
  mutate(date = map2(from, to, \(a, b) seq(a, b, by = "day"))) |> unnest(date)
bh <- bind_rows(bh, transmute(filter(bh, title == "Good Friday"), date = date + 3),
                filter(eh, type == "local") |> select(date)) |>
  distinct(date) |> mutate(bank_holiday = TRUE)
school <- filter(eh, type == "school") |> distinct(date) |> mutate(school_hol = TRUE)
# University of Edinburgh semesters and the Fringe (projects/picardy/data/edinburgh_calendar.csv)
cal <- read_csv("projects/picardy/data/edinburgh_calendar.csv", show_col_types = FALSE) |>
  mutate(date = map2(from, to, \(a, b) seq(a, b, by = "day"))) |> unnest(date) |>
  distinct(date, type) |> mutate(on = TRUE) |> pivot_wider(names_from = type, values_from = on)

days <- counts |>
  left_join(wx, by = "date") |> left_join(sun, by = "date") |> left_join(bh, by = "date") |> left_join(school, by = "date") |> left_join(cal, by = "date") |>
  mutate(bank_holiday = coalesce(bank_holiday, FALSE), school_hol = coalesce(school_hol, FALSE),
         uni = coalesce(uni, FALSE), festival = coalesce(festival, FALSE),
         christmas = (month(date) == 12 & day(date) >= 23) | (month(date) == 1 & day(date) <= 3),
         dow = wday(date, label = TRUE, week_start = 1),
         weekend = dow %in% c("Sat", "Sun") | bank_holiday,
         t = as.numeric(date - as_date("2021-08-01")) / 365.25)          # years since the start

write_csv(days, file.path(out, "days.csv"))
message(nrow(days), " days, ", min(days$date), " to ", max(days$date))
