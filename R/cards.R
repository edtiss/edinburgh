# Project cards for the home page, built from projects.yml.
project_cards <- function(file = "projects.yml") {
  p <- yaml::read_yaml(file)
  card <- function(x) {
    has_map <- file.exists(file.path("projects", x$slug, "map.qmd"))
    btns <- if (has_map) sprintf(paste0('<a class="primary" href="projects/%s/map.html">Interactive map</a>',
                                        '<a href="projects/%s/index.html">Analysis</a>'), x$slug, x$slug)
            else sprintf('<a class="primary" href="projects/%s/index.html">Read the analysis</a>', x$slug)
    sprintf(paste0(
      '<div class="project-card"><a href="projects/%1$s/%5$s.html"><img src="projects/%1$s/%2$s" alt="%3$s preview"></a>',
      '<div class="body"><h3>%3$s</h3><p>%4$s</p><div class="btns">%6$s</div></div></div>'),
      x$slug, x$image, x$title, x$description, if (has_map) "map" else "index", btns)
  }
  cat('<div class="project-grid">', paste(vapply(p, card, ""), collapse = ""), "</div>\n", sep = "")
}
