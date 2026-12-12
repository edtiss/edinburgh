# ==============================================================================
# evidence.R - the Key facts page: one card per headline figure.
# Numbers are read from each project's data, so they update when the data does.
# To add evidence, add one card() to the list in evidence_cards(). @edtiss
# ==============================================================================
evidence_cards <- function() {
  site <- "https://edtiss.github.io/edinburgh/"
  source("R/words.R", local = TRUE); say <- words("home")
  csv  <- function(...) utils::read.csv(file.path("projects", ...), check.names = FALSE)
  n    <- function(x, to = 1) trimws(format(signif(x, 2), big.mark = ",", scientific = FALSE))   # two significant figures
  esc  <- function(x) gsub('"', "&quot;", x, fixed = TRUE)

  hang <- csv("hangars", "data", "hangars.csv")
  pic  <- csv("picardy", "data", "picardy_counts.csv"); pic$year <- substr(pic$date, 1, 4)
  yr   <- max(pic$year); mean_of <- function(y) mean(pic$count[pic$year == y], na.rm = TRUE)
  ph   <- csv("powderhall", "data", "path_users_all_purposes.csv"); ph <- ph[ph$scenario == "today", ]
  ped  <- csv("junction-costs", "data", "pedestrians_by_location.csv")
  pave <- ped[grepl("pavement", ped$place), ]
  tot  <- csv("junction-costs", "data", "totals_all_collisions.csv")
  near <- csv("powderhall", "data", "entry_catchments.csv"); near <- near[grepl("^Any", near$entry), ]
  demand <- sum(hang$total_demand_26, na.rm = TRUE); filled <- sum(hang$spaces_filled_26, na.rm = TRUE)

  stops <- csv("picardy", "data", "floating_stops.csv")
  req  <- csv("hangars", "data", "requests.csv")
  want <- sum(hang$total_demand_26_adj, na.rm = TRUE) + sum(req$Requests_26, na.rm = TRUE)

  # 20-minute neighbourhoods (basic needs; walking and cycling given equal weight) and low traffic streets
  near20 <- csv("neighbourhoods", "data", "summary.csv"); near20 <- near20[near20$level == "basic", ]
  near_pct <- function(m) paste0(round(100 * near20$counted[near20$mode == m] / near20$households[near20$mode == m]), "%")
  low <- csv("neighbourhoods", "data", "low_traffic_summary.csv"); low <- low[low$mode == "cycle", ]

  # private renting: households in the sector (survey share of all households), 2024 against 2001
  ten <- csv("housing", "data", "tenure_survey.csv"); ten <- ten[ten$area == "City of Edinburgh" & ten$tenure == "Private rented", ]
  dw <- csv("housing", "data", "dwellings.csv"); dw <- dw[dw$area == "City of Edinburgh", ]
  renters <- function(y) ten$percent[ten$year == y] / 100 * dw$households[dw$year == y]
  rent_x <- paste0(formatC(renters(2024) / renters(2001), format = "f", digits = 1), "x")

  # roadworks: places dug three or more times, and the share of days on traffic sensitive streets
  rw_tot <- csv("roadworks", "data", "page_totals.csv"); rw_tot <- rw_tot[rw_tot$set == "all", ]
  rw_rep <- csv("roadworks", "data", "page_repeat_totals.csv"); rw_rep <- rw_rep[rw_rep$set == "all", ]
  # clusters: read from the map, at three clusters, so the figures match what the map shows
  cl <- jsonlite::read_json("maps/clusters.json")$levels[[2]]$zones
  cl_lab <- vapply(cl, `[[`, "", "label"); cl_story <- vapply(cl, function(z) if (is.null(z$story)) "" else z$story, "")
  cars_share <- cl[[which(cl_lab == "Cul-de-sacs and cars")]]$tag
  stair_x <- sub(".*at about ([0-9]+) times the rate.*", "\\1", cl_story[cl_lab == "Tenement town"])

  # the commuting headline figures are fixed in the analysis repo
  card <- function(topic, figure, claim, note, slug, map = TRUE, page = paste0("projects/", slug, "/index.html"))
    list(topic = topic, figure = figure, claim = claim, note = note, slug = slug, map = map, page = page)
  cards <- list(
    card("Walking and cycling", n(stops$cyclist_pedestrian_within_100m), say("card_floating"), "2021 to 2025", "picardy", map = FALSE),
    card("Walking and cycling", paste0(formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1), "x"),
         say("card_leith", times = formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1)),
         "Average daily count, 2026", "picardy", map = FALSE),
    card("Safer streets", paste(pave$drivers, "v", pave$cyclists), say("card_pavement", drivers = pave$drivers, cyclists = pave$cyclists),
         "2021 to 2025", "junction-costs"),
    card("Safer streets", paste0("\u00a3", n(tot$cost_raw_gbp / 1e6), "m"), say("card_cost", cost = n(tot$cost_raw_gbp / 1e6)),
         "2021 to 2025", "junction-costs"),
    card("Walking and cycling", n(near$people_5min_cycle, 100), say("card_powderhall_people", people = n(near$people_5min_cycle, 100)),
         "2022 census", "powderhall"),
    card("Walking and cycling", n(ph$all_path_users_per_day, 100), say("card_powderhall_trips", trips = n(ph$all_path_users_per_day, 100)),
         "Model estimate", "powderhall"),
    card("Cycle parking", n(want, 100), say("card_hangars", want = n(want, 100), spaces = n(csv("hangars", "data", "provided.csv")$spaces_provided, 100)),
         "2026 estimate", "hangars"),
    card("Traffic", "86%", say("card_commute_centre"), "2022 census, adjusted to 2024", "commuting"),
    card("Traffic", "41,000", say("card_commute_city"), "2022 census, adjusted to 2024", "commuting"),
    card("Walking and cycling", near_pct("walk"), say("card_near_walk"), "Basic needs, 2022 census", "neighbourhoods"),
    card("Traffic", paste0(round(100 * low$low_traffic / low$households), "%"), say("card_low_traffic"),
         "Experimental estimate, 2022 census", "neighbourhoods"),
    card("Housing", rent_x, say("card_private_rent"), "Survey estimate, 2024 against 2001", "housing", map = FALSE),
    card("Traffic", n(rw_rep$three), say("card_roadworks_repeat"), paste0("Draft, ", format(as.Date(rw_tot$from), "%B %Y"), " to ", format(as.Date(rw_tot$asof), "%B %Y")), "roadworks"),
    card("Traffic", paste0(round(100 * rw_tot$s_days / rw_tot$days), "%"), say("card_roadworks_sensitive"), "Draft, last 12 months", "roadworks"),
    card("Traffic", cars_share, say("card_clusters_cars"), "Experimental, three clusters", "clusters", map = FALSE, page = "projects/clusters/map.html"),
    card("Cycle parking", paste0(stair_x, "x"), say("card_clusters_hangars"), "Experimental, three clusters", "clusters", map = FALSE, page = "projects/clusters/map.html"))

  one <- function(x) {
    page <- x$page
    paste0(
      '<article class="evidence" data-topic="', x$topic, '">',
      '<span class="topic">', x$topic, "</span>",
      '<div class="figure">', x$figure, "</div>",
      '<p class="claim">', x$claim, "</p>",
      '<p class="basis">', x$note, "</p>",
      '<div class="actions">',
      '<a href="', page, '">Evidence</a>',
      if (x$map) paste0('<a href="projects/', x$slug, '/map.html">Map</a>') else "",
      '</div></article>')
  }
  cat('```{=html}\n<div class="evidence-grid three">', paste(vapply(cards, one, ""), collapse = "\n"), '</div>\n```\n', sep = "")
}
