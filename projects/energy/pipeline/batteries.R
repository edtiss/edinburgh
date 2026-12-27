# Battery sites of any size within about 50 km of Edinburgh that are being built or have planning permission,
# from the Renewable Energy Planning Database. Run from the repository root, with the link to the latest csv from
# https://www.gov.uk/government/publications/renewable-energy-planning-database-monthly-extract
#   Rscript projects/energy/pipeline/batteries.R
# A site counts by its status in the register, even if its permission has passed its expiry date. Some have no
# capacity in the register: they count as sites but add nothing to the MW.
# "Enough to run Edinburgh for two days" in words/energy.md assumes two hours of storage at each site (about
# 12,000 MWh) and average use in the city of about 200 MW. @edtiss
library(readr); library(dplyr)
url <- "https://assets.publishing.service.gov.uk/media/6af42ff0a4004bdbe54e54a5/REPD_Publication_Q3_2026.csv"
centre <- c(325500, 673500)   # central Edinburgh, British National Grid
read_csv(url, col_types = cols(.default = "c"), locale = locale(encoding = "windows-1252")) |>
  filter(`Technology Type` == "Battery", Country == "Scotland",
         `Development Status (short)` %in% c("Awaiting Construction", "Under Construction")) |>
  mutate(mw = parse_number(`Installed Capacity (MWelec)`),
         km = sqrt((parse_number(`X-coordinate`) - centre[1])^2 + (parse_number(`Y-coordinate`) - centre[2])^2) / 1000,
         stage = if_else(`Development Status (short)` == "Under Construction", "Being built", "Approved")) |>
  filter(km <= 50) |> arrange(desc(mw)) |>
  transmute(ref = `Ref ID`, site = trimws(gsub("\\s+", " ", `Site Name`)), mw, stage, km = round(km), permission_expires = `Planning Permission Expired`) |>
  write_csv("projects/energy/data/batteries_50km.csv", na = "")
