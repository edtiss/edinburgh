# Pull daily cycle counts for Picardy Place (Omni Centre cycle lane) from Cycling Scotland's open data
# and write projects/picardy/data/picardy_counts.csv.
library(httr); library(jsonlite); library(dplyr); library(lubridate)
url <- paste0("https://api.usmart.ai/org/d1b773fa-d2bd-4830-b399-ecfd18e832f3/5421f510-69b1-4deb-a319-135289598388/",
              "latest/urql?limit(10000,0)&sort(-startTime)&eq(location,Edinburgh%2C%20Picardy%20Place)")
raw <- fromJSON(content(GET(url), as = "text", encoding = "UTF-8"))
raw |> filter(class == "cycle") |>
  transmute(date = as_date(startTime), count) |> distinct() |>
  filter(count != 0, date > "2021-07-31") |>
  anti_join(readr::read_csv("projects/picardy/data/counter_faults.csv", show_col_types = FALSE), by = "date") |>   # days the counter misbehaved
  arrange(date) |>
  readr::write_csv("projects/picardy/data/picardy_counts.csv")
