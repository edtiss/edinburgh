# ==============================================================================
# front_pictures.R - the front page's pictures (front.png and front-dark.png) for
# hangars, neighbourhoods and energy: drawn from the data, wide, and with
# no words on them. R/frontpage.R uses a project's front.png in place of its
# thumbnail, which stays for link previews. Run from the repository root. @edtiss
# ==============================================================================
suppressPackageStartupMessages({library(sf); library(ggplot2)})
bg <- c(light = "#FFFFFF", dark = "#131313")
save_pic <- function(p, slug, mode) {
  out <- file.path("projects", slug, paste0("front", if (mode == "dark") "-dark", ".png"))
  ragg::agg_png(out, width = 900, height = 520, res = 100, background = bg[[mode]])
  print(p + theme_void() + theme(plot.background = element_rect(fill = bg[[mode]], colour = NA), plot.margin = margin(0, 0, 0, 0), strip.text = element_blank()))
  invisible(dev.off())
}
land <- function(mode) if (mode == "dark") c(fill = "#1c2126", line = "#2c333b") else c(fill = "#f1f1ef", line = "#d6d6d2")

# Hangars: one dot for each person, set out like the seeds of a sunflower around the place they
# asked: blue for people with a space, red for people waiting or asking for a hangar
h <- read.csv("projects/hangars/data/hangars.csv"); req <- read.csv("projects/hangars/data/requests.csv")
spots <- rbind(data.frame(lon = h$lon, lat = h$lat, have = ifelse(is.na(h$spaces_filled_26), 0, h$spaces_filled_26),
                          want = ifelse(is.na(h$waiting_list_26_adj), 0, h$waiting_list_26_adj)),
               data.frame(lon = req$lon, lat = req$lat, have = 0, want = ifelse(is.na(req$Requests_26), 0, req$Requests_26)))
spots <- spots[spots$have + spots$want > 0 & !is.na(spots$lon), ]
seeds <- do.call(rbind, lapply(seq_len(nrow(spots)), function(i) {
  n <- spots$have[i] + spots$want[i]; k <- seq_len(n) - 0.5
  r <- 32 * sqrt(k); a <- k * 137.508 * pi / 180                  # metres; the golden angle
  data.frame(lon = spots$lon[i] + r * cos(a) / (111320 * cos(spots$lat[i] * pi / 180)), lat = spots$lat[i] + r * sin(a) / 110540,
             who = rep(c("have", "want"), c(spots$have[i], spots$want[i])))
}))
for (m in names(bg)) save_pic(
  ggplot(seeds, aes(lon, lat, colour = who)) + geom_point(size = 0.9, stroke = 0) +
    scale_colour_manual(values = c(have = if (m == "dark") pal[["blue_mid"]] else pal[["blue"]], want = if (m == "dark") pal[["yellow"]] else pal[["red"]]), guide = "none") +
    coord_quickmap(xlim = c(-3.30, -3.08), ylim = c(55.905, 55.985), expand = FALSE), "hangars", m)

# 20-minute neighbourhoods: each output area by its share of households, walking then cycling
a <- read.csv("projects/neighbourhoods/data/output_areas.csv")
both <- rbind(data.frame(a[, c("lon", "lat")], share = a$basic_walking / a$households, mode = "Walking"),
              data.frame(a[, c("lon", "lat")], share = a$basic_walking_or_cycling / a$households, mode = "Cycling"))
both$mode <- factor(both$mode, c("Walking", "Cycling"))
for (m in names(bg)) {
  cols <- if (m == "dark") c(pal[["yellow"]], pal[["grey"]], pal[["blue_light"]]) else c(pal[["red"]], "#D6D6CE", pal[["blue"]])
  save_pic(ggplot(both, aes(lon, lat, colour = share)) + geom_point(size = 0.8, stroke = 0) + facet_wrap(~mode) +
             scale_colour_gradientn(colours = cols, limits = c(0, 1), guide = "none") +
             coord_quickmap(xlim = c(-3.34, -3.08), ylim = c(55.895, 55.99)) +
             theme(panel.spacing = unit(18, "pt")), "neighbourhoods", m)
}

# Commuting: made by projects/commuting/pipeline/front_picture.R (it routes every journey)

# Energy: where Edinburgh's electricity comes from, each source a curve into the city,
# as thick as its share and in its fuel's colour
x <- paste(readLines("maps/energy.html", encoding = "UTF-8", warn = FALSE), collapse = "\n")
grab <- function(name) {                                  # the JSON object after "name = "
  i <- regexpr(paste0(name, " = \\{"), x) + nchar(name) + 3; ch <- strsplit(substr(x, i, i + 2e7), "")[[1]]
  d <- cumsum((ch == "{") - (ch == "}")); paste(ch[seq_len(which(d == 0)[1])], collapse = "")
}
councils <- st_read(grab("COUNCILS"), quiet = TRUE)
pts <- jsonlite::fromJSON(grab("DATA"))$points; pts <- pts[!pts$foreign & pts$pct > 0, ]; pts <- pts[order(pts$pct), ]
fuel <- c("Wind" = pal[["blue"]], "Gas" = pal[["red"]], "Nuclear" = pal[["yellow"]], "Biomass & waste" = pal[["olive"]], "Solar" = pal[["red_light"]], "Hydro" = pal[["blue_light"]])
edin <- c(lon = -3.19, lat = 55.945)
for (m in names(bg)) {
  fl <- fuel; if (m == "dark") fl[c("Wind", "Gas", "Solar")] <- pal[c("blue_mid", "red_light", "white")]
  save_pic(ggplot() + geom_sf(data = councils, fill = land(m)[["fill"]], colour = land(m)[["line"]], linewidth = 0.2) +
             geom_curve(data = pts, aes(lon, lat, xend = edin[["lon"]], yend = edin[["lat"]], colour = fuel, linewidth = pct),
                        curvature = 0.25, alpha = 0.55, lineend = "round") +
             geom_point(data = pts, aes(lon, lat, colour = fuel, size = pct), alpha = 0.9, stroke = 0) +
             annotate("point", x = edin[["lon"]], y = edin[["lat"]], size = 4.5, shape = 21, stroke = 1.6,
                      fill = bg[[m]], colour = if (m == "dark") "#e8eaed" else "#1b2127") +
             scale_colour_manual(values = fl, guide = "none") + scale_linewidth(range = c(0.2, 3), guide = "none") +
             scale_size_area(max_size = 7, guide = "none") +
             coord_sf(xlim = c(-8.2, 1.2), ylim = c(54.75, 59.4), expand = FALSE), "energy", m)
}
