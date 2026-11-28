# Pull daily cycle counts for the Edinburgh counters on Cycling Scotland's open data feed and
# write projects/powderhall/data/counters_daily.csv (site, date, count) for 2024.
library(httr); library(jsonlite); library(dplyr); library(lubridate)
B <- paste0("https://api.usmart.ai/org/d1b773fa-d2bd-4830-b399-ecfd18e832f3/5421f510-69b1-4deb-a319-135289598388/latest/urql")
sites <- c("EDH0280", "EDH50248", "EDH50250", "EDH0266", "EDH0281", "EDH50247", "EDH50249")
get_site <- function(s) {
  u <- paste0(B, "?limit(10000,0)&eq(siteID,", s, ")&eq(class,cycle)&gt(startTime,2023-12-31)&lt(startTime,2025-01-01)&sort(startTime)")
  r <- fromJSON(content(GET(u), as = "text", encoding = "UTF-8"))
  if (!is.data.frame(r) || !nrow(r)) return(NULL)
  r |> transmute(siteID, location, lat = latitude, lon = longitude, date = as_date(startTime), count) |> distinct()
}
bind_rows(lapply(sites, get_site)) |> arrange(siteID, date) |>
  readr::write_csv("projects/powderhall/data/counters_daily.csv")
