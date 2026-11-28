# Project cards for the home page, built from projects.yml.
project_cards <- function(file = "projects.yml") {
  p <- yaml::read_yaml(file)
  card <- function(x) sprintf(paste0(
    '<div class="project-card"><a href="projects/%1$s/map.html"><img src="projects/%1$s/%2$s" alt="%3$s map preview"></a>',
    '<div class="body"><h3>%3$s</h3><p>%4$s</p><div class="btns">',
    '<a class="primary" href="projects/%1$s/map.html">Interactive map</a><a href="projects/%1$s/index.html">Analysis</a></div></div></div>'),
    x$slug, x$image, x$title, x$description)
  cat('<div class="project-grid">', paste(vapply(p, card, ""), collapse = ""), "</div>\n", sep = "")
}
