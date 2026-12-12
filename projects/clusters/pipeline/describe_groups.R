# What stands out about each cluster at each level? Described in positive terms only: what a cluster has more of,
# or the plain opposite of something it has less of (car owners, house dwellers), never "few of" something.
# For every cluster: how far its average sits from the rest of the city on each measure, in units of the city-wide
# spread across data zones (an effect size).
# Labels can combine measures: "20-minute walkers" needs people walking to work AND everyday needs close by;
# a combined label is used only when every part is at least 0.5 away and the average of its parts is at least 0.8,
# and it then replaces its parts. Its figure is the average of the parts.
# After the combined labels, single measures fill the remaining slots: measures that say nearly the same thing as
# one already chosen (correlated above 0.85 across data zones) are skipped and each must be at least 0.8 away;
# the single strongest is always kept. Up to three labels per cluster, then up to two more as "also stands out"
# (collision cost is one of the candidates, so it appears when it really sets an area apart).
# Owner-occupiers are described too although they are not one of the clustering measures (they are what is left
# once social and private renting are taken out).
# Writes data/group_traits.csv.  Run from the repository root after tiers.R.  @edtiss
suppressPackageStartupMessages(library(dplyr))
dir <- "projects/clusters/data/"
w <- readRDS(paste0(dir, "zones_work.rds")); vars <- w$vars
tr <- read.csv(paste0(dir, "tiers.csv"))
d <- w$d |> inner_join(tr |> select(dz, hub, matches("^t[0-9]$")), "dz") |> filter(!hub) |> mutate(p_owned = 1 - p_social - p_private)
dv <- c(vars, "p_owned")
x <- scale(d[dv]); x[is.na(x)] <- 0              # one unit = one city-wide standard deviation across data zones
cr <- cor(x)
# single measures: label when the cluster is high, label when it is low (NA = no clean positive way to say it),
# and what the measure is, for the high and the low reading
words <- list(
  jobs_log  = list(c("Jobs/people mix", NA),                     c("more jobs than working residents in the wider area", NA)),
  p_nocar   = list(c("Car-free households", "Car owners"),       c("households without a car or van", "households with a car or van")),
  p_social  = list(c("Social renters", NA),                      c("households renting from a council or housing association", NA)),
  p_private = list(c("Private renters", NA),                     c("households renting privately", NA)),
  p_owned   = list(c("Owner-occupiers", NA),                     c("households that own their home", NA)),
  p_flats   = list(c("Flat dwellers", "House dwellers"),         c("households living in flats", "households living in houses")),
  p_walk    = list(c("Walkers", NA),                             c("share of commuters who walk to work", NA)),
  p_cycle   = list(c("Cyclists", NA),                            c("share of commuters who cycle to work", NA)),
  p_bus     = list(c("Bus commuters", NA),                       c("share of commuters who take the bus", NA)),
  p_rail    = list(c("Train and tram commuters", NA),            c("share of commuters who take a train or tram", NA)),
  p_car     = list(c("Car commuters", NA),                       c("share of commuters who drive, share a car or take a taxi", NA)),
  p_workers = list(c("Workers", NA),                             c("workers per resident", NA)),
  hang      = list(c("Wannabe cyclists", NA),                    c("households asking the council for a cycle hangar space", NA)),
  coll_hh   = list(c("Costly collisions", NA),                   c("cost of injury collisions on nearby streets", NA)),
  p_lowtraf = list(c("Quiet streets", NA),                       c("households on low traffic streets", NA)),
  p_walk15  = list(c("20-minute neighbourhoods", NA),            c("households with everyday needs within a 10-minute walk", NA)))
# combined labels: parts = measure with the direction it is needed in (+1 high, -1 low)
combos <- list(
  list(label = "20-minute walkers", parts = c(p_walk = 1, p_walk15 = 1),
       note = "commuters who walk to work, in areas with everyday needs within a 10-minute walk"),
  list(label = "Bus dependent", parts = c(p_bus = 1, p_nocar = 1),
       note = "commuters who take the bus, in households without a car"),
  list(label = "Drivers", parts = c(p_car = 1, p_nocar = -1),
       note = "commuters who drive, in households with a car or van"))
