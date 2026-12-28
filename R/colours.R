# ==============================================================================
# colours.R - the one place the site's colours are set. Change them here only.
#
# Running it writes assets/colours.css, colours.js and colours.scss for the web pages.
# Charts on pages use ed_s[1], ed_s[2], ... so light and dark follow the rules by themselves.
#
# Colours: JCO, the Journal of Clinical Oncology palette (ggsci::pal_jco), used as published.
#
# Rules
#   1. Charts and maps take colours in the order below. Never skip ahead.
#   2. Blue, yellow and red come first. Other colours only when those run out.
#   3. Light pages take the deeper shades: navy, yellow, dark red, then light blue.
#   4. Dark pages take the brighter ones: blue, yellow, white, then red. Never more
#      than one warm colour next to another until the fourth thing.
#   5. Yellow is the highlight. Red means cars, harm or a problem.
#   6. Grey is for "other" and background detail, not for a named thing.
#   7. Yellow is faint on a light page, so anything drawn in it needs a label.
#   8. Ways of travelling always have the same colours (walk, bus, train, passenger
#      below; cycling is yellow and driving is red).
# R/check_colours.R stops the build if any other strong colour is typed into a page.
# ==============================================================================

pal <- c(blue = "#003C67", blue_mid = "#0073C2", blue_light = "#7AA6DC", yellow = "#EFC000",
         red = "#A73030", red_light = "#CD534C", white = "#FFFFFF", grey = "#868686",
         olive = "#8F7700", blue_grey = "#4A6990", charcoal = "#3B3B3B")

ed_colours <- list(
  light = list(
    series    = unname(pal[c("blue", "yellow", "red", "blue_light", "olive", "blue_grey", "charcoal")]),
    highlight = pal[["yellow"]],
    harm      = pal[["red"]],
    other     = pal[["grey"]],
    accent    = pal[["blue"]],              # buttons, with white words on them
    harm_text = pal[["red"]],               # small red words
    walk = pal[["blue"]], bus = pal[["blue_mid"]], train = pal[["blue_light"]], passenger = pal[["olive"]],
    page      = "#F0F0EC", panel = "#D6D6CE", text = "#1B2127",
    # scales: low to high
    amount    = unname(pal[c("white", "blue")]),
    steps     = unname(pal[c("red", "red_light", "yellow", "blue_light", "blue_mid", "blue")]),   # six steps, low to high
    above_below = c(pal[["red"]], "#F0F0EC", pal[["blue"]])
  ),
  dark = list(
    series    = unname(pal[c("blue_mid", "yellow", "white", "red_light", "blue_light", "olive", "blue_grey")]),
    highlight = pal[["yellow"]],
    harm      = pal[["red_light"]],
    other     = pal[["grey"]],
    accent    = pal[["blue_mid"]],
    harm_text = "#E87C77",                  # a paler red: small words in red_light are too dim to read
    walk = pal[["white"]], bus = pal[["blue_mid"]], train = pal[["blue_light"]], passenger = pal[["olive"]],
    page      = "#222222", panel = "#2E2E2E", text = "#E8ECEF",
    amount    = unname(pal[c("blue_mid", "blue_light", "white")]),
    steps     = unname(pal[c("red", "red_light", "yellow", "blue_mid", "blue_light", "white")]),
    above_below = c(pal[["yellow"]], pal[["grey"]], pal[["blue_light"]])
  )
)

# ---- for page charts: CSS variables that switch with light and dark -----------
ed_s <- sprintf("var(--ed-s%d)", 1:7)
ed_highlight <- "var(--ed-highlight)"; ed_harm <- "var(--ed-harm)"; ed_other <- "var(--ed-other)"
ed_walk <- "var(--ed-walk)"; ed_bus <- "var(--ed-bus)"; ed_train <- "var(--ed-train)"; ed_passenger <- "var(--ed-passenger)"

# ---- web files ----------------------------------------------------------------
write_colour_files <- function(dir = "assets") {
  vars <- function(m) {
    s <- m$series[c(seq_along(m$series), rep(length(m$series), 7 - length(m$series)))]
    c(sprintf("--ed-s%d: %s;", 1:7, s),
      sprintf("--ed-step%d: %s;", seq_along(m$steps), m$steps),
      sprintf("--ed-%s: %s;", c("highlight", "harm", "other", "accent", "harm-text", "walk", "bus", "train", "passenger", "page", "panel", "ink"),
              c(m$highlight, m$harm, m$other, m$accent, m$harm_text, m$walk, m$bus, m$train, m$passenger, m$page, m$panel, m$text)))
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
