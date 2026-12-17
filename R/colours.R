# ==============================================================================
# colours.R - the one place the site's colours are set. Change them here only.
#
# Running it writes assets/colours.css, colours.js and colours.scss for the web pages.
# Charts on pages use ed_s[1], ed_s[2], ... so light and dark follow the rules by themselves.
#
# Colours: University of Chicago palette (ggsci::pal_uchicago), used as published.
#
# Rules
#   1. Charts and maps take colours in the order below. Never skip ahead.
#   2. Blue, yellow and maroon come first. Other colours only when those run out.
#   3. Light pages: blue, yellow, maroon, then light blue.
#   4. Dark pages: light blue, yellow, white, then maroon. Never more than one
#      warm colour next to another until the fourth thing.
#   5. Yellow is the highlight. Maroon means cars, harm or a problem.
#   6. Grey is for "other" and background detail, not for a named thing.
# ==============================================================================

pal <- c(blue = "#155F83", blue_light = "#5B8FA8", yellow = "#FFA319",
         maroon = "#800000", white = "#FFFFFF", grey = "#767676",
         olive = "#8A9045", rust = "#C16622", purple = "#350E20", brick = "#8F3931",
         charcoal = "#58593F", blue_dark = "#0F425C", yellow_light = "#FFB547", yellow_dark = "#CC8214")

ed_colours <- list(
  light = list(
    series    = unname(pal[c("blue", "yellow", "maroon", "blue_light", "olive", "rust", "purple")]),
    highlight = pal[["yellow"]],
    harm      = pal[["maroon"]],
    other     = pal[["grey"]],
    page      = "#F0F0EC", panel = "#D6D6CE", text = "#1B2127",
    # scales: low to high
    amount    = unname(pal[c("white", "blue")]),
    above_below = c(pal[["maroon"]], "#F0F0EC", pal[["blue"]])
  ),
  dark = list(
    series    = unname(pal[c("blue_light", "yellow", "white", "maroon", "olive", "rust")]),
    highlight = pal[["yellow"]],
    harm      = pal[["maroon"]],
    other     = pal[["grey"]],
    page      = "#222222", panel = "#2E2E2E", text = "#E8ECEF",
    amount    = unname(pal[c("blue", "blue_light", "white")]),
    above_below = c(pal[["yellow"]], "#767676", pal[["blue_light"]])
  )
)

# ---- for page charts: CSS variables that switch with light and dark -----------
ed_s <- sprintf("var(--ed-s%d)", 1:7)
ed_highlight <- "var(--ed-highlight)"; ed_harm <- "var(--ed-harm)"; ed_other <- "var(--ed-other)"

# ---- web files ----------------------------------------------------------------
write_colour_files <- function(dir = "assets") {
  vars <- function(m) {
    s <- m$series[c(seq_along(m$series), rep(length(m$series), 7 - length(m$series)))]
    c(sprintf("--ed-s%d: %s;", 1:7, s),
      sprintf("--ed-%s: %s;", c("highlight", "harm", "other", "page", "panel", "ink"),
              c(m$highlight, m$harm, m$other, m$page, m$panel, m$text)))
  }
  names_css <- sprintf("--ed-%s: %s;", gsub("_", "-", names(pal)), pal)
  note <- "/* Written by R/colours.R. Do not edit. */"
  put <- function(x, f) {
    f <- file.path(dir, f)
    if (!file.exists(f) || !identical(readLines(f, warn = FALSE), x)) writeLines(x, f)
  }
  put(c(note, paste(":root {", paste(c(names_css, vars(ed_colours$light)), collapse = " "), "}"),
        paste("body.quarto-dark, body.ui-dark, .ui-dark {", paste(vars(ed_colours$dark), collapse = " "), "}")), "colours.css")
  j <- function(v) if (length(v) == 1 && is.null(names(v))) sprintf('"%s"', v) else
    paste0("[", paste(sprintf('"%s"', v), collapse = ","), "]")
  mode <- function(m) paste0("{", paste(sprintf("%s:%s", names(m), vapply(m, function(v) j(unname(v)), "")), collapse = ","), "}")
  put(c(note, sprintf("window.ED = {pal:{%s}, light:%s, dark:%s};",
                      paste(sprintf('%s:"%s"', names(pal), pal), collapse = ","),
                      mode(ed_colours$light), mode(ed_colours$dark))), "colours.js")
  put(c("/*-- scss:defaults --*/", sub("^/\\* (.*) \\*/$", "// \\1", note),
        sprintf("$ed-%s: %s;", gsub("_", "-", names(pal)), pal),
        unlist(lapply(c("light", "dark"), function(k)
          sprintf("$ed-%s-%s: %s;", k, c("page", "panel", "text"), unlist(ed_colours[[k]][c("page", "panel", "text")])))),
        "/*-- scss:rules --*/",
        readLines(file.path(dir, "colours.css"))[-1]), "colours.scss")
}
write_colour_files()
