# Edinburgh: where households live now and what they would most like to live in (Scottish Household Survey 2024, tables 1_1 and 1_25).
# The survey does not publish Edinburgh renters' answers on their own (too few), but it does publish owners' answers and everyone's.
# Renters (private and social together) are what is left: (everyone - owners x owners' share of households) / renters' share.
# Scotland, worked the same way, is printed as a sense check. Run from the repository root.  @edtiss
library(readxl)
f <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/cache/shs_tenure.xlsx"
sheet <- function(n) { x <- as.data.frame(read_excel(f, sheet = n, col_names = FALSE, .name_repair = "minimal")); x[] <- lapply(x, as.character); x }
pref <- sheet("1_25"); ten <- sheet("1_1")
h <- which(pref[[1]] == "council")[1]; head_ <- unlist(pref[h, ])
h1 <- which(ten[[1]] == "council")[1]; col <- tail(which(!is.na(unlist(ten[h1, ]))), 1); stopifnot(ten[h1, col] == "2024")
work <- function(area) {
  p <- pref[which(pref[[1]] == area), ]; p <- p[!p[[2]] %in% c("All", "Base"), ]
  want <- ifelse(grepl("^Owner", p[[2]]), "Own", ifelse(grepl("council|Housing assoc", p[[2]]), "Social rent",
          ifelse(grepl("^Private", p[[2]]), "Rent privately", "Other or don't know")))
  by <- function(k) { a <- tapply(as.numeric(p[[which(head_ == k)[1]]]), factor(want, c("Own", "Social rent", "Rent privately", "Other or don't know")), sum); a }
  share <- function(k) as.numeric(ten[which(ten[[1]] == area & ten[[2]] == k), col][1])
  o <- share("Owner occupied"); r <- share("Social rented") + share("Private rented"); o <- o / (o + r); r <- 1 - o
  owners <- by("Owner occupied"); renters <- (by("All") - o * owners) / r
  stopifnot(all(renters > -0.01), abs(sum(renters) - 1) < 0.02)
  renters <- pmax(renters, 0) / sum(pmax(renters, 0))
  rbind(data.frame(from = "Owners", to = names(owners), n = round(1e5 * o * as.numeric(owners) / sum(owners))),
        data.frame(from = "Renters", to = names(renters), n = round(1e5 * r * as.numeric(renters))))
}
ed <- work("Edinburgh, City of"); sc <- work("Scotland")
pc <- function(d) { d$pct <- round(100 * d$n / ave(d$n, d$from, FUN = sum), 1); d }
cat("EDINBURGH\n"); print(pc(ed), row.names = FALSE); cat("SCOTLAND (sense check)\n"); print(pc(sc), row.names = FALSE)
write.csv(ed, "projects/housing/data/tenure_preference.csv", row.names = FALSE)
