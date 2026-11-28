# ==============================================================================
# evidence.R - the home page: one card per piece of evidence a campaigner can quote.
# Numbers are read from each project's data, so they update when the data does.
# To add evidence, add one card() to the list in evidence_cards(). @edtiss
# ==============================================================================
evidence_cards <- function() {
  site <- "https://edtiss.github.io/edinburgh-analysis/"
  repo <- "https://github.com/edtiss/edinburgh-analysis/tree/main/projects/"
  csv  <- function(...) utils::read.csv(file.path("projects", ...), check.names = FALSE)
  n    <- function(x, to = 1) trimws(format(round(x / to) * to, big.mark = ",", scientific = FALSE))
  esc  <- function(x) gsub('"', "&quot;", x, fixed = TRUE)

  hang <- csv("hangars", "data", "hangars.csv")
  pic  <- csv("picardy", "data", "picardy_counts.csv"); pic$year <- substr(pic$date, 1, 4)
  yr   <- max(pic$year); mean_of <- function(y) mean(pic$count[pic$year == y], na.rm = TRUE)
  ph   <- csv("powderhall", "data", "path_users_all_purposes.csv"); ph <- ph[ph$scenario == "today", ]
  ped  <- csv("junction-costs", "data", "pedestrians_by_location.csv")
  pave <- ped[grepl("pavement", ped$place), ]
  demand <- sum(hang$total_demand_26, na.rm = TRUE); filled <- sum(hang$spaces_filled_26, na.rm = TRUE)

  # junction costs and commuting headline figures are fixed in their analysis repos
  card <- function(topic, figure, claim, note, slug, map = TRUE)
    list(topic = topic, figure = figure, claim = claim, note = note, slug = slug, map = map)
  cards <- list(
    card("Safer streets", "58 v 4",
         sprintf("On Edinburgh's pavements, drivers hit %s pedestrians and cyclists hit %s.", pave$drivers, pave$cyclists),
         "Police-reported injuries, 2021 to 2025", "junction-costs"),
    card("Safer streets", "£198m",
         "Collisions at Edinburgh's junctions cost £198 million in five years.",
         "DfT collision values, 2021 to 2025", "junction-costs"),
    card("Walking and cycling", n(ph$all_path_users_per_day, 100),
         sprintf("The Powderhall path could carry about %s trips a day on foot and by bike.", n(ph$all_path_users_per_day, 100)),
         "A rough, upper-end model estimate", "powderhall"),
    card("Walking and cycling", paste0(formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1), "x"),
         sprintf("Cycling on the Leith Walk lane is %s times its 2022 level: %s a day in %s.",
                 formatC(mean_of(yr) / mean_of("2022"), format = "f", digits = 1), n(mean_of(yr), 10), yr),
         "Average daily count at the Omni Centre", "picardy", map = FALSE),
    card("Traffic", "86%",
         "86% of drivers commuting into a city-centre congestion zone could walk, cycle or take public transport.",
         "About 12,200 drivers; 2022 census, at 2024 levels", "commuting", map = FALSE),
    card("Traffic", "41,000",
         "About 41,000 of Edinburgh's 87,000 car commutes could be made another way.",
         "2022 census, at 2024 levels", "commuting", map = FALSE),
    card("Cycle parking", n(demand),
         sprintf("%s people want a space in a cycle hangar, and %s spaces are filled.", n(demand), n(filled)),
         "Total demand and spaces filled, 2026. Some people are on more than one list", "hangars"))

  # the figure for the pavement card follows the data too
  cards[[1]]$figure <- paste(pave$drivers, "v", pave$cyclists)

  one <- function(x) {
    page <- paste0("projects/", x$slug, "/index.html")
    quote <- paste0(x$claim, " (", x$note, ".) ", site, page)
    paste0(
      '<article class="evidence" data-topic="', x$topic, '">',
      '<span class="topic">', x$topic, "</span>",
      '<div class="figure">', x$figure, "</div>",
      '<p class="claim">', x$claim, "</p>",
      '<p class="basis">', x$note, "</p>",
      '<div class="actions"><button type="button" class="copy" data-quote="', esc(quote), '">Copy quote</button>',
      '<a href="', page, '">Evidence</a>',
      if (x$map) paste0('<a href="projects/', x$slug, '/map.html">Map</a>') else "",
      '<a href="', repo, x$slug, '">Data</a></div></article>')
  }
  topics <- unique(vapply(cards, `[[`, "", "topic"))
  cat('```{=html}\n<div class="finder" role="group" aria-label="Choose a topic">',
      paste0('<button type="button" data-pick="', c("All", topics), '" aria-pressed="', c("true", rep("false", length(topics))), '">', c("All", topics), "</button>", collapse = ""),
      '</div>\n<div class="evidence-grid">', paste(vapply(cards, one, ""), collapse = "\n"), '</div>\n',
      '<script>
(function () {
  var picks = document.querySelectorAll(".finder button"), cards = document.querySelectorAll(".evidence");
  picks.forEach(function (b) { b.addEventListener("click", function () {
    var t = b.dataset.pick;
    picks.forEach(function (x) { x.setAttribute("aria-pressed", x === b); });
    cards.forEach(function (c) { c.hidden = t !== "All" && c.dataset.topic !== t; });
  }); });
  document.querySelectorAll(".evidence .copy").forEach(function (b) { b.addEventListener("click", function () {
    var text = b.dataset.quote, done = function () { b.textContent = "Copied"; setTimeout(function () { b.textContent = "Copy quote"; }, 1800); };
    var fallback = function () { var a = document.createElement("textarea"); a.value = text; document.body.appendChild(a); a.select();
      try { document.execCommand("copy"); done(); } catch (e) { window.prompt("Copy this quote", text); } a.remove(); };
    if (navigator.clipboard) navigator.clipboard.writeText(text).then(done, fallback); else fallback();
  }); });
})();
</script>\n```\n', sep = "")
}
