# ==============================================================================
# frontpage.R - the home page, laid out like a newspaper's: one lead story, then
# the other stories with pictures, then minor stories as headlines only, each newest first. Each story's headline and standfirst are its page's own
# title and subtitle, so they change when the page's wording does.
# To add a project, add one story() line below. To change the lead, edit
# "@@ lead" in words/home.md. @edtiss
# ==============================================================================
front_page <- function(lead = "powderhall") {
  # minor = headline only, in the strip near the foot; soon = a placeholder page, listed in one line at the very foot;
  # headline = when the page title is too short for a headline
  story <- function(slug, kicker, page = "index", map = FALSE, wards = FALSE, minor = FALSE, soon = FALSE, headline = NULL)
    list(slug = slug, kicker = kicker, page = page, map = map, wards = wards, minor = minor, soon = soon, headline = headline)
  stories <- list(
    story("picardy", "Cycling"),
    story("hangars", "Cycling", map = TRUE),
    story("powderhall", "Walking and cycling", map = TRUE),
    story("roseburn", "Walking and cycling", map = TRUE),
    story("stmarks", "Walking and cycling", map = TRUE, minor = TRUE),
    story("bounce", "Cycling", map = TRUE, minor = TRUE),
    story("junction-costs", "Road safety", map = TRUE, wards = TRUE),
    story("commuting", "Transport", map = TRUE, wards = TRUE),
    story("neighbourhoods", "Neighbourhoods", map = TRUE, wards = TRUE),
    story("clusters", "Neighbourhoods", page = "map", minor = TRUE, headline = "From Tenement town to Cul-de-sacs and cars: Edinburgh's areas in look-alike clusters"),
    story("housing", "Housing", wards = TRUE, minor = TRUE),
    story("energy", "Energy", map = TRUE),
    story("cars", "Transport", minor = TRUE),
    story("active-travel", "Walking and cycling", minor = TRUE),
    story("bus-speeds", "Buses", map = TRUE, minor = TRUE),
    story("congestion-zone", "Roads", map = TRUE, minor = TRUE),
    story("cycling-wins", "Cycling", map = TRUE, minor = TRUE, headline = "For short trips in central Edinburgh, cycling is quicker than the bus"),
    story("travel", "Transport", map = TRUE, minor = TRUE),
    story("picardy-junction", "Roads", minor = TRUE),
    story("parking", "Parking", soon = TRUE),
    story("roadworks", "Roads", map = TRUE, minor = TRUE, headline = "Hundreds of places in Edinburgh had roadworks three or more times in the last year"),
    story("justeat", "Hire bikes", soon = TRUE))

  esc <- function(x) gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE)
  info <- lapply(stories, function(s) {
    dir <- file.path("projects", s$slug)
    fm <- rmarkdown::yaml_front_matter(file.path(dir, paste0(s$page, ".qmd")))
    s$title <- if (!is.null(s$headline)) s$headline else fm$title; s$stand <- if (!is.null(fm$subtitle)) fm$subtitle else fm$description
    s$when <- as.Date(if (!is.null(fm$`date-modified`)) fm$`date-modified` else if (!is.null(fm$date)) fm$date else "2000-01-01")
    s$href <- paste0("projects/", s$slug, "/", s$page, ".html")
    # front.png, if a project has one, is a simpler wide picture made for this page; otherwise its thumbnail
    pic <- if (file.exists(file.path(dir, "front.png"))) "front" else "thumbnail"
    s$img <- if (file.exists(file.path(dir, paste0(pic, ".png")))) paste0("projects/", s$slug, "/", pic, ".png")
    s$img_dark <- if (file.exists(file.path(dir, paste0(pic, "-dark.png")))) paste0("projects/", s$slug, "/", pic, "-dark.png")
    s
  })
  soon <- info[vapply(info, `[[`, TRUE, "soon")]; info <- info[!vapply(info, `[[`, TRUE, "soon")]
  first <- which(vapply(info, `[[`, "", "slug") == lead)
  rest <- info[-first]; rest <- rest[order(-as.numeric(do.call(c, lapply(rest, `[[`, "when"))))]
  minor <- rest[vapply(rest, `[[`, TRUE, "minor")]; rest <- rest[!vapply(rest, `[[`, TRUE, "minor")]

  picture <- function(s) {
    if (is.null(s$img)) return("")
    light <- paste0('<img src="', s$img, '" alt="" loading="lazy"', if (!is.null(s$img_dark)) ' class="thumb-light"' else "", ">")
    dark <- if (!is.null(s$img_dark)) paste0('<img src="', s$img_dark, '" alt="" loading="lazy" class="thumb-dark">') else ""
    paste0('<a class="pic" href="', s$href, '" tabindex="-1" aria-hidden="true">', light, dark, "</a>")
  }
  links <- function(s) {
    dir <- paste0("projects/", s$slug, "/")
    paste0('<p class="more"><a href="', s$href, '">Read more &rarr;</a>',
           if (s$map) paste0('<a href="', dir, 'map.html">Map</a>') else "",
           if (s$wards) paste0('<a href="', dir, 'wards.html">By ward</a>') else "", "</p>")
  }
  one <- function(s, cls) paste0(
    '<article class="', cls, if (is.null(s$img) || cls == "minor-story") " no-pic" else "", '">', if (cls == "minor-story") "" else picture(s), '<div class="words">',
    '<span class="kicker">', esc(s$kicker), "</span>",
    '<h2><a href="', s$href, '">', esc(s$title), "</a></h2>",
    if (!is.null(s$stand) && cls != "minor-story") paste0('<p class="stand">', esc(s$stand), "</p>") else "",
    links(s), "</div></article>")
  cat('```{=html}\n<div class="front">', one(info[[first]], "lead-story"),
      '<div class="story-grid">', paste(vapply(rest, one, "", cls = "story"), collapse = "\n"), "</div>",
      if (length(minor)) paste0('<div class="minor-grid"><span class="minor-head">Also on this site</span>', paste(vapply(minor, one, "", cls = "minor-story"), collapse = "\n"), "</div>") else "",
      if (length(soon)) paste0('<p class="soon"><b>Coming soon:</b> ', paste0('<a href="', vapply(soon, `[[`, "", "href"), '">', vapply(soon, `[[`, "", "kicker"), "</a>", collapse = " &middot; "), "</p>") else "",
      "</div>\n```\n", sep = "")
}
