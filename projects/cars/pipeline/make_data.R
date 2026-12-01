# Car and van ownership, Scotland's Census 2022 (UV405), by council ward and council area, with commuting by car (UV701).
# Run from the repository root:  Rscript projects/cars/pipeline/make_data.R
# Needs the census topic tables downloaded to the folder below, and local lookups (not stored in this repository). Writes data/*.csv. @edtiss
source("R/oa_wards.R")
cen <- "E:/emtis/Documents/R code/local only/census2022-oa/"
rd <- function(f) { x <- read.csv(paste0(cen, f), skip = 3, check.names = FALSE, encoding = "UTF-8"); names(x)[1] <- "oa"; x <- x[grepl("^S00", x$oa), ]
                    x[-1] <- lapply(x[-1], function(v) as.numeric(gsub("-", "0", v))); x }
car <- rd("UV405 - Car or van availability.csv"); names(car) <- c("oa", "households", "none", "one", "two", "three", "four_plus")
acc <- rd("UV402 - Accommodation type - Households.csv"); acc <- data.frame(oa = acc$oa, all = acc[[2]], flats = acc[[7]])
ten <- rd("UV404 - Household tenure - Households.csv"); ten <- data.frame(oa = ten$oa, social = ten[[8]], private = ten[[9]], owned = ten[[3]])
com <- rd("UV701 - Method of travel to work.csv")
com <- data.frame(oa = com$oa, workers = com[[2]], home = com[[3]], drive = com[[4]], passenger = com[[5]] + com[[6]])
a <- Reduce(function(x, y) merge(x, y, by = "oa"), list(car, acc, ten, com))
a$cars <- a$one + 2 * a$two + 3 * a$three + 4 * a$four_plus        # a minimum: four or more counted as four

# ---- Edinburgh, by ward ----
e <- merge(oa_wards(), a, by = "oa")
cols <- c("households", "none", "one", "two", "three", "four_plus", "cars", "workers", "home", "drive", "passenger")
w <- aggregate(e[cols], list(ward = e$ward), sum)
write.csv(w, "projects/cars/data/wards.csv", row.names = FALSE)

# ---- Edinburgh output areas grouped by how many households live in flats / rent privately ----
bins <- function(share, breaks, labels) cut(share, breaks, labels, include.lowest = TRUE)
ee <- e[e$households > 0, ]
by <- function(share, breaks, labels, name) {
  g <- bins(share, breaks, labels); s <- aggregate(ee[c("households", "none", "cars")], list(group = g), sum)
  s$areas <- as.vector(table(g)); data.frame(measure = name, s)
}
q <- seq(0, 1, 0.2); lab <- c("Under 20%", "20 to 40%", "40 to 60%", "60 to 80%", "80% or more")
fl <- by(ee$flats / ee$all, q, lab, "Households in flats")
pr <- by(ee$private / ee$all, q, lab, "Households renting privately")
write.csv(rbind(fl, pr), "projects/cars/data/by_area_type.csv", row.names = FALSE)

# ---- every council area ----
lk <- read.csv("E:/emtis/Documents/R code/local only/OD/OA_TO_HIGHER_AREAS.csv", check.names = FALSE); names(lk)[1] <- "oa"
nm <- read.csv(unz("E:/emtis/Downloads/census_2022_index.zip", "Census_2022_Index/Higher_Geographies_LookUps/Council Area 2019 Lookup.csv"))
names(nm) <- c("code", "council")
c2 <- merge(a, lk[c("oa", "CA2019")], by = "oa")
cc <- aggregate(c2[cols], list(code = c2$CA2019), sum); cc$council <- nm$council[match(cc$code, nm$code)]
write.csv(cc[order(cc$council), ], "projects/cars/data/councils.csv", row.names = FALSE)

# the census population gives cars per resident
print(w); print(cc[order(-cc$cars / cc$households), c("council", "households", "none", "cars")][1:6, ])
cat("Scotland:", sum(cc$none) / sum(cc$households), sum(cc$cars) / sum(cc$households), "\n")
print(rbind(fl, pr))
