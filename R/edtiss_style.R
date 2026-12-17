# ==============================================================================
# edtiss_style.R - one house style for every chart and map.
#   source("edtiss_style.R")   # or copy next to your project's scripts
#
# It generalises scripts/R/theme_article.R (the Medium article look) so the same
# rules apply to any project: Inter text, UChicago colours, white background, no
# gridlines, legend top-left, one chart width, one export size.
#   theme_edtiss()        charts          theme_edtiss_void()  maps and waffles
#   jco, jco_names        categorical     jco_seq(), jco_heat(), jco_div()   ramps
#   scale_*_jco_seq() / _heat() / _div()  ggplot scales
#   edtiss_caption(src)   "Source: src. Chart: @edtiss"
#   save_edtiss(p, "name", height_in)     PNG 1400 px wide (+ SVG if svglite)
#   edtiss_plot(p)        on the website: light and dark versions of a chart
# Needs: ggplot2, scales; optional ragg, svglite, systemfonts.
# @edtiss
# ==============================================================================

# ---- Font --------------------------------------------------------------------
# Inter. Put the font files in <project>/fonts/Inter (Inter-Regular.ttf, -Bold,
# -Italic, -BoldItalic). If they are missing the default sans font is used.
ed_font <- ""
local({
  dir <- "fonts/Inter"
  f <- function(s) file.path(dir, paste0("Inter-", s, ".ttf"))
  if (requireNamespace("systemfonts", quietly = TRUE) && file.exists(f("Regular"))) {
    nm <- "Inter (project)"
    if (!nm %in% systemfonts::registry_fonts()$family)
      systemfonts::register_font(nm, plain = f("Regular"), bold = f("Bold"),
                                 italic = f("Italic"), bolditalic = f("BoldItalic"))
    ed_font <<- nm
  }
})

# ---- Sizes (points, at 6 in wide) -------------------------------------------
ed_width_in <- 6
ed_png_px   <- 1400
ed_size <- list(title = 20, subtitle = 12, body = 13, axis = 12, label = 12,
                small = 11, panel = 14)
ed_grey <- "grey30"
label_size <- function(what = "label") ed_size[[what]] / ggplot2::.pt   # geom_text mm

# ---- Colour ------------------------------------------------------------------
# UChicago (ggsci pal_uchicago), written out so ggsci isn't needed. Same meaning every time.
# the values and the rules for using them are in R/colours.R
source("R/colours.R")
jco <- unname(pal[c("blue", "yellow", "grey", "maroon", "rust", "brick", "olive", "charcoal", "purple")])
jco_names <- c(blue = jco[1], yellow = jco[2], grey = jco[3], red = jco[4],
               rust = jco[5], brick = jco[6], olive = jco[7],
               charcoal = jco[8], dark_red = jco[9], light_blue = pal[["blue_light"]])
# Convention used in the published charts: red = harm / problem, blue = the
# main or "good" series, yellow = a second series or a highlight, grey = other.

# Sequential ramps built from UChicago colours
#   jco_seq   white -> blue                    (amounts, density)
#   jco_heat  white -> yellow -> red -> dark red         (delay, harm, risk)
#   jco_div   red <- white -> blue                       (above / below a mid-point)
ed_ramps <- list(
  seq  = c("#FFFFFF", jco[1]),
  heat = c("#FFFFFF", jco[2], jco[4], jco[9]),
  div  = c(jco[4], "#F7F7F7", jco[1])   # red, white mid, blue
)
jco_seq  <- function(n) grDevices::colorRampPalette(ed_ramps$seq)(n)
jco_heat <- function(n) grDevices::colorRampPalette(ed_ramps$heat)(n)
jco_div  <- function(n) grDevices::colorRampPalette(ed_ramps$div)(n)

scale_fill_jco_seq     <- function(...) ggplot2::scale_fill_gradientn(colours = ed_ramps$seq, ...)
scale_colour_jco_seq   <- function(...) ggplot2::scale_colour_gradientn(colours = ed_ramps$seq, ...)
scale_fill_jco_heat    <- function(...) ggplot2::scale_fill_gradientn(colours = ed_ramps$heat, ...)
scale_colour_jco_heat  <- function(...) ggplot2::scale_colour_gradientn(colours = ed_ramps$heat, ...)
# diverging: set the middle with `midpoint` (default 0)
scale_fill_jco_div <- function(midpoint = 0, ...)
  ggplot2::scale_fill_gradientn(colours = ed_ramps$div, rescaler = function(x, to = c(0, 1), from = range(x, na.rm = TRUE))
    scales::rescale_mid(x, to, from, mid = midpoint), ...)
scale_colour_jco_div <- function(midpoint = 0, ...)
  ggplot2::scale_colour_gradientn(colours = ed_ramps$div, rescaler = function(x, to = c(0, 1), from = range(x, na.rm = TRUE))
    scales::rescale_mid(x, to, from, mid = midpoint), ...)
# categorical: scale_*_manual(values = jco) or scale_fill_jco_cat()
scale_fill_jco_cat   <- function(...) ggplot2::scale_fill_manual(values = jco, ...)
scale_colour_jco_cat <- function(...) ggplot2::scale_colour_manual(values = jco, ...)

