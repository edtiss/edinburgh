# How people in each council ward get to work, Scotland's Census 2022 (UV701), added up from output areas by where people live.
# Run from the repository root:  Rscript projects/commuting/pipeline/make_wards.R
# Needs the census topic tables downloaded to the folder below (not stored in this repository). Writes data/wards.csv. @edtiss
source("R/oa_wards.R")
x <- read.csv("E:/emtis/Documents/R code/local only/census2022-oa/UV701 - Method of travel to work.csv", skip = 3, check.names = FALSE, encoding = "UTF-8")
names(x)[1] <- "oa"; x <- x[grepl("^S00", x$oa), ]
n <- function(v) as.numeric(gsub("-", "0", v))
d <- data.frame(oa = x$oa, all = n(x[[2]]), home = n(x[[3]]), drive = n(x[[4]]), passenger = n(x[[5]]) + n(x[[6]]), walk = n(x[[8]]),
                cycle = n(x[[9]]), bus = n(x[[10]]), rail = n(x[[11]]) + n(x[[12]]), other = n(x[[7]]) + n(x[[13]]))
stopifnot(ncol(x) == 13)
a <- merge(oa_wards(), d, by = "oa")
s <- aggregate(. ~ ward, a[, -1], sum)
s <- rbind(s, data.frame(ward = "Edinburgh", t(colSums(s[, -1]))))
w <- cbind(ward = s$ward, workers = s$all, round(100 * s[, c("home", "drive", "passenger", "walk", "cycle", "bus", "rail", "other")] / s$all, 1))
write.csv(w, "projects/commuting/data/wards.csv", row.names = FALSE)
print(w[order(-w$cycle), ])
