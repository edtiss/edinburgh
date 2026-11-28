# The three Medium article charts, in light and dark, for the website.
# Run from the repository root:
#   source("projects/commuting/pipeline/article_charts_site.R")
# It runs the analysis repo's own chart script (edtiss/edinburgh-commuting,
# scripts/06_article_charts.R) up to the end of article chart 3, so the charts stay
# identical to the article. Only reads that folder; writes to projects/commuting/images.
# @edtiss
local({
  src  <- "E:/emtis/Documents/R code/on GitHub/edinburgh_commuting"
  out  <- file.path(getwd(), "projects/commuting/images")
  dir.create(out, showWarnings = FALSE, recursive = TRUE)
  old <- setwd(src); on.exit(setwd(old))
  code <- readLines("scripts/06_article_charts.R", encoding = "UTF-8")
  code <- code[seq_len(grep("^# Extra a:", code)[1] - 1)]

  for (mode in c("light", "dark")) {
    dark <- mode == "dark"
    ink <- if (dark) "#e8ecef" else "black"; bg <- if (dark) "#101316" else "white"
    x <- code
    # theme first, then change its colours
    x <- sub('source("scripts/R/theme_article.R")', 'source("scripts/R/theme_article.R"); apply_mode()', x, fixed = TRUE)
    if (dark) {
      x <- gsub("Black line = possible", "White line = possible", x, fixed = TRUE)
      x <- gsub('fill = "grey95", colour = "grey88"', 'fill = "#1c2127", colour = "#2e363e"', x, fixed = TRUE)
      x <- gsub('colour = "black", linewidth = 0.9', 'colour = "#e8ecef", linewidth = 0.9', x, fixed = TRUE)
      x <- gsub('colour = "grey40"', 'colour = "#7b8791"', x, fixed = TRUE)
      x <- gsub('geom_sf(data = d$circ_sf, aes(fill = bin), colour = "white"', 'geom_sf(data = d$circ_sf, aes(fill = bin), colour = "#101316"', x, fixed = TRUE)
    }
    env <- new.env(parent = globalenv())
    env$apply_mode <- function() {
      # the chart script saves through this: our own copy, into the website folder only
      assign("save_article_chart", function(p, name, height_in, dir = NULL) {
        if (dark) p <- p + ggplot2::theme(
          text = ggplot2::element_text(colour = ink),
          plot.subtitle = ggplot2::element_text(colour = "#a9b3bc"), strip.text = ggplot2::element_text(colour = ink),

          plot.background = ggplot2::element_rect(fill = bg, colour = NA),
          panel.background = ggplot2::element_rect(fill = bg, colour = NA),
          legend.background = ggplot2::element_blank(), legend.key = ggplot2::element_blank())
        if (dark && grepl("article_3", name)) p <- p + ggplot2::theme(axis.text = ggplot2::element_text(colour = ink),
          axis.line.x = ggplot2::element_line(colour = "#a9b3bc"), axis.ticks.x = ggplot2::element_line(colour = "#a9b3bc"))
        p <- p + ggplot2::labs(title = NULL, subtitle = NULL, caption = "Data from the census and Transport Scotland; graph by @edtiss") +
          ggplot2::theme(plot.title = ggplot2::element_blank(), plot.subtitle = ggplot2::element_blank(),
                         plot.caption = ggplot2::element_text(size = 11, hjust = 0, colour = if (dark) "#a9b3bc" else "grey30"), plot.caption.position = "plot")
        height_in <- height_in - if (grepl("article_2", name)) 0.3 else if (grepl("article_1", name)) 0.35 else 0.5
        p <- p + ggplot2::labs(title = NULL, subtitle = NULL, caption = "Data from the census and Transport Scotland; graph by @edtiss") +
          ggplot2::theme(plot.title = ggplot2::element_blank(), plot.subtitle = ggplot2::element_blank(),
                         plot.caption = ggplot2::element_text(size = 11, hjust = 0, colour = if (dark) "#a9b3bc" else "grey30"), plot.caption.position = "plot")
        height_in <- height_in - if (grepl("article_2", name)) 0.3 else if (grepl("article_1", name)) 0.35 else 0.5
        ggplot2::ggsave(file.path(out, paste0(name, "_", mode, ".png")), p, width = art_width_in, height = height_in,
                        dpi = art_png_px / art_width_in, device = ragg::agg_png, bg = bg)
      }, envir = env)
      if (dark) env$art_grey <- "#a9b3bc"
    }
    environment(env$apply_mode) <- list2env(list(env = env, dark = dark, mode = mode, out = out, ink = ink, bg = bg), parent = env)
    # text and points drawn without an explicit colour follow the mode
    ggplot2::update_geom_defaults("text", list(colour = ink))
    ggplot2::update_geom_defaults("point", list(colour = ink))
    eval(parse(text = x, encoding = "UTF-8"), envir = env)
  }
  ggplot2::update_geom_defaults("text", list(colour = "black"))
  ggplot2::update_geom_defaults("point", list(colour = "black"))
  message("Wrote light and dark charts to ", out)
})
