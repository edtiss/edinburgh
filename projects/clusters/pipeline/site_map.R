# Transport clusters map in the site's map style: independent clusterings into 2 to 5 clusters, written to
# maps/clusters.json and .html. Each cluster is described by what stands out about it (describe_groups.R).
# Run from the repository root after make_zones.R, assign_zones.R, tiers.R and describe_groups.R.  @edtiss
suppressPackageStartupMessages({library(sf); library(dplyr)})
source("R/edmap.R")
dir <- "projects/clusters/data/"
w <- readRDS(paste0(dir, "zones_work.rds"))
tr <- read.csv(paste0(dir, "tiers.csv")); tq <- read.csv(paste0(dir, "tiers_quality.csv"))
gs <- read.csv(paste0(dir, "tiers_group_stability.csv")); gt <- read.csv(paste0(dir, "group_traits.csv"))
raw <- w$d |> select(dz, no_car, flats, social, private, workers, trav, walk, cycle, bus, car, walk15, lowtraf, req, coll)
s <- st_read(paste0(dir, "data_zone_shapes.geojson"), quiet = TRUE) |> inner_join(tr, "dz") |> inner_join(raw, "dz")

# Each level is clustered afresh, so clusters do not carry over between levels. Colours follow how alike the clusters
# are: the distances between cluster averages (on the standardised measures) are squeezed onto one line, and each
# cluster takes the JCO colour nearest its place on a warm-to-cool list (yellow, olive, red, light blue, blue), no two the same, the
# same colours in light and dark mode. Alike clusters get alike colours. Jobs sites are charcoal (pale in dark mode), never one of these.
jco <- list(c("#EFC000", "#EFC000"), c("#8F7700", "#8F7700"), c("#CD534C", "#CD534C"), c("#7AA6DC", "#7AA6DC"), c("#0073C2", "#0073C2"))
level_cols <- function(lab, k) {
  xs <- scale(st[!hub, w$vars]); xs[is.na(xs)] <- 0
  cen <- t(sapply(1:k, function(g) colMeans(xs[lab[!hub] == g, , drop = FALSE])))
  p <- as.numeric(cmdscale(dist(cen), k = 1)); if (p[1] > p[k]) p <- -p         # walkable end first
  o <- order(p); t <- (p[o] - min(p)) / (max(p) - min(p))
  slot <- round(t * (length(jco) - 1))
  for (i in 2:k) slot[i] <- max(slot[i], slot[i - 1] + 1)                         # no colour used twice
  for (i in k:1) slot[i] <- min(slot[i], length(jco) - 1 - (k - i))                # and nothing past the end
  s <- integer(k); s[o] <- slot + 1L
  list(light = sapply(s, function(i) jco[[i]][1]), dark = sapply(s, function(i) jco[[i]][2]),
       fit = cor(as.vector(dist(p)), as.vector(dist(cen))))
}
jobs_col <- c("#3B3B3B", "#E2E2E2")

pct <- function(a, b) round(100 * sum(a) / sum(b))
fmt <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
k100 <- function(x) format(signif(x, 2), big.mark = ",", scientific = FALSE, trim = TRUE)
verdict <- function(v) ifelse(v >= 0.75, "holds up", ifelse(v >= 0.6, "partly holds up", "shaky"))
facts <- function(g) paste0(
  "No car: ", pct(g$no_car, g$hh), "%<br>Flats: ", pct(g$flats, g$hh), "%<br>Social renting: ", pct(g$social, g$hh), "%, private renting: ", pct(g$private, g$hh),
  "%<br>To work: walk ", pct(g$walk, g$trav), "%, cycle ", pct(g$cycle, g$trav), "%, bus ", pct(g$bus, g$trav), "%, car ", pct(g$car, g$trav),
  "%<br>Workers per 100 residents: ", pct(g$workers, g$people), "<br>Everyday needs within a 10-minute walk: ", pct(g$walk15, g$hh),
  "%<br>On low traffic streets: ", pct(g$lowtraf, g$hh), "%<br>Hangar requests per 1,000 households: ", signif(1000 * sum(g$req) / sum(g$hh), 2),
  "<br>Injury collision cost per household: &pound;", k100(sum(g$coll) / sum(g$hh)))
