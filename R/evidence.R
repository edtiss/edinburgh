# ==============================================================================
# evidence.R - the home page: one card per headline figure.
# Numbers are read from each project's data, so they update when the data does.
# To add evidence, add one card() to the list in evidence_cards(). @edtiss
# ==============================================================================
evidence_cards <- function() {
  site <- "https://edtiss.github.io/edinburgh-analysis/"
  source("R/words.R", local = TRUE); say <- words("home")
  csv  <- function(...) utils::read.csv(file.path("projects", ...), check.names = FALSE)
  n    <- function(x, to = 1) trimws(format(round(x / to) * to, big.mark = ",", scientific = FALSE))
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

  # the commuting headline figures are fixed in the analysis repo
  card <- function(topic, figure, claim, note, slug, map = TRUE)
    list(topic = topic, figure = figure, claim = claim, note = note, slug = slug, map = map)
  cards <- list(
    card("Walking and cycling", n(stops$cyclist_pedestrian_within_100m), say("card_floating"), "Leith Street, 2021 to 2025", "picardy", map = FALSE),
    card("Walking and cycling", paste0(formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1), "x"),
         say("card_leith", times = formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1)),
         "Average daily count at the Omni Centre", "picardy", map = FALSE),
    card("Safer streets", paste(pave$drivers, "v", pave$cyclists), say("card_pavement", drivers = pave$drivers, cyclists = pave$cyclists),
         "Police-reported injuries, 2021 to 2025", "junction-costs"),
    card("Safer streets", paste0("\u00a3", n(tot$cost_raw_gbp / 1e6), "m"), say("card_cost", cost = n(tot$cost_raw_gbp / 1e6)),
         "All police-reported collisions; DfT values in 2027 prices", "junction-costs"),
    card("Walking and cycling", n(near$people_5min_cycle, 100), say("card_powderhall_people", people = n(near$people_5min_cycle, 100)),
         "2022 census", "powderhall"),
    card("Walking and cycling", n(ph$all_path_users_per_day, 100), say("card_powderhall_trips", trips = n(ph$all_path_users_per_day, 100)),
         "A rough model estimate, at the upper end", "powderhall"),
    card("Walking and cycling", "390,590", words("just-eat")("card"), "Just Eat Cycles, 2018 to 2021; pending data from Voi Bikes", "justeat", map = FALSE),
    card("Cycle parking", n(want, 100), say("card_hangars", want = n(want, 100), spaces = n(filled)),
         "2026, adjusted for duplication across lists", "hangars"),
    card("Traffic", "86%", say("card_commute_centre"), "About 12,200 drivers; 2022 census, at 2024 levels", "commuting"),
    card("Traffic", "41,000", say("card_commute_city"), "2022 census, at 2024 levels", "commuting"))

  one <- function(x) {
    page <- paste0("projects/", x$slug, "/index.html")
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
  cat('```{=html}\n<div class="evidence-grid">', paste(vapply(cards, one, ""), collapse = "\n"), '</div>\n```\n', sep = "")
}
