# 20-minute neighbourhoods by council ward: households that pass the basic needs test, walking and cycling,
# and households on low traffic streets, from the postcode results already in maps/neighbourhoods.json.
# Run from the repository root:  Rscript projects/neighbourhoods/pipeline/make_wards.R
# Writes projects/neighbourhoods/data/wards.csv. Needs the local census postcode index (households per postcode). @edtiss
index <- "E:/emtis/Downloads/census_2022_index.zip"
d <- jsonlite::read_json("maps/neighbourhoods.json", simplifyVector = FALSE)
hh <- read.csv(unz(index, "Census_2022_Index/Postcode_To_OA.csv")); names(hh) <- c("postcode", "oa", "households", "people")
hh$code <- gsub(" ", "", toupper(hh$postcode))

basic <- unlist(d$levels[[1]]) + 1                       # which of the 12 distances are the basic needs
stopifnot(length(basic) == 6)
lim <- lapply(d$limits[c("walk", "cycle")], unlist)
pc <- do.call(rbind, lapply(names(d$postcodes), function(code) {
  p <- d$postcodes[[code]]; m <- unlist(p[8:19])[basic]
  data.frame(code = code, ward = d$wards[[p[[7]] + 1]], low = p[[32]] != -1,
             walk = all(m <= lim$walk[basic]), cycle = all(m <= lim$cycle[basic]))
}))
pc$households <- hh$households[match(pc$code, hh$code)]
stopifnot(!anyNA(pc$households))

by <- split(pc, pc$ward)
w <- do.call(rbind, lapply(names(by), function(n) {
  x <- by[[n]]; h <- sum(x$households); s <- function(k) round(100 * sum(x$households * k) / h, 1)
  data.frame(ward = n, households = h, walking = s(x$walk), cycling = s(x$cycle), low_traffic = s(x$low),
             both_walking = s(x$walk & x$low), both_cycling = s(x$cycle & x$low))
}))
w <- w[order(-w$walking), ]
write.csv(w, "projects/neighbourhoods/data/wards.csv", row.names = FALSE)
print(w); cat(sum(w$households), "households\n")
