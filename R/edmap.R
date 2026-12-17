# ==============================================================================
# edmap.R - write an interactive @edtiss map from R.
#
# Every map on the site uses one engine (assets/edmap/edmap.js): a dark stage,
# dots sized and coloured by a value, a ranked list beside it, on a plain base map.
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
# basemap = "auto" (default) draws one plain base map, light or dark to match the
# reader's setting (Esri grey tiles, OpenStreetMap as a fallback); "none" draws no tiles.
# There is no background picker for readers. Needs: jsonlite; sf only for edmap_areas().
# ==============================================================================

edmap_write <- function(name, lat, lon, values, label = NULL, share = NULL,
                        title = NULL, lede = NULL, facts = NULL, note = NULL, source = NULL,
                        value = list(), share_opts = NULL, filter = NULL, views = NULL,
                        landmarks = NULL, rank = list(title = "Top places", n = 15),
                        areas = NULL, basemap = "auto", sets_label = "Show", size = NULL,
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
              basemap = basemap, value = value, sets = as.list(names(values)), setsLabel = sets_label,
              share = share_opts, filter = filter, views = views, landmarks = landmarks,
              rank = rank, size = size, areas = areas, data = data)
  cfg <- cfg[!vapply(cfg, is.null, logical(1))]
  json <- file.path(dir, paste0(name, ".json"))
  jsonlite::write_json(cfg, json, auto_unbox = TRUE, digits = NA, null = "null", na = "null")
  edmap_page(name, title, dir)
}

