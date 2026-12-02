# Bedrooms against need on the census's own Bedroom Standard (occupancy rating, table UV415). Reads the downloads in the housing
# project (read only). Run from the repository root.  @edtiss
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing"
x <- read.csv(file.path(src, "cache/census2022_occupancy.csv"), skip = 10, header = TRUE, check.names = FALSE)
x <- x[x[[1]] == "Households", 2:4]; names(x) <- c("area", "rating", "n"); x$rating <- trimws(x$rating)
cls <- c("Too few bedrooms" = "-1", "Number needed" = ": 0", "One spare" = "+1", "Two or more spare" = "+2")
x$class <- NA; for (k in names(cls)) x$class[grepl(cls[[k]], x$rating, fixed = TRUE)] <- k
x <- x[!is.na(x$class), ]
w <- read.csv(file.path(src, "data/market_weights.csv"))
share <- function(a) { s <- x[x$area == a, ]; v <- tapply(s$n, factor(s$class, names(cls)), sum); stopifnot(!anyNA(v)); 100 * v / sum(v) }
nb <- setdiff(w$area, "City of Edinburgh")
out <- rbind(edinburgh = share("City of Edinburgh"),
             weighted = Reduce(`+`, lapply(seq_len(nrow(w)), function(i) w$weight[i] * share(w$area[i]))) / sum(w$weight),
             neighbours = Reduce(`+`, lapply(nb, share)) / length(nb))
out <- data.frame(view = rownames(out), out, check.names = FALSE, row.names = NULL)
write.csv(out, "projects/housing/data/census_occupancy.csv", row.names = FALSE)
print(out, digits = 3); print(x[x$area == "City of Edinburgh", c("rating", "n")])
