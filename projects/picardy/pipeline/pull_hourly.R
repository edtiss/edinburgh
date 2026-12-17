# Hourly cycle counts at Picardy Place (EDH0280) from Cycling Scotland's open data portal map (uMove), the same
# endpoint its hourly charts use. Writes projects/picardy/data/picardy_hourly.csv. Run from the repository root. @edtiss
library(tidyverse); library(httr); library(jsonlite)
get_year <- function(y) {
  r <- POST("https://umove.usmart.ai/api/cycle/hourly-data", timeout(120), encode = "json",
            body = list(mode = list("cycle"), area = list(), provider = list(), siteID = list("EDH0280"),
                        fillSmallGaps = "", year = as.character(y)))
  stop_for_status(r)
  x <- fromJSON(content(r, as = "text", encoding = "UTF-8"))
  if (!length(x)) return(NULL)
  tibble(time_utc = as.POSIXct(x$date / 1000, origin = "1970-01-01", tz = "UTC"), count = x$value)
}
h <- map_dfr(2021:2026, \(y) { Sys.sleep(1); get_year(y) }) |> distinct(time_utc, .keep_all = TRUE) |> arrange(time_utc)
write_csv(h, "projects/picardy/data/picardy_hourly.csv")
message(nrow(h), " hours, ", sum(h$count), " riders")