st <- st_drop_geometry(s)
hub <- st$hub
tot_hh <- sum(st$hh)
# A wee paragraph for each cluster, shown under the map. The wording is mine; the figures come from the cluster's own areas
# (gg) and from the rest of the clustered city (rest).
story <- function(nm, gg, rest) {
  v <- function(a, b) round(100 * sum(gg[[a]]) / sum(gg[[b]]))
  noc <- v("no_car", "hh"); flats <- v("flats", "hh"); soc <- v("social", "hh"); priv <- v("private", "hh"); owned <- 100 - soc - priv
  walk <- v("walk", "trav"); cyc <- v("cycle", "trav"); bus <- v("bus", "trav"); car <- v("car", "trav")
  w10 <- v("walk15", "hh"); quiet <- v("lowtraf", "hh"); wk <- v("workers", "people")
  rt <- function(g) 1000 * sum(g$req) / sum(g$hh)
  hang <- rt(gg); hang_x <- round(hang / rt(rest))
  coll <- sum(gg$coll) / sum(gg$hh); coll_x <- coll / (sum(rest$coll) / sum(rest$hh))
  pl <- paste(head(names(sort(table(gg$iz_name), decreasing = TRUE)), 3), collapse = "; ")
  switch(nm,
    "Tenement" = sprintf("The classic tenement city: %d%% of households live in flats and half have no car, so a short walk is how most things get done (%d%% walk to work). This is also where the cycle hangar waiting lists are, at about %d times the rate in the rest of the city (%.0f requests per 1,000 households), which points to a lot of latent demand for cycling. Typical wider areas: %s.",
                         flats, walk, hang_x, hang, pl),
    "Central tenement" = sprintf("The tenements around the centre, where the jobs are. Walking is the main way to work (%d%%) and %d%% rent privately. It is also where the injuries are: collisions cost about \u00a3%s per household, %.1f times the rest of the city and more than anywhere else, which may reflect how many people from elsewhere pass through. Typical wider areas: %s.",
                                 walk, priv, k100(coll), coll_x, pl),
    "Tenement commuters" = sprintf("The tenements out from the centre. More residents are in work here than anywhere else (%d for every 100 people), %d%% can reach everyday needs within a ten-minute walk and %d%% have no car. Cycle hangar requests are among the highest in the city (%.0f per 1,000 households), yet only %d%% cycle to work, which suggests a lot of latent demand for cycling that is waiting for somewhere safe to keep a bike. Typical wider areas: %s.",
                                   wk, w10, noc, hang, cyc, pl),
    "Bus-reliant" = sprintf("Half the households have no car (%d%%), but the shops and services are further off than in the tenements, so the bus does the work: %d%% of commuters take it, more than in any other cluster. Over a third rent from the council or a housing association (%d%%). Typical wider areas: %s.",
                            noc, bus, soc, pl),
    "Inner-ring owners" = sprintf("Mostly people who own their home (%d%%), in a mix of flats and houses. They cycle to work more than any other cluster (%d%%), but ask for fewer hangars than the tenements (%.1f per 1,000 households). Typical wider areas: %s.",
                                  owned, cyc, hang, pl),
    "Car suburbia" = sprintf("Houses, cars and driving: %d%% drive to work and only %d%% live in flats. Only %d%% have everyday needs within a ten-minute walk, but %d%% are on low traffic streets, mostly thanks to how the streets were laid out rather than anything added since. Typical wider areas: %s.",
                             car, flats, w10, quiet, pl))
}
levels <- list(); zs <- matrix(NA_integer_, nrow(st), 4)       # 2- to 5-fold; a 6-fold split was tried and set aside (see note)
for (li in 1:4) {
  k <- li + 1; lab <- st[[paste0("t", k)]]
  gid <- 1:k; cc <- level_cols(lab, k); cols <- lapply(gid, function(g) c(cc$light[g], cc$dark[g]))
  cat("colour fit, ", k, " clusters: ", round(cc$fit, 2), "\n", sep = "")
  zones <- lapply(gid, function(g) { i <- lab == g & !hub; gg <- st[i, ]
    ta <- gt[gt$groups == k & gt$group == g, ]; tt <- ta[ta$label, ]; te <- ta[!ta$label, ]
    stab <- gs$stability[gs$groups == k & gs$group == g]
    traits <- paste(tt$phrase, collapse = " \u00b7 ")
    # short names, a bit like a pollster's: from the labels a cluster carries
    nm <- if ("Social renters" %in% tt$phrase) "Bus-reliant" else if ("House dwellers" %in% tt$phrase) "Car suburbia"
          else if ("Owner-occupiers" %in% tt$phrase) "Inner-ring owners" else if ("Workers" %in% tt$phrase) "Tenement commuters"
          else if (k >= 4) "Central tenement" else "Tenement"
    label <- nm
    list(label = label, colour = cols[[g]][1], colourDark = cols[[g]][2], story = story(nm, gg, st[!hub & lab != g, ]),
         tag = paste0(round(100 * sum(gg$hh) / tot_hh), "%"),
         html = paste0("<strong>", label, "</strong><br>", traits, "<br><br>", k100(sum(gg$hh)), " households, ", k100(sum(gg$people)), " residents<br>About ", k100(sum(gg$jobs)),
                       " jobs people travel to<br><br><em>What stands out compared with the rest of the city</em><br>",
                       paste0("<strong>", tt$phrase, "</strong>: ", tt$note, " (", sprintf("%.1f", tt$effect), ")", collapse = "<br>"),
                       if (nrow(te)) paste0("<br><br><em>Also stands out</em><br>", paste0(te$phrase, ": ", te$note, " (", sprintf("%.1f", te$effect), ")", collapse = "<br>")) else "",
                       "<br><br>", facts(gg), "<br><br>How firm: ", verdict(stab), " (", sprintf("%.2f", stab), ")")) })
  hj <- st[hub, ]
  zones[[length(zones) + 1]] <- list(label = "Jobs sites and city-centre jobs (not clusters)", colour = jobs_col[1], colourDark = jobs_col[2],
    story = paste0("Not a cluster. Nine small areas that look like business parks, hospitals and campuses (I haven't checked each one on the ground) hold about ", k100(sum(hj$jobs)),
                   " jobs but only ", k100(sum(hj$hh)), " households, and are left out of the clustering. The pale blob over the middle of the city is the jobs of the city centre, about ",
                   k100(sum(st$jobs[st$site == "city centre"])), "; the households there are clustered like everyone else."),
    tag = paste0(round(100 * sum(hj$hh) / tot_hh), "%"),
    html = paste0("<strong>Jobs sites</strong><br>Not clusters: the nine jobs sites are left out of the clustering and drawn over every version. The pale blob over the middle of the city is the jobs of the city centre only (Old Town, Princes Street, the New Town, Dean Village, Tollcross, the Meadows, Canongate); the households there are clustered like everywhere else. ",
                  "The nine jobs sites are small areas inside South Gyle and Edinburgh Park, Fernieside and Moredun South, Craigleith, Orchard Brae and Crewe Toll, Currie West, East Craigs North, Dalmeny and Newbridge, Blackford, West Mains and Mayfield Road, Broomhouse and Bankhead, and Merchiston and Greenhill.",
                  "<br>All are wider areas with many more jobs than working residents; for the jobs sites I took the least built-up small area in each.",
                  "<br><br>", k100(sum(hj$hh)), " households, ", k100(sum(hj$jobs)), " jobs people travel to"))
  zs[, li] <- ifelse(hub, length(zones) - 1L, match(lab, gid) - 1L)
  q <- tq[tq$groups == k, ]
  same <- if (k == 2) "" else paste0("<br>How alike this is to the ", k - 1, "-cluster version: ", sprintf("%.2f", q$agreement_with_previous), " (1 would mean one cluster had simply split in two).")
  levels[[li]] <- list(name = as.character(k), zones = zones,
    intro = paste0("Edinburgh's small areas sorted into ", k, " clusters, worked out afresh for this number. Each cluster is described by what stands out about it compared with the rest of the city ",
                   "(the number in brackets is how far, in city-wide standard deviations; 0.8 or more is a large difference; for a label that combines two measures it is their average). ",
                   "Clusters with similar colours are alike on the measures.",
                   "<br><br>How clearly the clusters separate: ", signif(q$silhouette, 2), " out of 1 (0.5 or more would be clear clusters; below 0.25 they blur into each other). Least firm cluster: ", verdict(q$least_stable), " (", sprintf("%.2f", q$least_stable), ").", same))
}
ar <- edmap_areas(s |> mutate(name = dz_name), name = "name", tolerance_m = 15)
size <- pmax(st$people, st$jobs)
on_site <- suppressWarnings(st_coordinates(st_point_on_surface(st_geometry(s))))
clat <- ifelse(hub, on_site[, 2], st$lat); clon <- ifelse(hub, on_site[, 1], st$lon)
pc <- function(x) paste0(round(100 * x), "%")
for (i in seq_along(ar)) {
  r <- st[i, ]
  ar[[i]]$zs <- as.list(zs[i, ]); ar[[i]]$lat <- round(clat[i], 5); ar[[i]]$lon <- round(clon[i], 5); ar[[i]]$r <- round(5.5 * sqrt(size[i]))
  what <- if (hub[i]) "Jobs site: not a cluster" else "Cluster: {zone}"
  ar[[i]]$html <- paste0("<strong>", r$dz_name, "</strong><br>", what, "<br><br>", format(r$hh, big.mark = ","), " households, ", format(r$people, big.mark = ","), " residents",
    "<br>About ", k100(r$jobs), " jobs people travel to<br><br>", facts(r))
}
# the city-centre jobs as one faint blob under the circles (circle view only), placed at the jobs-weighted middle; its households are clustered as usual
ctr <- st$site == "city centre"; cs <- st[ctr, ]
blob <- ar[[which(ctr)[1]]]
blob$name <- "City-centre jobs"; blob$rings <- list(); blob$only <- "circles"; blob$alpha <- 0.38; blob$zs <- as.list(2:5)   # jobs-site zone at each level
blob$lat <- round(weighted.mean(cs$lat, cs$jobs), 5); blob$lon <- round(weighted.mean(cs$lon, cs$jobs), 5)
blob$r <- round(5.5 * sqrt(sum(cs$jobs)))
blob$html <- paste0("<strong>City-centre jobs</strong><br>Not a cluster: about ", k100(sum(cs$jobs)), " jobs across ", nrow(cs), " small areas, drawn as one faint blob. The ", k100(sum(cs$hh)), " households here are clustered like everyone else (the circles on top).<br><br>",
  "Residents: ", k100(sum(cs$people)), "<br><br>", facts(cs))