# ---- Theme -------------------------------------------------------------------
theme_edtiss <- function() {
  th <- ggplot2::theme_classic(base_size = ed_size$body, base_family = ed_font) +
    ggplot2::theme(
      text          = ggplot2::element_text(colour = "black"),
      plot.title    = ggplot2::element_text(size = ed_size$title, lineheight = 1.05,
                                            margin = ggplot2::margin(b = 6)),
      plot.subtitle = ggplot2::element_text(size = ed_size$subtitle, colour = ed_grey, lineheight = 1.0,
                                            margin = ggplot2::margin(b = 8)),
      plot.caption  = ggplot2::element_text(size = ed_size$small, colour = "grey50", hjust = 0,
                                            margin = ggplot2::margin(t = 8)),
      plot.title.position = "plot", plot.caption.position = "plot",
      plot.margin   = ggplot2::margin(14, 16, 10, 14),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      legend.position = "top", legend.justification = "left",
      legend.title  = ggplot2::element_text(size = ed_size$body),
      legend.text   = ggplot2::element_text(size = ed_size$body),
      legend.key.size = ggplot2::unit(0.42, "cm"),
      legend.margin = ggplot2::margin(0, 0, 4, 0),
      legend.box.spacing = ggplot2::unit(6, "pt"),
      axis.text     = ggplot2::element_text(size = ed_size$axis, colour = "black"),
      axis.title    = ggplot2::element_blank(),
      strip.background = ggplot2::element_blank(),
      strip.text    = ggplot2::element_text(size = ed_size$panel, face = "bold", hjust = 0,
                                            margin = ggplot2::margin(4, 0, 4, 0))
    )
  # legend aligned to the plot edge, not the panel (ggplot2 3.5.0 and later)
  if ("legend.location" %in% names(ggplot2::get_element_tree()))
    th <- th + ggplot2::theme(legend.location = "plot")
  th
}
theme_edtiss_void <- function() {
  theme_edtiss() +
    ggplot2::theme(axis.line = ggplot2::element_blank(), axis.ticks = ggplot2::element_blank(),
                   axis.text = ggplot2::element_blank())
}

# ---- Dark mode (website only) ------------------------------------------------
# The site has a light and a dark theme. On a web page, show a chart with
#   edtiss_plot(p)                      in a chunk with  #| renderings: [light, dark]
# It prints p as it is (white, the house style) and then a dark copy, and Quarto
# shows whichever matches the reader's theme. The dark copy only recolours the
# background, text and axes; data colours stay UChicago. Anything you hid with
# element_blank() stays hidden. Exports for Medium (save_edtiss) stay white.
ed_dark <- list(bg = "#222222", ink = "#e8ecef", sub = "#B3B3B3",
                cap = "#7F8B94", line = "#8F9BA4")

edtiss_dark <- function(p) {
  th <- tryCatch(p@theme, error = function(e) p$theme)
  is_blank <- function(nm) any(grepl("element_blank", class(th[[nm]])))
  el <- list(
    plot.background   = ggplot2::element_rect(fill = ed_dark$bg, colour = NA),
    panel.background  = ggplot2::element_rect(fill = ed_dark$bg, colour = NA),
    legend.background = ggplot2::element_rect(fill = NA, colour = NA),
    legend.key        = ggplot2::element_rect(fill = NA, colour = NA),
    text          = ggplot2::element_text(colour = ed_dark$ink),
    plot.subtitle = ggplot2::element_text(colour = ed_dark$sub),
    plot.caption  = ggplot2::element_text(colour = ed_dark$cap),
    axis.text     = ggplot2::element_text(colour = ed_dark$ink),
    strip.text    = ggplot2::element_text(colour = ed_dark$ink),
    axis.line     = ggplot2::element_line(colour = ed_dark$line),
    axis.ticks    = ggplot2::element_line(colour = ed_dark$line))
  el <- el[!vapply(names(el), is_blank, logical(1))]
  # ggplot2 4.0+: default colour of labels etc. (geom_text with no colour set)
  if (exists("element_geom", envir = asNamespace("ggplot2")))
    el$geom <- ggplot2::element_geom(ink = ed_dark$ink, paper = ed_dark$bg)
  p + do.call(ggplot2::theme, el)
}

edtiss_plot <- function(p) {
  print(p)
  print(edtiss_dark(p))
  invisible(p)
}

# ---- Text --------------------------------------------------------------------
# Titles say the finding or ask the question in plain words; the subtitle says
# only what a reader can't guess (measure, place, period).
edtiss_caption <- function(src = NULL, extra = NULL) {
  txt <- if (!is.null(src)) paste0("Source: ", src, ". Chart: @edtiss") else "Chart: @edtiss"
  paste0(c(extra, paste(strwrap(txt, width = 80), collapse = "\n")), collapse = "\n")
}

# ---- Saving ------------------------------------------------------------------
save_edtiss <- function(p, name, height_in, dir = "outputs") {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  png_file <- file.path(dir, paste0(name, ".png"))
  dev <- if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png"
  ggplot2::ggsave(png_file, p, width = ed_width_in, height = height_in,
                  dpi = ed_png_px / ed_width_in, device = dev, bg = "white")
  if (requireNamespace("svglite", quietly = TRUE))
    ggplot2::ggsave(file.path(dir, paste0(name, ".svg")), p, width = ed_width_in,
                    height = height_in, device = svglite::svglite, bg = "white")
  message("Saved ", png_file)
  invisible(png_file)
}
