# Makes front.png and front-dark.png: a wide picture of the Omni Centre counts for the front page
# (R/frontpage.R). Every day's count is a dot, coloured by year, oldest underneath, with no axes or
# words: the picture is the point. The full chart is thumbnail.png (thumbnail.R), which link previews use.
# Run from the repo root. @edtiss
library(ggplot2)
d <- read.csv("projects/picardy/data/picardy_counts.csv")
d$date <- as.Date(d$date); d$year <- format(d$date, "%Y"); d$doy <- as.numeric(format(d$date, "%j"))
d <- d[d$year >= "2022" & !is.na(d$count) & d$count > 0, ]
d <- d[order(d$year), ]                                    # newest years drawn on top
cols <- c("2022" = pal[["blue_light"]], "2023" = pal[["yellow"]], "2024" = pal[["grey"]], "2025" = pal[["red_light"]], "2026" = pal[["blue_mid"]])
draw <- function(bg, alpha, out) {
  p <- ggplot(d, aes(doy, count, colour = year)) +
    geom_point(size = 2.6, alpha = alpha, stroke = 0) +
    scale_colour_manual(values = cols, guide = "none") +
    scale_x_continuous(expand = expansion(0.01)) +
    scale_y_continuous(limits = c(0, NA), expand = expansion(c(0.02, 0.04))) +
    theme_void() + theme(plot.background = element_rect(fill = bg, colour = NA), plot.margin = margin(18, 18, 18, 18))
  ggsave(out, p, width = 9, height = 5.2, dpi = 100)
}
draw("#FFFFFF", 0.75, "projects/picardy/front.png")
draw("#131313", 0.85, "projects/picardy/front-dark.png")
