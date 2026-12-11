# One day's weather at Picardy Place from Open-Meteo (free, no key; CC BY 4.0). NULL if it cannot be had,
# so the post can still go out without it. @edtiss
day_weather <- function(date) tryCatch({
  res <- httr::GET("https://api.open-meteo.com/v1/forecast", httr::timeout(60), query = list(
    latitude = 55.957, longitude = -3.186, start_date = format(date), end_date = format(date),
    timezone = "Europe/London", wind_speed_unit = "mph",
    daily = "weather_code,temperature_2m_min,temperature_2m_max,precipitation_sum,wind_speed_10m_max,wind_direction_10m_dominant,sunrise,sunset"))
  httr::stop_for_status(res)
  w <- jsonlite::fromJSON(httr::content(res, as = "text", encoding = "UTF-8"))$daily
  code <- w$weather_code
  sky <- if (code == 0) "sunny" else if (code <= 2) "sunny spells" else if (code == 3) "cloudy" else
         if (code <= 48) "fog" else if (code <= 57) "drizzle" else if (code <= 67) "rain" else
         if (code <= 77) "snow" else if (code <= 82) "showers" else if (code <= 86) "snow showers" else "thunder"
  out <- list(sky = sky, low = w$temperature_2m_min, high = w$temperature_2m_max, rain = w$precipitation_sum,
              wind = w$wind_speed_10m_max, from = w$wind_direction_10m_dominant,
              daylight = as.numeric(difftime(as.POSIXct(w$sunset, "UTC", format = "%Y-%m-%dT%H:%M"),
                                             as.POSIXct(w$sunrise, "UTC", format = "%Y-%m-%dT%H:%M"), units = "mins")))
  if (anyNA(unlist(out))) NULL else out
}, error = function(e) NULL)

weather_line <- function(w) if (!is.null(w))
  paste0(sprintf("%s, %.0f to %.0f\u00b0C", paste0(toupper(substr(w$sky, 1, 1)), substring(w$sky, 2)), w$low, w$high),
         if (w$rain >= 0.1) sprintf(", %s mm %s", format(round(w$rain, 1)), if (grepl("snow", w$sky)) "precipitation" else "rain"),
         sprintf(", wind up to %.0f mph", w$wind))

daylight_text <- function(w) sprintf("%dh %02dm", as.integer(w$daylight %/% 60), as.integer(round(w$daylight %% 60)))
daylight_line <- function(w) if (!is.null(w)) paste("Daylight:", daylight_text(w))
