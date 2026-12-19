# use_gauge(): swap the `precipitation` column of hourly weather (date and hour in local clock time) for the Royal
# Botanic Garden gauge (pull_rain.R). Hours the gauge is missing keep the Open-Meteo value. Sourced by the other scripts.
use_gauge <- function(wx) {
  g <- readr::read_csv("projects/picardy/data/rain_botanics.csv", show_col_types = FALSE) |>
    dplyr::mutate(lt = lubridate::with_tz(lubridate::force_tz(time_utc, "UTC"), "Europe/London"),
                  date = lubridate::as_date(lt), hour = lubridate::hour(lt)) |>
    dplyr::group_by(date, hour) |> dplyr::summarise(rain_mm = sum(rain_mm), .groups = "drop")   # one clock hour happens twice in autumn
  dplyr::left_join(wx, g, by = c("date", "hour")) |>
    dplyr::mutate(precipitation = dplyr::coalesce(rain_mm, precipitation)) |> dplyr::select(-rain_mm)
}
