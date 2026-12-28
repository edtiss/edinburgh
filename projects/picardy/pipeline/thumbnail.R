# Makes thumbnail.png and thumbnail-dark.png, the picture link previews use: every day's count and a
# smoothed line for each year, as in the chart on the page. Run from the repo root. @edtiss
library(ggplot2)
source("R/edtiss_style.R")
d <- read.csv("projects/picardy/data/picardy_counts.csv")
d$date <- as.Date(d$date); d$year <- format(d$date, "%Y"); d <- d[d$year >= "2022" & !is.na(d$count), ]
d$day <- as.Date(paste0("2000", format(d$date, "-%m-%d")))
cols <- c("2022" = pal[["blue_light"]], "2023" = pal[["yellow"]], "2024" = pal[["grey"]], "2025" = pal[["red_light"]], "2026" = pal[["blue_mid"]], "2027" = pal[["olive"]])
p <- ggplot(d, aes(day, count, colour = year)) + geom_point(size = 0.9, alpha = 0.55, stroke = 0) +
  geom_smooth(method = "loess", formula = y ~ x, span = 1.5, se = FALSE, linewidth = 0.8) +
  scale_colour_manual(values = cols, name = NULL) + scale_x_date(date_breaks = "2 months", date_labels = "%b", expand = expansion(0.01)) +
  scale_y_continuous(limits = c(0, NA), labels = scales::comma) + guides(colour = guide_legend(nrow = 1, override.aes = list(alpha = 1))) +
  labs(title = "Cyclists per day,\nOmni Centre cycle lane", subtitle = "Daily counts, with a smoothed line for each year", caption = "Data: Cycling Scotland; graph by @edtiss") + theme_edtiss()
for (m in c("light", "dark")) ggsave(paste0("projects/picardy/thumbnail", if (m == "dark") "-dark", ".png"), if (m == "dark") edtiss_dark(p) else p,
                                     device = ragg::agg_png, width = 6, height = 5, dpi = 233, bg = if (m == "dark") ed_dark$bg else "white")
