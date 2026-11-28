# ==============================================================================
# site.R - the bits every project page shares.
#   project_tabs("hangars", "analysis")   Analysis | Map tabs at the top of a project page
#   elsewhere(medium = url, bluesky = url, extra = list("Label" = url))
#                                         "Also published" box linking to the Medium article,
#                                         the Bluesky thread and anywhere else it was picked up
# Use inside an R chunk with `#| output: asis`. @edtiss
# ==============================================================================
project_tabs <- function(slug, active = c("analysis", "map"), map = TRUE) {
  if (!map) return(invisible())
  active <- match.arg(active)
  tab <- function(id, label, href) sprintf('<a class="%s" href="%s">%s</a>',
                                           if (id == active) "active" else "", href, label)
  cat('<nav class="project-tabs" aria-label="Project pages">',
      tab("analysis", "Analysis", "index.html"), tab("map", "Interactive map", "map.html"),
      "</nav>\n", sep = "")
}

elsewhere <- function(medium = NULL, bluesky = NULL, extra = list()) {
  links <- c(if (!is.null(medium)) list("Read the article on Medium" = medium),
             if (!is.null(bluesky)) list("Join the discussion on Bluesky" = bluesky), extra)
  if (!length(links)) return(invisible())
  cat('<aside class="elsewhere"><b>Also published</b><ul>',
      paste0('<li><a href="', unlist(links), '">', names(links), "</a></li>", collapse = ""),
      "</ul></aside>\n", sep = "")
}
