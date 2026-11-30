# The commuting and energy pictures, light and dark, taken from the interactive maps themselves
# with Microsoft Edge. Run from the repository root while the site is being previewed. @edtiss
edge <- "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
site <- "http://localhost:8791/edinburgh-analysis/maps/"
for (p in c("commuting", "energy")) for (t in c("light", "dark")) {
  out <- file.path(normalizePath(file.path("projects", p)), paste0("thumbnail", if (t == "dark") "-dark", ".png"))
  system2(edge, c("--headless=new", "--force-prefers-reduced-motion", "--hide-scrollbars", "--window-size=900,520", "--virtual-time-budget=15000",
                  paste0("--user-data-dir=", shQuote(file.path(tempdir(), paste0("edge-", p, t)))),
                  shQuote(paste0("--screenshot=", out)), shQuote(paste0(site, p, ".html?embed=1&thumb=1&theme=", t))), stderr = FALSE)
}
