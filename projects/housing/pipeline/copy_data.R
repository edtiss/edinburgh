# Copies the finished tables the Housing page draws from the housing project (read only). Run from
# the repository root: source("projects/housing/pipeline/copy_data.R")  @edtiss
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-housing/data"
out <- "projects/housing/data"; dir.create(out, showWarnings = FALSE)
for (f in c("area_series.csv", "bedroom_flows_by_area.csv", "tenure_survey.csv", "dwellings.csv"))
  stopifnot(file.copy(file.path(src, f), file.path(out, f), overwrite = TRUE))
stopifnot(file.copy(file.path(dirname(src), "charts/website/commute_map.svg"), file.path(out, "commute_map.svg"), overwrite = TRUE))
