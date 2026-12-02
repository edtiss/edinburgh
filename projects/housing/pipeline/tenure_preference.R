# Where households live now and what they would most like to live in (Scottish Household Survey 2024, tables 1_1 and 1_25).
# Scotland only: the Edinburgh sample is too small to be split by current tenure. Run from the repository root.  @edtiss
library(readxl)
f <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/cache/shs_tenure.xlsx"
sheet <- function(n) { x <- as.data.frame(read_excel(f, sheet = n, col_names = FALSE, .name_repair = "minimal")); x[] <- lapply(x, as.character); x }
x <- sheet("1_25"); h <- which(x[[1]] == "council")[1]; head_ <- unlist(x[h, ]); s <- x[which(x[[1]] == "Scotland"), ]
now <- c("Owner occupied" = "Owner occupied", "Social rented" = "Social rented", "Private rented" = "Private rented")
want <- ifelse(grepl("^Owner", s[[2]]), "Owner occupied", ifelse(grepl("council|Housing assoc", s[[2]]), "Social rented",
        ifelse(grepl("^Private", s[[2]]), "Private rented", ifelse(s[[2]] %in% c("All", "Base"), NA, "Other or don't know"))))
t1 <- sheet("1_1"); h1 <- which(t1[[1]] == "council")[1]; col <- tail(which(!is.na(unlist(t1[h1, ]))), 1); stopifnot(t1[h1, col] == "2024")
share <- vapply(now, function(k) as.numeric(t1[t1[[1]] == "Scotland" & t1[[2]] == k, col][1]), 0)
flows <- do.call(rbind, lapply(names(now), function(k) {
  v <- suppressWarnings(as.numeric(s[[which(head_ == k)[1]]])); a <- tapply(v[!is.na(want)], want[!is.na(want)], sum, na.rm = TRUE)
  stopifnot(abs(sum(a) - 1) < 0.02)
  data.frame(from = k, to = names(a), n = round(1e5 * share[[k]] / sum(share) * as.numeric(a) / sum(a)))
}))
write.csv(flows, "projects/housing/data/tenure_preference.csv", row.names = FALSE)
print(flows, row.names = FALSE); print(round(tapply(flows$n, flows$to, sum) / sum(flows$n), 3))
