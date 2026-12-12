# Roadworks map: one circle per place excavated, sized by the days of works there (added together) or by the number of
# separate times, over the last 12 months or for jobs live now. Run from the repo root after 13_analysis.R:
#   Rscript projects/roadworks/pipeline/07_map.R      Out: maps/roadworks.json (one row per job) and .html
suppressMessages({library(data.table); library(jsonlite)})
source("R/edmap.R")
d <- readRDS("projects/roadworks/pipeline/raw/map_jobs.rds"); g <- d$jobs
g[, p := .GRP, by = .(cx, cy, road)]                                  # a place: one road in one square of about 150 m
pl <- g[, .(road = road[1], lat = round(mean(lat), 5), lon = round(mean(lon), 5)), keyby = p]
sectors <- c("Council", "Electricity", "Gas", "Telecoms", "Water")
sec <- match(g$sector, sectors) - 1L; sec[is.na(sec)] <- -1L          # rail and other show under All only
day <- function(x) sub("^0", "", format(x, "%d %B %Y"))
title <- "Where Edinburgh's roads were excavated"
write_json(list(
  title = title, lede = paste0("Draft. ", day(d$first), " to ", day(d$asof), ". Each circle is a place that was excavated. Bigger means more."),
  note = paste0("A place is one road within a square of about 150 metres. Days of works adds together the days of every job there, and jobs that overlap count as one time. Live now means a job still open in the register on ",
                day(d$asof), ", counted in days so far. Pavement and carriageway are only recorded once the surface is reinstated, and never for Council jobs."),
  source = "Scottish Road Works Register (OGL v3); OpenStreetMap contributors (ODbL)",
  views = list(list(label = "Whole city", bbox = c(-3.42, 55.89, -3.08, 55.99)), list(label = "City centre", bbox = c(-3.25, 55.93, -3.12, 55.975))),
  sectors = sectors,
  places = list(road = pl$road, lat = pl$lat, lon = pl$lon),
  jobs = list(place = g$p - 1L, sector = sec, where = fcase(g$onroad == "Carriageway", 1L, g$onroad == "Footway", 2L, g$onroad == "Both", 3L, default = 0L),
              sensitive = as.integer(g$sensitive == "Yes"), from = g$from - as.integer(d$first), to = g$to - as.integer(d$first),
              live = as.integer(g$live), sofar = ifelse(g$live, g$days, 0L))),
  "maps/roadworks.json", auto_unbox = TRUE, digits = NA)
edmap_page("roadworks", title)                                        # the usual page, with our own loader in place of the standard one
h <- readLines("maps/roadworks.html")
i <- grep("EdMap.load(", h, fixed = TRUE)
writeLines(c(h[seq_len(i - 1)], readLines("projects/roadworks/pipeline/map_sets.js"), h[-seq_len(i)]), "maps/roadworks.html")
cat(nrow(g), "jobs,", nrow(pl), "places\n")
