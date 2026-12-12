# Figures for the public page: the 12 months up to the register extract, and the jobs still live on that date.
# Run from the repo root after 12_explorer.R:  Rscript projects/roadworks/pipeline/13_analysis.R
# Out: data/page_*.csv (a `set` column: "all" or "live") and raw/dug.rds for the map. No commuter or live bus data.
suppressMessages({library(data.table); library(jsonlite)})
j <- fromJSON(sub(";\\s*$", "", sub("^window.RW=", "", paste(readLines("live_private/roadworks/data.js", encoding = "UTF-8", warn = FALSE), collapse = ""))))
m <- as.data.table(j$num[c("start", "days", "lat", "lon", "id")])
for (k in c("sector", "phase", "technique", "sensitive", "state", "road", "onroad")) m[[k]] <- j$cats[[k]]$levels[j$cats[[k]]$v + 1]
m[, start := as.Date("2019-01-01") + start]
asof <- as.Date(j$asof[1]); first <- seq(asof, by = "-1 year", length.out = 2)[2] + 1
# who logged each job, to see who came back to the same place. Used only for counting: no names or codes are written out
w <- unique(fread("projects/roadworks/pipeline/raw/works.csv", select = c("activity", "promoter"), colClasses = "character"), by = "activity")
m[, org := w$promoter[match(id, w$activity)]]
m <- m[phase == "Works" & start <= asof & start + days - 1 >= first]
m[, `:=`(from = as.integer(pmax(start, first)), to = as.integer(pmin(start + days - 1, asof)), live = state == "Still open")]   # live: still open in the register
m[, `:=`(days_in = to - from + 1L, flag = ifelse(sensitive == "Yes", "Traffic sensitive street", "Other street"))]
m[, where := fifelse(technique == "No excavation", "No excavation", onroad)]
# live jobs are counted in days so far, from their start, even if that was before the 12 months
sets <- list(all = m, live = m[live == TRUE][, days_in := days])
both <- function(f) rbindlist(lapply(names(sets), function(s) cbind(set = s, f(sets[[s]], s))))
out <- "projects/roadworks/data/"
fwrite(both(function(x, s) x[, .(jobs = .N, days = sum(days_in)), by = .(sector, flag)]), paste0(out, "page_sector_flag.csv"))
fwrite(both(function(x, s) x[, .(jobs = .N, days = sum(days_in)), by = .(sector, where)]), paste0(out, "page_sector_where.csv"))
fwrite(both(function(x, s) x[, .(jobs = .N, days = sum(days_in), s_jobs = sum(sensitive == "Yes"), s_days = sum(days_in[sensitive == "Yes"]),
                                  from = format(first), asof = format(asof))]), paste0(out, "page_totals.csv"))

# dug again: separate spells of digging at one place (same road, same 150 m square). Jobs that overlap count as one spell.
spells <- function(f, t) { o <- order(f); f <- f[o]; t <- cummax(t[o]); 1L + sum(f[-1] > head(t, -1)) }
m[, `:=`(cx = floor(lon * 111320 * 0.56 / 150), cy = floor(lat * 111320 / 150))]
g <- m[technique %in% c("Machine", "Hand", "Road breaker", "Thrust boring") & road != "(unnamed or off the road network)"]
# for 07_map.R: excavation jobs on named roads, the same ones the repeat figures count
saveRDS(list(first = first, asof = asof, jobs = g[, .(cx, cy, road, sector, onroad, sensitive, from, to, lat, lon, live, days)]),
        "projects/roadworks/pipeline/raw/map_jobs.rds")
r <- g[, .(times = spells(from, to), live = any(live), sens = any(sensitive == "Yes"), sectors = uniqueN(sector), who = paste(unique(sector), collapse = ", ")),
       by = .(cx, cy, road)][times >= 3]
again <- list(all = r, live = r[live == TRUE])                          # live: repeat places with digging live now
# by sector: only places where one organisation itself dug on two or more separate occasions, so a sector is not
# counted just because somebody else dug there too
own <- g[, .(times = spells(from, to), live = any(live), sens = any(sensitive == "Yes")), by = .(cx, cy, road, org, sector)][times >= 2]
own <- list(all = own, live = own[live == TRUE])
fwrite(rbindlist(lapply(names(own), function(s) rbindlist(lapply(c("Council", "Electricity", "Gas", "Telecoms", "Water"), function(k) {
  x <- unique(own[[s]][sector == k], by = c("cx", "cy", "road")); data.table(set = s, sector = k, sens = sum(x$sens), other = sum(!x$sens)) })))), paste0(out, "page_redig_sector.csv"))
fwrite(rbindlist(lapply(names(again), function(s) again[[s]][, .(set = s, three = .N, three_multi = sum(sectors >= 2))])), paste0(out, "page_repeat_totals.csv"))
for (f in c("page_totals", "page_sector_flag", "page_redig_sector", "page_repeat_totals")) { cat("\n==", f, "\n"); print(fread(paste0(out, f, ".csv")), nrows = 40) }
