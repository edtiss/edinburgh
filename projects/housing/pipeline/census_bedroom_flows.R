# Bedrooms needed (census Bedroom Standard) against bedrooms lived in. Run from the repository root.  @edtiss
# projects/housing/data/census_bedrooms_by_rating.csv is a table built in Scotland's Census flexible table builder (households by
# number of bedrooms and bedroom occupancy rating, council areas; Open Government Licence). Need = bedrooms - rating.
# The rating is only published as -1 or less, 0, +1 and +2 or more. -1 or less is read as exactly -1. For four and five bedroom
# homes rated +2 or more, need is set from how many live there (table MV406, read from the housing project), taking the larger number.
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing"
l <- readLines("projects/housing/data/census_bedrooms_by_rating.csv")
a <- grep("^\"Occupancy rating - 4 groups\",\"Council Area 2019\"", l) + 1; b <- grep("^\"Total\",", l)[1] - 1
t <- read.csv(text = l[a:b], header = FALSE)[, 1:7]; names(t) <- c("rating", "area", paste0("b", 1:5))
t$rating <- t$rating[t$rating != ""][cumsum(t$rating != "")]
t$r <- ifelse(grepl("+2", t$rating, fixed = TRUE), 2, ifelse(grepl("+1", t$rating, fixed = TRUE), 1, ifelse(grepl("-1", t$rating, fixed = TRUE), -1, 0)))
raw <- readLines(file.path(src, "cache/census2022_bedrooms_by_size_oa.csv")); raw <- raw[grep("^\"S00", raw)]
oa <- read.csv(text = raw, header = FALSE, na.strings = "-"); stopifnot(ncol(oa) == 121)
lookup <- read.csv(file.path(src, "inputs/council_output_areas.csv"))
codes <- c("City of Edinburgh" = "S12000036", "Midlothian" = "S12000019", "West Lothian" = "S12000040", "East Lothian" = "S12000010",
           "Fife" = "S12000047", "Falkirk" = "S12000014", "Scottish Borders" = "S12000026")
flows_for <- function(area) {
  v <- colSums(oa[oa[[1]] %in% lookup$OA2022[lookup$CA2019 == codes[[area]]], -1], na.rm = TRUE); stopifnot(sum(v) > 0)
  size <- sapply(1:5, function(beds) v[beds * 20 + 1:4 + 1])           # household size (1, 2, 3, 4+) by bedrooms
  x <- t[t$area == area, ]; stopifnot(nrow(x) == 4)
  out <- NULL; add <- function(need, lived, n) if (n > 0) out <<- rbind(out, data.frame(needed = min(need, 4), lived_in = min(lived, 4), n = n))
  for (i in 1:4) for (beds in 1:5) {
    n <- x[i, paste0("b", beds)]; r <- x$r[i]
    if (r == 2 && beds >= 4) {
      one <- min(size[1, beds], n); add(1, beds, one)
      if (beds == 4) add(2, beds, n - one) else { two <- min(size[2, beds], n - one); add(2, beds, two); add(3, beds, n - one - two) }
    } else add(beds - r, beds, n)
  }
  stopifnot(all(out$needed >= 1)); cbind(area = area, out)
}
all <- do.call(rbind, lapply(names(codes), flows_for))
w <- read.csv(file.path(src, "data/market_weights.csv")); weights <- setNames(w$weight / sum(w$weight), w$area)
nb <- setdiff(names(codes), "City of Edinburgh")
view <- function(name, use, scenario) {
  d <- all[all$area %in% names(use), ]; if (scenario == "everyone") d$needed <- pmin(d$needed + 1, 4)
  d$share <- d$n / ave(d$n, d$area, FUN = sum) * use[d$area]
  o <- aggregate(share ~ needed + lived_in, d, sum)
  o$households <- round(o$share * if (name == "edinburgh") sum(all$n[all$area == "City of Edinburgh"]) else 1e5)
  data.frame(view = name, scenario = scenario, needed = o$needed, lived_in = o$lived_in, households = o$households, percent = round(100 * o$share, 2))
}
out <- do.call(rbind, lapply(c("basic", "everyone"), function(s) rbind(view("edinburgh", c("City of Edinburgh" = 1), s), view("weighted", weights, s), view("neighbours", setNames(rep(1 / 6, 6), nb), s))))
write.csv(out, "projects/housing/data/census_bedroom_flows.csv", row.names = FALSE)
for (s in c("basic", "everyone")) { e <- out[out$view == "edinburgh" & out$scenario == s, ]; tot <- sum(e$households)
  cat("\n", s, " total", tot, "\n needed %:", round(100 * tapply(e$households, e$needed, sum) / tot, 1), "\n lived %:", round(100 * tapply(e$households, e$lived_in, sum) / tot, 1),
      "\n more than needed %:", round(100 * sum(e$households[e$lived_in > e$needed]) / tot, 1), " fewer %:", round(100 * sum(e$households[e$lived_in < e$needed]) / tot, 1), "\n") }
x <- t[t$area == "City of Edinburgh", ]; cat("4/5+ homes rated +2:", x$b4[x$r == 2], x$b5[x$r == 2], "\n")
