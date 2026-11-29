# Copies the finished tables the Housing page draws from the housing project (read only). Run from
# the repository root: source("projects/housing/pipeline/copy_data.R")  @edtiss
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/data"
out <- "projects/housing/data"; dir.create(out, showWarnings = FALSE)
for (f in c("scotland_comparison.csv", "dwellings.csv", "market_comparison.csv", "market_weights.csv", "house_prices_long.csv"))
  stopifnot(file.copy(file.path(src, f), file.path(out, f), overwrite = TRUE))
