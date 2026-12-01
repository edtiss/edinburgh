# Writes the data the page and map read: one row per 20 m stretch of path.
# The raw phone recordings stay in "R code/on GitHub/bounce" (about 90 MB, not in this repository).
# To refresh: run 01_ingest.R then 02_score.R (both read the raw files there), then run this from the repository root. @edtiss
suppressMessages(library(dplyr))
s <- readRDS("../bounce/analysis/data/segments.rds"); p <- readRDS("../bounce/analysis/data/params.rds")
out <- s |> transmute(route, type, comfort = as.character(comfort), index = round(index, 2),
                      lat = round((lat0 + lat1) / 2, 5), lon = round((lon0 + lon1) / 2, 5))
write.csv(out, "projects/bounce/data/segments.csv", row.names = FALSE)
write.csv(data.frame(smooth_max = p$smooth_max, rough_min = p$rough_min, b_speed = p$b_speed,
                     t(setNames(p$iso_edges, paste0("iso", 1:5)))), "projects/bounce/data/cutoffs.csv", row.names = FALSE)
cat(nrow(out), "stretches\n")
