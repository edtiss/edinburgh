# General figures about the Just Eat Cycles trips, from the Just Eat project's data (read only).
# Same filters as its analysis: trips of 1 to 180 minutes between two different docking points.
# Times in UK time. Run from the repository root:
#   source("projects/justeat/pipeline/hire_stats.R")
# Writes projects/justeat/data/stats.csv and monthly.csv. @edtiss
local({
  suppressPackageStartupMessages(library(dplyr))
  src <- "E:/emtis/Documents/R code/on GitHub/Just Eat/data.csv"
  out <- "projects/justeat/data"; dir.create(out, showWarnings = FALSE, recursive = TRUE)
  d <- data.table::fread(src, data.table = FALSE, select = c("started_at", "ended_at", "start_station_name", "end_station_name",
         "start_station_latitude", "start_station_longitude", "end_station_latitude", "end_station_longitude"))
  at <- function(x) as.POSIXct(substr(as.character(x), 1, 19), format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
  if (inherits(d$started_at, "POSIXct")) { s <- d$started_at; e <- d$ended_at } else { s <- at(d$started_at); e <- at(d$ended_at) }
  d$mins <- as.numeric(difftime(e, s, units = "mins"))
  rad <- pi / 180
  d$km <- with(d, 6371 * 2 * asin(sqrt(sin((end_station_latitude - start_station_latitude) * rad / 2)^2 +
            cos(start_station_latitude * rad) * cos(end_station_latitude * rad) * sin((end_station_longitude - start_station_longitude) * rad / 2)^2)))
  d$when <- s
  d <- d |> filter(!is.na(km), mins > 1, mins < 180, km > 0.01, start_station_name != end_station_name)
  day <- as.Date(format(d$when, "%Y-%m-%d", tz = "Europe/London"))
  per_day <- table(day); month <- table(format(day, "%Y-%m"))
  stations <- sort(table(c(d$start_station_name, d$end_station_name)), decreasing = TRUE)
  pair <- paste(pmin(d$start_station_name, d$end_station_name), pmax(d$start_station_name, d$end_station_name), sep = " and ")
  pairs <- sort(table(pair), decreasing = TRUE)
  write.csv(data.frame(trips = nrow(d), first = min(day), last = max(day), days = length(per_day),
    per_day = round(nrow(d) / length(per_day)), median_mins = round(median(d$mins), 1), median_km = round(median(d$km), 2),
    weekend_pct = round(100 * mean(format(day, "%u") %in% c("6", "7"))), busiest_day = names(which.max(per_day)),
    busiest_day_trips = max(per_day), busiest_station = names(stations)[1], busiest_station_uses = unname(stations[1]),
    busiest_pair = names(pairs)[1], busiest_pair_trips = unname(pairs[1])), file.path(out, "stats.csv"), row.names = FALSE)
  write.csv(data.frame(month = paste0(names(month), "-01"), trips = as.integer(month)), file.path(out, "monthly.csv"), row.names = FALSE)
})