ar[[length(ar) + 1]] <- blob
edmap_zones_write("clusters", areas = ar, levels = levels, level = 1, levels_label = "Number of clusters",
  title = "Clusters",
  lede = "Edinburgh's small areas sorted into two to five clusters, each worked out afresh and described by what stands out about it. A look for interesting separations, not general rules.",
  hint = "Each circle is a small area, sized by its residents or the jobs people travel to, whichever is larger. Click a cluster in the list, or a circle on the map, for its figures.",
  note = paste("Experimental. The clusters come from sorting", sum(!hub), "census data zones on fifteen measures: jobs, car ownership, tenure, house type, how people get to work, workers per resident,",
               "cycle hangar requests, collision cost, low traffic streets and 20-minute neighbourhoods. Each number of clusters is a fresh clustering, so clusters can regroup from one to the next.",
               "These are interesting separations, not general rules. The data runs as a gradient with no sharp gaps (clearly separate clusters would score 0.5 or more on the separation figure; the best here is 0.25),",
               "so where one cluster ends and the next begins is partly a choice. Read what separates the clusters, not the lines between them.",
               "I stopped at five: a sixth cluster only splits off a further small group (", min(tq$smallest_group[tq$groups == 6]), " areas) and the separation falls to ", signif(tq$silhouette[tq$groups == 6], 2), ".",
               "The names are my shorthand. Under each is what stands out about it; labels that combine two measures (20-minute walkers, bus dependent, drivers) are used only when both parts stand out. Wannabe cyclists are households asking the council for a cycle hangar space.",
               "Colours follow how alike the clusters are.",
               "Each cluster also shows how firm it is when the data is resampled.",
               "Jobs are people who travel to work in an area (Census 2022, with home working still high), counted for about 110 wider areas and shared out. Area edges are approximate.",
               "The jobs sites are not a cluster: they are picked by a rule, left out of the clustering, and have not been checked on the ground. The pale blob over the city centre shows its jobs only; its households are clustered like everyone else."),
  source = "Scotland's Census 2022; Edinburgh collision, hangar and neighbourhood analysis",
  views = list(list(label = "Whole city", bbox = "all"), list(label = "Centre", bbox = c(-3.26, 55.92, -3.13, 55.985))),
  rank_title = "Clusters", stories_title = "About each cluster")