# The small HTML page that loads the engine and draws maps/<name>.json
edmap_page <- function(name, title, dir = "maps") {
  html <- file.path(dir, paste0(name, ".html"))
  writeLines(c(
    "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">",
    "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    sprintf("<title>%s</title>", if (is.null(title)) name else title),
    "<link rel=\"preconnect\" href=\"https://fonts.googleapis.com\">",
    "<link href=\"https://fonts.googleapis.com/css2?family=Source+Sans+3:wght@400;500;600&family=Source+Serif+4:wght@600&display=swap\" rel=\"stylesheet\">",
    "<link rel=\"stylesheet\" href=\"../assets/leaflet/leaflet.css\">",
    "<link rel=\"stylesheet\" href=\"../assets/edmap/edmap.css\">",
    "<style>body{margin:0;padding:20px 16px 28px;background:var(--ed-page)}body.ui-dark{background:var(--ed-page)}body.embed{padding:0;background:transparent}</style>",
    "</head><body><div id=\"map\"></div>",
    "<script src=\"../assets/colours.js\"></script>",
    "<script src=\"../assets/sun.js\"></script>",
    "<script src=\"../assets/leaflet/leaflet.js\"></script>",
    "<script src=\"../assets/edmap/edmap.js\"></script>",
    "<script>if(/[?&]embed=1/.test(location.search))document.body.classList.add('embed');",
    sprintf("EdMap.load('#map', '%s.json');", name),
    "// tell the page around an embedded map how tall it is, and ask for its light/dark setting",
    "if (window.parent !== window) window.parent.postMessage({ edmapReady: true }, '*');",
    "if (window.parent !== window) new ResizeObserver(function () {",
    "  window.parent.postMessage({ edmapHeight: document.documentElement.scrollHeight }, '*');",
    "}).observe(document.body);</script>",
    "</body></html>"), html)
  message("Wrote ", file.path(dir, paste0(name, ".json")), " and ", html)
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

# Drop a map into a Quarto page. fill = TRUE makes the map fill the window (use on a
# page of its own, see projects/<name>/map.qmd); otherwise height (px) is a starting
# guess and the frame grows or shrinks to fit the map (assets/edmap-frames.html).
edmap_embed <- function(name, height = 760, fill = FALSE, root = "../..") {
  q <- if (fill) "?embed=1&fill=1" else "?embed=1"
  style <- if (fill) "height:calc(100vh - 130px);min-height:520px" else sprintf("height:%dpx", height)
  htmltools::tags$div(class = "edmap-wrap",
    htmltools::tags$button(type = "button", class = "edmap-full", "Full screen"),
    htmltools::tags$iframe(src = sprintf("%s/maps/%s.html%s", root, name, q), class = "edmap-frame", allow = "fullscreen",
                           loading = "lazy", title = name, style = style, `data-fill` = if (fill) "1"))
}

# ------------------------------------------------------------------------------
# edmap_bubbles_write(): circles drawn at real ground size (metres), several layers
# per view, e.g. hangars: demand behind, spaces filled in front, requests dashed.
#
#   sets = list(
#     list(name = "2026",
#          layers = list(
#            edmap_layer(lat, lon, r_m, fill = "maroon", alpha = .6, html = popup_html),
#            edmap_layer(lat, lon, r_m2, fill = "maroon", alpha = 1, html = popup_html2)),
#          rank = list(list(label = "Street", tag = "120", lat = .., lon = ..)))
#   ), legend = list(list(colour = "maroon", label = "Total demand")), areas = edmap_areas(wards)
#
# fill_dark / stroke_dark (and colourDark in a legend item) replace the colours when
# the reader is in dark mode, so circles stay strong on the dark base map.
# ------------------------------------------------------------------------------
edmap_layer <- function(lat, lon, r, fill, alpha = 0.8, stroke = NULL, dash = FALSE,
                        html = NULL, tip = NULL, weight = NULL, fill_dark = NULL, stroke_dark = NULL) {
  keep <- !is.na(lat) & !is.na(lon) & !is.na(r) & r > 0
  pick <- function(x) if (is.null(x)) NULL else I(as.character(x[keep]))
  list(lat = I(round(lat[keep], 5)), lon = I(round(lon[keep], 5)), r = I(round(r[keep], 1)),
       fill = unname(fill), fillDark = unname(fill_dark), alpha = alpha, stroke = unname(stroke), strokeDark = unname(stroke_dark),
       weight = weight, dash = dash, html = pick(html), tip = pick(tip))
}

edmap_bubbles_write <- function(name, sets, legend, title = NULL, lede = NULL, facts = NULL,
                                note = NULL, source = NULL, views = NULL, areas = NULL,
                                landmarks = NULL, rank = list(title = "Biggest places"),
                                basemap = "auto", sets_label = "Show", groups = NULL, groups_label = "Show", dims = NULL, dir = "maps") {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  if (!is.null(landmarks))                                   # data.frame(name, lat, lon)
    landmarks <- unname(lapply(seq_len(nrow(landmarks)), function(i)
      list(landmarks$name[i], landmarks$lat[i], landmarks$lon[i])))
  cfg <- list(mode = "bubbles", title = title, lede = lede, facts = as.list(facts), note = note,
              source = source, views = views, areas = areas, landmarks = landmarks, rank = rank,
              basemap = basemap, setsLabel = sets_label, groups = groups, groupsLabel = groups_label, legend = legend, dims = dims, sets = unname(sets))
  cfg <- cfg[!vapply(cfg, is.null, logical(1))]
  jsonlite::write_json(cfg, file.path(dir, paste0(name, ".json")), auto_unbox = TRUE, digits = NA,
                       null = "null", na = "null")
  edmap_page(name, title, dir)
}

# ------------------------------------------------------------------------------
# edmap_zones_write(): areas filled by which group they belong to (transport zones).
#   zones: list of list(label, colour, colourDark = NULL, sub = NULL, tag = NULL, html)
#   levels: instead of zones, a list of list(name, intro, zones = <as above>) for a nested classification;
#           each area then carries zs = its 0-based zone at every level, and level = which one shows first
#   areas: edmap_areas(x, name = "name") with each item's $z (0-based zone index) and $html added
# The side list is the groups; picking one brings it forward and shows its html.
# ------------------------------------------------------------------------------
edmap_zones_write <- function(name, zones = NULL, areas, levels = NULL, level = 0, levels_label = "Groups", title = NULL, lede = NULL, facts = NULL, intro = NULL,
                              note = NULL, source = NULL, views = NULL, rank_title = "Zones", stories_title = NULL, hint = NULL, basemap = "auto", dir = "maps") {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  cfg <- list(mode = "zones", title = title, lede = lede, facts = as.list(facts), intro = intro, note = note, source = source,
              levels = if (!is.null(levels)) unname(lapply(levels, function(l) { l$zones <- unname(l$zones); l })), level = level, levelsLabel = levels_label,
              views = views, basemap = basemap, rank = list(title = rank_title), storiesTitle = stories_title, hint = hint, zones = if (!is.null(zones)) unname(zones), areas = areas)
  cfg <- cfg[!vapply(cfg, is.null, logical(1))]
  jsonlite::write_json(cfg, file.path(dir, paste0(name, ".json")), auto_unbox = TRUE, digits = NA,
                       null = "null", na = "null")
  edmap_page(name, title, dir)
}
