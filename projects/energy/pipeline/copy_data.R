# Copies the finished results the Energy page shows from the energy model (read only). Run from the
# repository root: source("projects/energy/pipeline/copy_data.R")  @edtiss
src <- "E:/emtis/Documents/R code/on GitHub/edinburgh-energy/output"
dir.create("projects/energy/data", showWarnings = FALSE, recursive = TRUE)
for (f in c("edinburgh_by_place_source.csv", "sensitivity.csv"))
  stopifnot(file.copy(file.path(src, f), file.path("projects/energy/data", f), overwrite = TRUE))
stopifnot(file.copy(file.path(src, "map.html"), "maps/energy.html", overwrite = TRUE))
source("projects/energy/pipeline/theme_map.R")        # light and dark, JCO colours

# add the sources to the Data sources page, once
f <- "words/data-sources.md"; x <- paste(readLines(f, encoding = "UTF-8", warn = FALSE), collapse = "\n")
if (!grepl("## Energy", x, fixed = TRUE)) {
  new <- paste0("## Energy\n\n| Data | Source | Dates |\n|---|---|---|\n",
    "| Power station output and demand | [Elexon BMRS](https://bmrs.elexon.co.uk/) and [National Energy System Operator](https://www.neso.energy/data-portal) | November 2025 to November 2026 |\n",
    "| Network lines and transformers | [Electricity Ten Year Statement](https://www.neso.energy/publications/electricity-ten-year-statement-etys/etys-documents-and-appendices) 2025 | |\n",
    "| Edinburgh loads and measured line flows | [SP Energy Networks](https://spenergynetworks.opendatasoft.com) (CC BY 4.0) | 2026 |\n",
    "| Solar output | Sheffield Solar PV_Live | |\n",
    "| Published regional mix, for comparison | [Carbon Intensity API](https://carbonintensity.org.uk/) | |\n",
    "| Station and line positions | Renewables register and [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL) | |\n\n")
  writeLines(sub("## Maps", paste0(new, "## Maps"), x, fixed = TRUE), f, useBytes = TRUE)
}
