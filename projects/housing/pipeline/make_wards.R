# Housing by council ward, Scotland's Census 2022 (tenure UV404, occupancy rating UV415), added up from output areas.
# Run from the repository root:  Rscript projects/housing/pipeline/make_wards.R
# Needs the census topic tables downloaded to the folder below (not stored in this repository). Writes data/wards.csv. @edtiss
source("R/oa_wards.R")
cen <- "E:/emtis/Documents/R code/local only/census2022-oa/"
rd <- function(f) { x <- read.csv(paste0(cen, f), skip = 3, check.names = FALSE, encoding = "UTF-8"); names(x)[1] <- "oa"; x[grepl("^S00", x$oa), ] }
t <- rd("UV404 - Household tenure - Households.csv"); o <- rd("UV415 - Occupancy rating for bedrooms.csv")
n <- function(x) as.numeric(gsub("-", "0", x))
a <- merge(oa_wards(), data.frame(oa = t$oa, all = n(t[[2]]), outright = n(t[[4]]), mortgage = n(t[[5]]) + n(t[[6]]) + n(t[[7]]),
                                  social = n(t[[8]]), private = n(t[[9]])), by = "oa")
a <- merge(a, data.frame(oa = o$oa, spare2 = n(o[[3]]), crowded = n(o[[6]])), by = "oa")
s <- aggregate(cbind(all, outright, mortgage, social, private, spare2, crowded) ~ ward, a, sum)
p <- function(x) round(100 * x / s$all, 1)
w <- data.frame(ward = s$ward, households = s$all, outright = p(s$outright), mortgage = p(s$mortgage), social = p(s$social),
                private = p(s$private), spare_2plus = p(s$spare2), overcrowded = p(s$crowded))
e <- colSums(s[, -1]); ed <- function(x) round(100 * x / e[["all"]], 1)
w <- rbind(w, data.frame(ward = "Edinburgh", households = e[["all"]], outright = ed(e[["outright"]]), mortgage = ed(e[["mortgage"]]),
                         social = ed(e[["social"]]), private = ed(e[["private"]]), spare_2plus = ed(e[["spare2"]]), overcrowded = ed(e[["crowded"]])))
write.csv(w, "projects/housing/data/wards.csv", row.names = FALSE)
print(w)
