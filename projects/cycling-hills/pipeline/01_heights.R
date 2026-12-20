# Ground heights for Edinburgh, every 8 metres, from the Scottish Government's laser survey (LiDAR phase 5, bare ground).
# Crown copyright Scottish Government and Fugro (2021); Open Government Licence v3. https://registry.opendata.aws/scottish-lidar/
# Run from the repo root. Reads only the small 8 m copy held inside each file (around 35 MB in all), and keeps it outside git.
suppressMessages({library(terra); library(sf)})
to <- "../../local only/terrain/edinburgh-lidar-8m"; dir.create(to, recursive = TRUE, showWarnings = FALSE)
url <- "/vsicurl/https://srsp-open-data.s3.eu-west-2.amazonaws.com/lidar/phase-5/dtm/27700/gridded/"
Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR", CPL_VSIL_CURL_ALLOWED_EXTENSIONS = ".tif")
tiles <- setdiff(paste0(rep(c("NT16", "NT17", "NT26", "NT27", "NT36", "NT37"), each = 4), c("NE", "NW", "SE", "SW")), "NT37NE")   # NT37NE is all sea
for (t in tiles) { f <- file.path(to, paste0(t, "_8m.tif")); if (file.exists(f)) next
  gdal_utils("translate", paste0(url, t, "_50CM_DTM_PHASE5.tif"), f, options = c("-ovr", "3", "-co", "COMPRESS=DEFLATE"), quiet = TRUE); r <- rast(f); stopifnot(res(r)[1] == 8); cat(t, round(file.size(f) / 1e6, 1), "MB\n") }
h <- do.call(merge, lapply(list.files(to, "_8m.tif$", full.names = TRUE), rast)); names(h) <- "height"
writeRaster(h, file.path(to, "heights.tif"), overwrite = TRUE); cat("area with heights:", round(100 * global(!is.na(h), "mean")[1, 1]), "% of the window; from", round(minmax(h)[1]), "to", round(minmax(h)[2]), "m\n")
