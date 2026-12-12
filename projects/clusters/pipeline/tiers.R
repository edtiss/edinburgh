# Classifying Edinburgh's data zones into 2, 3, 4, 5 and 6 groups. Each number of groups is worked out from scratch
# (k-means, 50 random starts, on the 15 measures), so a 4-group answer is not a 3-group answer with one group split:
# groups can regroup freely from one level to the next. Within each level groups are numbered from the most car-free,
# densest end of the city to the most car-based end.
# The nine jobs sites are left out (picked by a rule, see assign_zones.R) and sit on top of every level.
# Reports, for each level, how well separated the groups are and how stable they are when the data is resampled.
# Run from the repository root after make_zones.R and assign_zones.R.  @edtiss
suppressPackageStartupMessages({library(dplyr); library(cluster)})
select <- dplyr::select
w <- readRDS("projects/clusters/data/zones_work.rds"); vars <- w$vars
z <- read.csv("projects/clusters/data/data_zones.csv") |> select(dz, zone, site, jobs)
d <- w$d |> inner_join(z, "dz") |> mutate(hub = site == "jobs site")      # the nine jobs sites are left out of the clustering; city-centre households are clustered like everyone else
t <- d[!d$hub, ]
x <- scale(t[vars]); x[is.na(x)] <- 0
dm <- dist(x)
pc1 <- prcomp(x)$x[, 1]; if (cor(pc1, x[, "p_nocar"]) < 0) pc1 <- -pc1       # high = car-free, dense end of the city
KS <- 2:6
set.seed(7)
order_groups <- function(cl) match(cl, order(-tapply(pc1, cl, mean)))       # 1 = most car-free end
for (k in KS) t[[paste0("t", k)]] <- order_groups(kmeans(x, k, nstart = 50, iter.max = 100)$cluster)

stab <- function(k, B = 100) {                       # bootstrap stability (Jaccard), Hennig 2007
  lab <- t[[paste0("t", k)]]; jac <- matrix(NA, B, k)
  for (b in 1:B) { i <- sample(nrow(x), replace = TRUE); cen <- kmeans(x[i, ], k, nstart = 10, iter.max = 100)$centers
    pred <- apply(x, 1, function(r) which.min(colSums((t(cen) - r)^2)))
    for (g in 1:k) { a <- lab == g; jac[b, g] <- max(sapply(1:k, function(q) { bb <- pred == q; sum(a & bb) / sum(a | bb) })) } }
  colMeans(jac)
}
ari <- function(a, b) { tb <- table(a, b); s <- function(v) sum(choose(v, 2)); N <- sum(tb)
  e <- s(rowSums(tb)) * s(colSums(tb)) / choose(N, 2); (s(tb) - e) / (0.5 * (s(rowSums(tb)) + s(colSums(tb))) - e) }
J <- lapply(KS, stab)
q <- do.call(rbind, lapply(seq_along(KS), function(i) { k <- KS[i]; lab <- t[[paste0("t", k)]]; j <- J[[i]]
  data.frame(groups = k, silhouette = round(mean(silhouette(lab, dm)[, 3]), 3), least_stable = round(min(j), 2), mean_stability = round(mean(j), 2),
             smallest_group = min(table(lab)),
             agreement_with_previous = if (k == 2) NA else round(ari(lab, t[[paste0("t", k - 1)]]), 2)) }))
cat("HOW GOOD IS EACH LEVEL? (silhouette: 0.26-0.5 weak, below 0.25 none; stability above 0.75 stable;\nagreement = adjusted Rand index with the level above, 1 = just one group split)\n"); print(q, row.names = FALSE)
write.csv(q, "projects/clusters/data/tiers_quality.csv", row.names = FALSE)
write.csv(do.call(rbind, lapply(seq_along(KS), function(i) data.frame(groups = KS[i], group = 1:KS[i], size = as.vector(table(t[[paste0("t", KS[i])]])), stability = round(J[[i]], 2)))),
          "projects/clusters/data/tiers_group_stability.csv", row.names = FALSE)

pct <- function(a, b) round(100 * sum(a) / sum(b))
prof <- function(g) t |> group_by(group = .data[[g]]) |> summarise(
  dzs = n(), households = sum(hh), people = sum(people), jobs = round(sum(jobs)),
  no_car = pct(no_car, hh), flats = pct(flats, hh), social = pct(social, hh), private = pct(private, hh),
  walk = pct(walk, trav), cycle = pct(cycle, trav), bus = pct(bus, trav), car = pct(car, trav),
  workers_per_100 = pct(workers, people), walk10 = pct(walk15, hh), low_traffic = pct(lowtraf, hh),
  hangar_req_per_1000hh = round(1000 * sum(req) / sum(hh), 1), collision_gbp_per_hh = round(sum(coll) / sum(hh)),
  places = paste(head(names(sort(table(iz_name), decreasing = TRUE)), 4), collapse = "; "))
options(width = 400)
for (k in KS) { cat("\n===== ", k, "-FOLD =====\n", sep = ""); print(as.data.frame(prof(paste0("t", k))), row.names = FALSE) }

out <- bind_rows(t, d[d$hub, ]) |> mutate(across(matches("^t[0-9]$"), ~ ifelse(is.na(.), 0L, .)))
write.csv(out |> select(dz, dz_name, iz_name, ward, hub, site, hh, people, jobs, lat, lon, matches("^t[0-9]$"), all_of(vars)),
          "projects/clusters/data/tiers.csv", row.names = FALSE)
