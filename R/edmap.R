# ==============================================================================
# edmap.R - write an interactive @edtiss map from R.
#
# Every map on the site uses one engine (assets/edmap/edmap.js): a dark stage,
# dots sized and coloured by a value, a ranked list beside it, no map tiles.
# From R you only hand over the numbers; this writes two files:
#   maps/<name>.json   the data and settings
#   maps/<name>.html   a page that draws it (open it via the site, or embed it)
#
#   source("R/edmap.R")
#   edmap_write("bus-hotspots",
#     lat = cells$lat, lon = cells$lon,
#     values = list(Average = cells$avg, `Jan 2014` = cells$jan14),
#     share  = cells$near_stop,                 # optional 0-1, toggles a blue-red view
#     title = "Edinburgh Bus Hotspots", source = "Lothian Buses GPS (CC BY 4.0)",
#     value = list(label = "Bus-hours lost per day", unit = "h/day", short = "h",
#                  max = 12, ramp = "heat", ends = c("Less", "12+")))
#
# Then in a .qmd page:   edmap_embed("bus-hotspots")
#
# value$ramp is one of the JCO ramps: "heat" (harm, delay), "seq" (amounts),
# "div" (above / below a mid-point). Areas (wards, zones) go in with
# edmap_areas(sf_object, value = "col", name = "col").
# Needs: jsonlite; sf only for edmap_areas(). @edtiss
# ==============================================================================

edmap_write <- function(name, lat, lon, values, label = NULL, share = NULL,
                        title = NULL, lede = NULL, facts = NULL, note = NULL, source = NULL,
                        value = list(), share_opts = NULL, filter = NULL, views = NULL,
                        landmarks = NULL, rank = list(title = "Top places", n = 15),
                        areas = NULL, theme = "dark", sets_label = "Show", size = NULL,
                        dir = "maps") {
  stopifnot(length(lat) == length(lon), is.list(values), !is.null(names(values)))
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  # I() keeps vectors as JSON arrays even when they hold one value
  r <- function(x, d) if (is.null(x)) NULL else I(round(as.numeric(x), d))
  data <- list(lat = r(lat, 5), lon = r(lon, 5),
               values = lapply(values, r, d = 3))
  if (!is.null(label)) data$label <- I(as.character(label))
  if (!is.null(share)) data$share <- r(share, 3)
  if (!is.null(landmarks))                                   # data.frame(name, lat, lon)
    landmarks <- unname(lapply(seq_len(nrow(landmarks)), function(i)
      list(landmarks$name[i], landmarks$lat[i], landmarks$lon[i])))
  cfg <- list(title = title, lede = lede, facts = as.list(facts), note = note, source = source,
              theme = theme, value = value, sets = as.list(names(values)), setsLabel = sets_label,
              share = share_opts, filter = filter, views = views, landmarks = landmarks,
              rank = rank, size = size, areas = areas, data = data)
  cfg <- cfg[!vapply(cfg, is.null, logical(1))]
  json <- file.path(dir, paste0(name, ".json"))
  jsonlite::write_json(cfg, json, auto_unbox = TRUE, digits = NA, null = "null", na = "null")
  html <- file.path(dir, paste0(name, ".html"))
  writeLines(c(
    "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">",
    "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    sprintf("<title>%s</title>", if (is.null(title)) name else title),
    "<link rel=\"preconnect\" href=\"https://fonts.googleapis.com\">",
    "<link href=\"https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&display=swap\" rel=\"stylesheet\">",
    "<link rel=\"stylesheet\" href=\"../assets/edmap/edmap.css\">",
    "<style>body{margin:0;padding:20px 16px 28px;background:#fff}body.embed{padding:0}</style>",
    "</head><body><div id=\"map\"></div>",
    "<script src=\"../assets/edmap/edmap.js\"></script>",
    "<script>if(/[?&]embed=1/.test(location.search))document.body.classList.add('embed');",
    sprintf("EdMap.load('#map', '%s.json');", name),
    "// tell the page around an embedded map how tall it is",
    "if (window.parent !== window) new ResizeObserver(function () {",
    "  window.parent.postMessage({ edmapHeight: document.documentElement.scrollHeight }, '*');",
    "}).observe(document.body);</script>",
    "</body></html>"), html)
  message("Wrote ", json, " and ", html)
  invisible(html)
}

# Polygons (sf) to the engine's area format, simplified so the JSON stays small.
edmap_areas <- function(x, value = NULL, name = NULL, tolerance_m = 20) {
  x <- sf::st_transform(sf::st_simplify(sf::st_transform(x, 27700), dTolerance = tolerance_m), 4326)
  geoms <- sf::st_geometry(sf::st_cast(x, "MULTIPOLYGON"))
  lapply(seq_along(geoms), function(i) {
    rings <- unlist(lapply(geoms[[i]], function(poly) lapply(poly, function(m) round(m[, 1:2], 5))),
                    recursive = FALSE)
    list(name = if (!is.null(name)) as.character(x[[name]][i]) else NULL,
         v = if (!is.null(value)) x[[value]][i] else NULL,
         rings = lapply(rings, function(m) unname(split(m, seq_len(nrow(m))))))
  })
}

# Drop a map into a Quarto page. height (px) is a starting guess: the frame then
# grows or shrinks to fit the map (assets/edmap-frames.html).
edmap_embed <- function(name, height = 760, root = "../..") {
  src <- sprintf("%s/maps/%s.html?embed=1", root, name)
  htmltools::tagList(
    htmltools::tags$iframe(src = src, class = "edmap-frame", loading = "lazy",
                           title = name, style = sprintf("height:%dpx", height)),
    htmltools::tags$p(class = "edmap-open",
                      htmltools::tags$a(href = sprintf("%s/maps/%s.html", root, name),
                                        "Open the map full screen")))
}
