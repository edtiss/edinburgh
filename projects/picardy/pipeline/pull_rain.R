# Hourly rainfall from SEPA's gauge at the Royal Botanic Garden, about 2km from the counter, via SEPA's open time
# series service. Writes projects/picardy/data/rain_botanics.csv. Run from the repository root before
# cycling_model_data.R. @edtiss
#
# SEPA stamps each total with the END of its hour, in UTC; time_utc here is the START of the hour, like the counts.
library(tidyverse)
base <- paste0("https://timeseries.sepa.org.uk/KiWIS/KiWIS?service=kisters&type=queryServices&datasource=0&format=csv",
               "&request=getTimeseriesValues&ts_id=56624010&returnfields=Timestamp,Value")
get_year <- function(y) {
  r <- httr::GET(paste0(base, "&from=", y, "-01-01&to=", y, "-12-31"), httr::timeout(120)); httr::stop_for_status(r)
  x <- strsplit(httr::content(r, as = "text", encoding = "UTF-8"), "\r?\n")[[1]]
  x <- str_split_fixed(x[grepl("^20", x)], ";", 2)
  tibble(time_utc = ymd_hms(x[, 1]) - 3600, rain_mm = as.numeric(na_if(x[, 2], "")))
}
rain <- map(2021:year(Sys.Date()), get_year) |> list_rbind() |> distinct(time_utc, .keep_all = TRUE) |>
  filter(time_utc >= as.POSIXct("2021-06-01", tz = "UTC")) |> arrange(time_utc)
rain |> mutate(time_utc = format(time_utc, "%Y-%m-%d %H:%M:%S")) |> write_csv("projects/picardy/data/rain_botanics.csv")
message(nrow(rain), " hours, ", min(rain$time_utc), " to ", max(rain$time_utc), ", ", sum(is.na(rain$rain_mm)), " missing")
