# Bedrooms needed against bedrooms lived in, Edinburgh 2022, when households with dependent children
# get one spare room. Repeats the estimate in the housing project (04_homes.R, sections 6 and 7; read
# only), which only saves it by bedrooms needed, and adds the spare room by household type. Run from
# the website's root: source("projects/housing/pipeline/children_spare.R")  @edtiss
local({
  src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing"
  at <- function(...) file.path(src, ...)
  census <- function(f) {
    x <- grep("^\"Households\",", readLines(at("cache", f)), value = TRUE)
    d <- read.csv(text = x, header = FALSE)[, 2:4]; names(d) <- c("area", "group", "n")
    d$group <- trimws(d$group); d[d$area == "City of Edinburgh", ]
  }
  rules <- read.csv(at("inputs", "bedroom_need_rules.csv"))
  types <- census("census2022_household_types.csv")
  rules$households <- types$n[match(rules$census_household_type, types$group)]
  kids <- census("census2022_children.csv")
  big <- which(rules$census_household_type == "Other households: Two adults and three or more children")
  two <- which(rules$census_household_type == "One family household: Married or civil partnership couple: Two or more dependent children")
  rules$households[big] <- kids$n[kids$group == "Other households: Two adults and three or more children"]
  rules$households[two] <- rules$households[two] - rules$households[big]
  by_size <- read.csv(at("data", "bedrooms_by_household_size.csv"))
  sizes <- c("One person", "Two people", "Three people", "Four or more")
  mix <- sapply(sizes, function(s) by_size$households[by_size$household == s])
  fit <- t(sapply(strsplit(as.character(rules$household_sizes), " "), function(s) as.numeric(1:4 %in% as.integer(s))))
  n_size <- colSums(mix) * sum(rules$households) / sum(colSums(mix))
  for (i in 1:500) { fit <- sweep(fit, 2, n_size / colSums(fit), "*"); fit <- fit * (rules$households / rowSums(fit)) }
  joint5 <- fit %*% t(sweep(mix, 2, colSums(mix), "/"))
  joint <- cbind(joint5[, 1:3], joint5[, 4] + joint5[, 5])
  flows <- function(need) {
    d <- expand.grid(needed = 1:4, lived_in = 1:4)
    d$households <- round(mapply(function(n, k) sum(joint[need == n, k]), d$needed, d$lived_in))
    d[order(d$needed, d$lived_in), ]
  }
  # check: without any spare room this is the housing project's own table
  stopifnot(all(abs(flows(rules$bedrooms_needed)$households - read.csv(at("data", "bedroom_flows.csv"))$households) <= 1))
  # only households with dependent children ("No children" and "non-dependent" must not count)
  family <- grepl("dependent child|three or more children", rules$census_household_type) &
    !grepl("No children|non-dependent", rules$census_household_type)
  stopifnot(any(family), all(rules$bedrooms_needed[family] >= 2))
  print(rules$census_household_type[family])
  out <- flows(pmin(rules$bedrooms_needed + family, 4))
  write.csv(out, "projects/housing/data/bedroom_flows_children.csv", row.names = FALSE)
  need <- pmin(rules$bedrooms_needed + family, 4)
  cat("family households:", sum(rules$households[family]), "of", sum(rules$households), "\n")
  cat("needing, % 1/2/3/4+:", round(100 * tapply(rules$households, factor(need, 1:4), sum) / sum(rules$households), 1), "\n")
  cat("living in, % :", round(100 * colSums(joint) / sum(joint), 1), "\n")
  lived <- col(joint)
  cat("families with fewer rooms than need + 1, %:", round(100 * sum(joint[family, ] * (lived[family, ] < need[family])) / sum(joint[family, ])), "\n")
  cat("families with fewer rooms than need, %:", round(100 * sum(joint[family, ] * (lived[family, ] < rules$bedrooms_needed[family])) / sum(joint[family, ])), "\n")
})
