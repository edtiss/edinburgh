# Makes thumbnail-dark.png beside each map thumbnail: lightness is flipped on to the dark page
# colour and every hue is kept, so navy lines turn light blue and red stays red. @edtiss
local({
  if (!requireNamespace("png", quietly = TRUE)) return(invisible())
  for (p in c("powderhall", "justeat", "stmarks", "picardy")) {      # hangars, collisions: projects/hangars/pipeline/thumbnail.R; commuting, energy: R/map_thumbnails.R
    src <- file.path("projects", p, "thumbnail.png"); out <- file.path("projects", p, "thumbnail-dark.png")
    if (file.exists(out) && file.mtime(out) >= file.mtime(src)) next
    a <- png::readPNG(src)
    if (length(dim(a)) == 2) a <- array(a, c(dim(a), 3))
    r <- as.vector(a[, , 1]); g <- as.vector(a[, , 2]); b <- as.vector(a[, , 3])
    if (dim(a)[3] == 4) { al <- as.vector(a[, , 4]); r <- r * al + 1 - al; g <- g * al + 1 - al; b <- b * al + 1 - al }
    hi <- pmax(r, g, b); lo <- pmin(r, g, b); l <- (hi + lo) / 2
    new_l <- 0.075 + (1 - l) * 0.72                      # white becomes the page (#0C161E)
    new_l[l < 0.6] <- pmax(new_l[l < 0.6], 0.55)         # strong lines stay bright
    # same hue: keep each pixel's colour offsets, scaled to what the new lightness allows
    room <- function(l) 1 - abs(2 * l - 1)
    k <- ifelse(room(l) > 0.001, room(new_l) / room(l), 0); k <- pmin(k, 1.3)
    f <- function(v) pmin(1, pmax(0, new_l + (v - l) * k))
    nr <- f(r); ng <- f(g); nb <- f(b)
    if (p != "powderhall") {            # these have colour keys: only whites and greys flip
      key <- (hi - lo) > 0.18 & l < 0.72
      nr[key] <- r[key]; ng[key] <- g[key]; nb[key] <- b[key]
    }
    d <- array(c(nr, ng, nb), c(dim(a)[1], dim(a)[2], 3))
    png::writePNG(d, out)
  }
})