side <- function(m) if (m > 0) 1 else 2
usable <- function(m) { u <- sapply(names(m), function(v) !is.na(words[[v]][[1]][side(m[v])])); m[u] }
ok_redundant <- function(vs, keep, redundant) !length(keep) || all(abs(cr[vs, keep, drop = FALSE]) <= redundant)
pick <- function(m, cutoff = 0.8, part_min = 0.5, n_label = 3, n_all = 5, redundant = 0.85) {
  keep <- character(); out <- list()
  add <- function(vs, strength, phrase, note) {
    keep <<- c(keep, vs)
    out[[length(out) + 1]] <<- list(measure = paste(vs, collapse = "+"), effect = strength, phrase = phrase, note = note) }
  # 1. combined labels, strongest first
  cs <- lapply(combos, function(cb) { e <- cb$parts * m[names(cb$parts)]
    list(cb = cb, min = min(e), mean = mean(e)) })
  cs <- cs[order(-sapply(cs, `[[`, "mean"))]
  for (c1 in cs) { if (length(out) >= n_label) break
    vs <- names(c1$cb$parts)
    if (c1$min >= part_min && c1$mean >= cutoff && !any(vs %in% keep) && ok_redundant(vs, keep, redundant))
      add(vs, c1$mean, c1$cb$label, c1$cb$note) }
  # 2. single measures, strongest first; the first label overall is kept whatever its size
  mu <- usable(m)
  for (v in names(mu)[order(-abs(mu))]) { if (length(out) >= n_all) break
    if (v %in% keep || !ok_redundant(v, keep, redundant)) next
    if (length(out) && abs(mu[v]) < cutoff) break
    add(v, abs(mu[v]), words[[v]][[1]][side(mu[v])], words[[v]][[2]][side(mu[v])]) }
  # the first n_label chosen are the label (strongest first); the rest are "also stands out"
  lab <- seq_along(out) <= n_label
  eff <- function(l) vapply(l, function(z) z$effect, numeric(1))
  o <- c(which(lab)[order(-eff(out[lab]))], which(!lab)[order(-eff(out[!lab]))])
  out <- out[o]; for (i in seq_along(out)) out[[i]]$label <- i <= sum(lab); out
}
rows <- list()
for (k in 2:6) { lab <- d[[paste0("t", k)]]
  for (g in sort(unique(lab))) { i <- lab == g
    m <- colMeans(x[i, , drop = FALSE]) - colMeans(x[!i, , drop = FALSE])      # distance from the rest of the city
    p <- pick(m)
    rows[[length(rows) + 1]] <- data.frame(groups = k, group = g, size = sum(i), rank = seq_along(p), label = sapply(p, `[[`, "label"),
      measure = sapply(p, `[[`, "measure"), effect = round(sapply(p, `[[`, "effect"), 2),
      phrase = sapply(p, `[[`, "phrase"), note = sapply(p, `[[`, "note")) } }
out <- bind_rows(rows); rownames(out) <- NULL
write.csv(out, paste0(dir, "group_traits.csv"), row.names = FALSE)
for (k in 2:6) { cat("\n=====", k, "clusters =====\n"); o <- out[out$groups == k, ]
  for (g in unique(o$group)) { r <- o[o$group == g, ]
    cat(sprintf("cluster %d (%d areas): %s", g, r$size[1], paste0(r$phrase[r$label], " (", sprintf("%.1f", r$effect[r$label]), ")", collapse = "; ")))
    if (any(!r$label)) cat(sprintf("  | also: %s", paste0(r$phrase[!r$label], " (", sprintf("%.1f", r$effect[!r$label]), ")", collapse = "; ")))
    cat("\n") } }
