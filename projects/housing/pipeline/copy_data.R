# Copies the finished tables the Housing page draws from the housing project (read only). Run from
# the repository root: source("projects/housing/pipeline/copy_data.R")  @edtiss
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/data"
out <- "projects/housing/data"; dir.create(out, showWarnings = FALSE)
for (f in c("commuter_area.csv", "earnings.csv", "minimum_wage.csv", "rents.csv", "house_prices_long.csv",
            "bedroom_flows.csv"))
  stopifnot(file.copy(file.path(src, f), file.path(out, f), overwrite = TRUE))
source("projects/housing/pipeline/children_spare.R")      # a spare room for households with children
