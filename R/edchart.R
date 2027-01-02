# ==============================================================================
# edchart.R - charts drawn by the web page itself (HTML, CSS and a little SVG), not
# as pictures. The text is the site's own font at fixed sizes, it stays sharp, it
# follows light and dark mode, and it re-flows on a phone. Each chart is a
# self-contained card (title, key, chart, source), so a screenshot of it stands alone.
#
#   edchart_bars()     one bar per label; a matrix of values (one column per series) stacks them
#   edchart_groups()   two or more bars side by side under each label
#   edchart_columns()  upright columns, for years
#   edchart_lines()    lines over time
#   edchart_waffle()   blocks of squares, in panels
#   edchart_sankey()   flows from one set of boxes to another
#   edchart_svg()      a drawing made elsewhere (a map), in the same card
# Colours are the ones in R/colours.R. Styles: assets/edtiss.scss (.edc). @edtiss
# ==============================================================================
.edc_esc <- function(x) gsub('"', "&quot;", gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE), fixed = TRUE)
.edc_num <- function(x) trimws(format(signif(x, 2), big.mark = ",", scientific = FALSE))   # two significant figures, as in the text

.edc_key <- function(labels, colours, title = NULL)
  paste0('<ul class="edc-key">', if (!is.null(title)) paste0("<li>", .edc_esc(title), "</li>"),
         paste0('<li><i style="background:', colours, '"></i>', .edc_esc(labels), "</li>", collapse = ""), "</ul>")

.edc_card <- function(title, subtitle, key, body, source, alt)
  htmltools::HTML(paste0(
    '<figure class="edc" role="group" aria-label="', .edc_esc(alt), '">',
    '<figcaption><b class="edc-title">', .edc_esc(title), "</b>",
    if (!is.null(subtitle)) paste0('<span class="edc-sub">', .edc_esc(subtitle), "</span>"), "</figcaption>",
    key, body,
    '<div class="edc-src">', if (!is.null(source)) paste0("Source: ", .edc_esc(sub("^(.)", "\\U\\1", source, perl = TRUE)), ". "), "Chart: @edtiss</div></figure>"))

# value: vector, or matrix with series names. `labels_at_end` replaces the printed totals;
# `top` fixes the full width (use 1 for shares); `key_order` / `key_labels` tidy the key
edchart_bars <- function(label, value, title, subtitle = NULL, source = NULL, colours = ed_s[1],
                         format = .edc_num, key_title = NULL, end = NULL, top = NULL, key = NULL, shares = FALSE) {
  m <- as.matrix(value); total <- rowSums(m, na.rm = TRUE); if (is.null(top)) top <- max(total)
  series <- colnames(m); stacked <- ncol(m) > 1
  colours <- rep_len(unname(colours), ncol(m))
  if (is.null(end)) end <- vapply(total, format, "")
  if (is.null(key) && stacked) key <- .edc_key(series, colours, key_title)
  rows <- vapply(seq_along(label), function(i) {
    seg <- paste0(vapply(seq_len(ncol(m)), function(j) {
      if (is.na(m[i, j]) || m[i, j] <= 0) return("")
      sprintf('<i style="flex:%.5f 0 0;background:%s"></i>', m[i, j] / total[i], colours[j])
    }, ""), collapse = "")
    tip <- if (!stacked) end[i] else {                                   # shares = TRUE: counts and money also give each part as a percentage of its bar
      part <- paste0(series, " ", vapply(m[i, ], format, ""))
      if (shares) part <- paste0(part, " (", ifelse(m[i, ] > 0 & m[i, ] / total[i] < 0.005, "<1", round(100 * m[i, ] / total[i])), "%)")[!is.na(m[i, ]) & m[i, ] > 0]
      paste(part, collapse = ", ")
    }
    paste0('<li title="', .edc_esc(paste0(label[i], ": ", tip)), '"><span class="edc-lab">', .edc_esc(label[i]),
           '</span><span class="edc-track"><span class="edc-bar" style="--w:', sprintf("%.4f", total[i] / top), '">', seg,
           '</span><span class="edc-val">', end[i], "</span></span></li>")
  }, "")
  .edc_card(title, subtitle, key, paste0('<ol class="edc-bars">', paste(rows, collapse = ""), "</ol>"), source,
            paste0(title, ". ", paste0(label, " ", end, collapse = "; ")))
}

edchart_groups <- function(label, value, title, subtitle = NULL, source = NULL, colours, format = .edc_num) {
  m <- as.matrix(value); top <- max(m); series <- colnames(m); colours <- rep_len(unname(colours), ncol(m))
  rows <- vapply(seq_along(label), function(i) {
    bars <- paste0(vapply(seq_len(ncol(m)), function(j) paste0(
      '<span class="edc-track" title="', .edc_esc(paste0(label[i], ", ", series[j], ": ", format(m[i, j]))), '"><span class="edc-bar thin" style="--w:',
      sprintf("%.4f", m[i, j] / top), ";background:", colours[j], '"></span><span class="edc-val">', format(m[i, j]), "</span></span>"), ""), collapse = "")
    paste0('<li><span class="edc-lab">', .edc_esc(label[i]), '</span><span class="edc-group">', bars, "</span></li>")
  }, "")
  .edc_card(title, subtitle, .edc_key(series, colours), paste0('<ol class="edc-bars">', paste(rows, collapse = ""), "</ol>"), source,
            paste0(title, ". ", paste0(label, ": ", apply(m, 1, function(r) paste(series, r, collapse = ", ")), collapse = "; ")))
}

# Change: one row per place, with an outlined number for `before` and a solid one for `after`, joined by a line; one solid number
# where nothing changes. Both are coloured by band: red below cuts[1], light blue below cuts[2], dark blue from there up.
edchart_change <- function(label, before, after, cuts, from, to, series, bands, marks, title, subtitle = NULL, source = NULL,
                           bold = rep(FALSE, length(label)), format = .edc_num) {
  x <- function(v) sprintf("%.2f%%", 100 * (v - from) / (to - from))
  band <- function(v) c("low", "mid", "ok")[findInterval(round(v, 1), cuts) + 1]
  dot <- function(v, type) paste0('<b class="', type, " ", band(v), '" style="left:', x(v), '">', format(v), "</b>")
  lines <- paste0('<i class="cut" style="left:', x(cuts), '"></i>', collapse = "")
  rows <- vapply(seq_along(label), function(i) {
    same <- format(before[i]) == format(after[i])
    paste0('<li title="', .edc_esc(paste0(label[i], ": ", series[1], " ", format(before[i]), ", ", series[2], " ", format(after[i]))), '"><span class="edc-lab">',
           if (bold[i]) "<strong>", .edc_esc(label[i]), if (bold[i]) "</strong>", '</span><span class="edc-change">', lines,
           if (!same) paste0('<i class="join" style="left:', x(before[i]), ";width:", x(from + after[i] - before[i]), '"></i>', dot(before[i], "was")), dot(after[i], "now"), "</span></li>")
  }, "")
  head <- paste0('<li class="edc-marks" aria-hidden="true"><span class="edc-lab"></span><span class="edc-change">', paste0('<em style="left:', x(cuts), '">', .edc_esc(marks), "</em>", collapse = ""), "</span></li>")
  key <- paste0('<ul class="edc-key edc-change-key">', paste0('<li><i class="', c("was", "now"), '"></i>', .edc_esc(series), "</li>", collapse = ""),
                paste0('<li><i class="', c("low", "mid", "ok"), '"></i>', .edc_esc(bands), "</li>", collapse = ""), "</ul>")
  .edc_card(title, subtitle, key, paste0('<ol class="edc-bars edc-changes">', head, paste(rows, collapse = ""), "</ol>"), source,
            paste0(title, ". ", paste0(label, " ", vapply(before, format, ""), " to ", vapply(after, format, ""), collapse = "; ")))
}

# `projected`: logical, same length; those columns are drawn in yellow with a dashed edge
edchart_columns <- function(label, value, title, subtitle = NULL, source = NULL, colour = ed_s[1], format = .edc_num,
                            projected = NULL, projected_label = "Projected", actual_label = "Counted, gaps filled", note = NULL) {
  if (is.null(projected)) projected <- rep(FALSE, length(value))
  cols <- paste0('<li><span class="edc-col"><span class="edc-val">', vapply(value, format, ""),
                 '</span><i class="', ifelse(projected, "proj", ""), '" style="height:', sprintf("%.2f", 100 * value / max(value)), "%;background:",
                 ifelse(projected, ed_highlight, colour), '"></i></span><span class="edc-lab">', .edc_esc(label), "</span></li>", collapse = "")
  key <- if (any(projected)) .edc_key(c(actual_label, projected_label), c(if (!is.null(actual_label)) colour, ed_highlight))
  .edc_card(title, subtitle, key, paste0('<ol class="edc-columns">', cols, "</ol>", if (!is.null(note)) paste0('<p class="edc-note">', .edc_esc(note), "</p>")), source,
            paste0(title, ". ", paste0(label, " ", vapply(value, format, ""), ifelse(projected, " (projected)", ""), collapse = "; ")))
}

# x: Date; series: character; value: numeric. The last value of each line is printed beside it
edchart_lines <- function(x, series, value, title, subtitle = NULL, source = NULL, colours, format = .edc_num,
                          years = NULL, step = NULL, dashed = character(), ends = TRUE, base = 0, side = FALSE) {
  nm <- names(colours); top_raw <- max(value)
  if (is.null(step)) step <- diff(pretty(c(base, top_raw), 4))[1]
  top <- ceiling(top_raw / step) * step
  num <- as.numeric(x); lo <- min(num); hi <- max(num)
  fx <- function(v) 100 * (v - lo) / (hi - lo); fy <- function(v) 100 * (1 - (v - base) / (top - base))
  ticks <- seq(base, top, step)
  if (is.null(years)) years <- pretty(as.numeric(format(x, "%Y")), 5)
  yn <- as.numeric(as.Date(paste0(years, "-01-01"))); keep <- yn >= lo & yn <= hi
  grid <- paste0('<span class="edc-gy" style="top:', sprintf("%.2f", fy(ticks)), '%"><em>', vapply(ticks, format, ""), "</em></span>", collapse = "")
  xlab <- paste0('<span style="left:', sprintf("%.2f", fx(yn[keep])), '%">', years[keep], "</span>", collapse = "")
  svg <- ""; dots <- ""
  for (s in nm) {
    i <- which(series == s); i <- i[order(num[i])]
    svg <- paste0(svg, '<polyline points="', paste(sprintf("%.2f,%.2f", fx(num[i]), fy(value[i])), collapse = " "), '" style="stroke:', colours[[s]], if (s %in% dashed) ";stroke-dasharray:6 5", '"/>')
    dots <- paste0(dots, paste0('<i style="left:', sprintf("%.2f", fx(num[i])), "%;top:", sprintf("%.2f", fy(value[i])), "%;background:", colours[[s]],
                                '" title="', s, " ", base::format(x[i], "%B %Y"), ": ", vapply(value[i], format, ""), '"></i>', collapse = ""),
                   if (ends) paste0('<b style="top:', sprintf("%.2f", fy(value[i][length(i)])), '%;color:inherit">', format(value[i][length(i)]), "</b>"))
  }
  body <- paste0('<div class="edc-lines"><div class="edc-plot">', grid,
                 '<svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">', svg, "</svg>", dots, '</div><div class="edc-x">', xlab, "</div></div>")
  card <- .edc_card(title, subtitle, .edc_key(nm, unname(colours)), body, source,
            paste0(title, ". ", paste0(nm, " ", vapply(nm, function(s) format(value[series == s][which.max(num[series == s])]), ""), " latest", collapse = "; ")))
  # side: the key sits to the right of a taller chart, so differences up and down are easier to see
  if (side) htmltools::HTML(sub('class="edc"', 'class="edc side"', card, fixed = TRUE)) else card
}

# data: panel, area, mode, squares. `colours` named by mode; `split`: a mode drawn half and half
edchart_waffle <- function(data, panels, colours, title, subtitle = NULL, source = NULL, split = list()) {
  fill <- colours
  for (s in names(split)) fill[[s]] <- paste0("linear-gradient(45deg,", split[[s]][1], " 50%,", split[[s]][2], " 50%)")
  body <- paste0('<div class="edc-waffle">', paste0(vapply(panels, function(p) {
    d <- data[data$panel == p, ]
    blocks <- vapply(unique(data$area), function(a) {
      e <- d[d$area == a, ]; e <- e[match(names(colours), e$mode, nomatch = 0), ]
      sq <- paste0(rep(paste0('<i style="background:', unlist(fill[e$mode]), '" title="', e$mode, '"></i>'), e$squares), collapse = "")
      paste0('<div class="edc-block"><span>', .edc_esc(a), "</span><div>", sq, "</div></div>")
    }, "")
    paste0('<section><b>', p, "</b>", paste(blocks, collapse = ""), "</section>")
  }, ""), collapse = ""), "</div>")
  .edc_card(title, subtitle, .edc_key(names(colours), unlist(fill[names(colours)])), body, source, title)
}

# Sankey: boxes on the left flow to boxes on the right. flows: from, to, n. `left` and
# `right` give each side's order, top down; `colours` named by node (ribbons take the
# colour of where they end up, faint if nothing changes)
edchart_sankey <- function(flows, left, right, colours, title, subtitle = NULL, source = NULL,
                           heads = c("Now", "Could"), height = 520, gap = 22, unit = "commuters", tip_text = NULL, colour_by = "to", as_share = FALSE) {
  total <- sum(flows$n)
  stopifnot(all(flows$from %in% left), all(flows$to %in% right))
  scale <- (height - gap * (max(length(left), length(right)) - 1)) / total
  boxes <- function(nodes, end) {               # each side centred in the same height
    v <- vapply(nodes, function(k) sum(flows$n[flows[[end]] == k]), 0)
    h <- v * scale; top <- cumsum(c(0, head(h + gap, -1)))
    data.frame(node = nodes, n = v, h = h, top = top + (height - sum(h) - gap * (length(h) - 1)) / 2)
  }
  L <- boxes(left, "from"); R <- boxes(right, "to")
  f <- flows
  f <- f[order(match(f$from, left), match(f$to, right)), ]      # each flow takes a slice of both its boxes
  f$y0 <- L$top[match(f$from, left)] + (ave(f$n, f$from, FUN = cumsum) - f$n) * scale
  f <- f[order(match(f$to, right), match(f$from, left)), ]
  f$y1 <- R$top[match(f$to, right)] + (ave(f$n, f$to, FUN = cumsum) - f$n) * scale
  num <- function(x) .edc_num(round(x, -2))
  amount <- function(x) if (as_share) paste0(ifelse(x / total < 0.005 & x > 0, "<1", round(100 * x / total)), "% ", unit) else paste(num(x), unit)   # as_share: show a share of the total, not a count
  same <- f$from == f$to
  ribbons <- paste0(vapply(order(!same), function(i) {          # unchanged ones underneath
    tip <- paste0(f$from[i], if (same[i]) " now and could: " else paste0(" now, could be ", tolower(f$to[i]), ": "), amount(f$n[i]))
    if (!is.null(tip_text)) tip <- paste0(tip_text(f$from[i], f$to[i]), ": ", amount(f$n[i]))
    h <- f$n[i] * scale; a <- f$y0[i]; b <- f$y1[i]
    sprintf('<path class="%s" style="fill:%s" title="%s" d="M0,%.2fC50,%.2f 50,%.2f 100,%.2fL100,%.2fC50,%.2f 50,%.2f 0,%.2fZ"/>',
            if (same[i]) "same" else "", colours[[f[[colour_by]][i]]], .edc_esc(tip), a, a, b, b, b + h, b + h, a + h, a + h)
  }, ""), collapse = "")
  side <- function(B, cls, head) paste0('<div class="edc-sk-', cls, '">', paste0(
    '<span style="top:', sprintf("%.2f", B$top + B$h / 2), 'px" title="', .edc_esc(paste0(B$node, ", ", tolower(head), ": ", amount(B$n))), '">',
    .edc_esc(B$node), " <b>", ifelse(B$n / total < 0.005 & B$n > 0, "&lt;1", round(100 * B$n / total)), "%</b></span>", collapse = ""), "</div>")
  bars <- function(B, cls) paste0('<i class="', cls, '" style="top:', sprintf("%.2f", B$top), "px;height:", sprintf("%.2f", B$h),
                                  "px;background:", unname(colours[B$node]), '"></i>', collapse = "")
  body <- paste0('<div class="edc-sankey"><div class="edc-sk-head"><b>', heads[1], "</b><b>", heads[2], "</b></div>",
                 '<div class="edc-sk-body" style="height:', height, 'px">', side(L, "left", heads[1]),
                 '<div class="edc-sk-flow"><svg viewBox="0 0 100 ', height, '" preserveAspectRatio="none" aria-hidden="true">',
                 ribbons, "</svg>", bars(L, "l"), bars(R, "r"), "</div>", side(R, "right", heads[2]), "</div></div>")
  share <- function(B) paste(B$node, paste0(round(100 * B$n / total), "%"), collapse = ", ")
  .edc_card(title, subtitle, NULL, body, source, paste0(title, ". ", heads[1], ": ", share(L), ". ", heads[2], ": ", share(R)))
}

edchart_svg <- function(file, title, subtitle = NULL, source = NULL, key_labels = NULL, key_colours = NULL, key_title = NULL)
  .edc_card(title, subtitle, if (!is.null(key_labels)) .edc_key(key_labels, key_colours, key_title),
            paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = ""), source, title)

# Venn diagram of two overlapping groups of households, with a third, separate circle for those in neither.
# Every circle is drawn with its area in proportion to its count.
# a, b: names of the two groups; counts: c(a_only, both, b_only, neither); colours: a, b and neither
edchart_venn <- function(a, b, counts, colours, title, subtitle = NULL, source = NULL, unit = "households", neither = "Neither") {
  stopifnot(length(counts) == 4, length(colours) == 3)
  counts <- pmax(round(counts), 0)                                                 # no "-0.000001" from rounding in the inputs
  n_a <- counts[1] + counts[2]; n_b <- counts[3] + counts[2]; total <- sum(counts)
  r1 <- sqrt(n_a / pi); r2 <- sqrt(n_b / pi); rn <- sqrt(max(counts[4], 0) / pi)
  lens <- function(d) {
    if (d >= r1 + r2) return(0)
    if (d <= abs(r1 - r2)) return(pi * min(r1, r2)^2)
    r1^2 * acos((d^2 + r1^2 - r2^2) / (2 * d * r1)) + r2^2 * acos((d^2 + r2^2 - r1^2) / (2 * d * r2)) -
      0.5 * sqrt((-d + r1 + r2) * (d + r1 - r2) * (d - r1 + r2) * (d + r1 + r2))
  }
  d <- if (counts[2] <= 0) r1 + r2 else if (counts[2] >= min(n_a, n_b)) abs(r1 - r2) else
    uniroot(function(x) lens(x) - counts[2], c(abs(r1 - r2), r1 + r2))$root
  gap <- 0.35 * max(r1, r2)
  k <- min(46 / (2 * max(r1, r2, rn)), 94 / (r1 + d + r2 + gap + 2 * rn))          # fit a 100 x 66 drawing
  r1 <- r1 * k; r2 <- r2 * k; rn <- rn * k; d <- d * k; gap <- gap * k
  x0 <- 50 - (r1 + d + r2 + gap + 2 * rn) / 2
  x1 <- x0 + r1; x2 <- x1 + d; xn <- x2 + r2 + gap + rn; y <- 30
  # the middle of each region, along the line through the two centres
  mid <- c(((x1 - r1) + (x2 - r2)) / 2, ((x2 - r2) + (x1 + r1)) / 2, ((x1 + r1) + (x2 + r2)) / 2)
  if (counts[1] <= 0 || x2 - r2 < x1 - r1) mid[1] <- NA
  if (counts[3] <= 0 || x1 + r1 > x2 + r2) mid[3] <- NA
  num <- function(v) trimws(format(signif(v, 2), big.mark = ",", scientific = FALSE))  # modelled estimates: two significant figures
  pc <- function(v) paste0(ifelse(v > 0 & v / total < 0.005, "<1", round(100 * v / total)), "%")
  label <- function(v, left, top, what, cls = "") paste0('<span class="edc-vn ', cls, '" style="left:', sprintf("%.2f", left), "%;top:", sprintf("%.2f", top),
    '%" title="', .edc_esc(paste0(what, ": ", num(v), " ", unit, " (", pc(v), ")")), '"><b>', pc(v), "</b><em>", num(v), "</em></span>")
  top <- 100 * y / 66
  labels <- paste0(
    if (!is.na(mid[1])) label(counts[1], mid[1], top, paste("Only", a)),
    label(counts[2], mid[2], top, "Both"),
    if (!is.na(mid[3])) label(counts[3], mid[3], top, paste("Only", b)),
    label(counts[4], xn, 100 * (y + rn) / 66 + 2, neither, "under"), collapse = "")
  circle <- function(x, r, col) sprintf('<circle cx="%.2f" cy="%d" r="%.2f" style="fill:%s;stroke:%s"/>', x, y, r, col, col)
  svg <- paste0('<svg viewBox="0 0 100 66" aria-hidden="true">', circle(x1, r1, colours[1]), circle(x2, r2, colours[2]), circle(xn, rn, colours[3]), "</svg>")
  chip <- function(col, name, n) paste0('<span><i style="background:', col, '"></i><b>', .edc_esc(name), "</b> ", num(n), " (", pc(n), ")</span>")
  head <- paste0('<div class="edc-vn-head">', chip(colours[1], a, n_a), chip(colours[2], b, n_b), chip(colours[3], neither, counts[4]), "</div>")
  body <- paste0(head, '<div class="edc-venn">', svg, labels, "</div>")
  alt <- paste0(title, ". ", a, " and ", b, ": ", num(counts[2]), ". Only ", a, ": ", num(counts[1]), ". Only ", b, ": ", num(counts[3]), ". ", neither, ": ", num(counts[4]), ".")
  .edc_card(title, subtitle, NULL, body, source, alt)
}


# Box and whisker rows. lo/q1/med/q3/hi are vectors (one per label); the box is q1 to q3, the white line the
# median, the thin line the whiskers (lo to hi; say in the subtitle what they are). log = TRUE for a log axis.
# ticks: the values to label on the axis; `end` the text at the end of each row.
edchart_box <- function(label, lo, q1, med, q3, hi, title, subtitle = NULL, source = NULL, colours = ed_s[1],
                        log = FALSE, ticks = NULL, format = .edc_num, end = NULL) {
  tf <- if (log) function(v) log10(pmax(v, 0.5)) else identity
  if (is.null(ticks)) ticks <- pretty(c(0, hi), 5)
  a <- min(tf(ticks)); b <- max(tf(ticks)); px <- function(v) pmin(pmax(100 * (tf(v) - a) / (b - a), 0), 100)
  colours <- rep_len(unname(colours), length(label))
  if (is.null(end)) end <- paste0(vapply(med, format, ""), " (", vapply(q1, format, ""), " to ", vapply(q3, format, ""), ")")
  grid <- paste0('<b class="g" style="left:', sprintf("%.2f", px(ticks)), '%"></b>', collapse = "")
  rows <- vapply(seq_along(label), function(i) {
    tip <- paste0(label[i], ": median ", format(med[i]), "; middle half ", format(q1[i]), " to ", format(q3[i]), "; whiskers ", format(lo[i]), " to ", format(hi[i]))
    paste0('<li title="', .edc_esc(tip), '"><span class="edc-lab">', .edc_esc(label[i]), '</span><span class="edc-track"><span class="edc-box" style="--c:', colours[i], '">', grid,
           sprintf('<i class="w" style="left:%.2f%%;width:%.2f%%"></i><i class="b" style="left:%.2f%%;width:%.2f%%"></i><i class="m" style="left:%.2f%%"></i>',
                   px(lo[i]), px(hi[i]) - px(lo[i]), px(q1[i]), max(px(q3[i]) - px(q1[i]), 0.6), px(med[i])),
           '</span><span class="edc-val">', .edc_esc(end[i]), "</span></span></li>")
  }, "")
  axis <- paste0('<li class="edc-axisrow"><span class="edc-lab"></span><span class="edc-track"><span class="edc-box edc-axis">',
                 paste0('<em style="left:', sprintf("%.2f", px(ticks)), '%">', vapply(ticks, format, ""), "</em>", collapse = ""), "</span></span></li>")
  .edc_card(title, subtitle, "", paste0('<ol class="edc-bars edc-boxes">', paste(rows, collapse = ""), axis, "</ol>"), source,
            paste0(title, ". ", paste0(label, " median ", vapply(med, format, ""), collapse = "; ")))
}

# Scatter: one dot per row. x and y are numbers; log = TRUE on an axis for a log scale; `group` colours the dots
# (named `colours`); `label` is written beside a dot where `show` is TRUE and in the tooltip of every dot.
edchart_scatter <- function(x, y, group, label, colours, title, subtitle = NULL, source = NULL, xlog = FALSE, ylog = FALSE,
                            xticks, yticks, xlab = "", ylab = "", show = rep(FALSE, length(x)), format = .edc_num) {
  tx <- if (xlog) log10 else identity; ty <- if (ylog) log10 else identity
  fx <- function(v) 100 * (tx(v) - tx(min(xticks))) / (tx(max(xticks)) - tx(min(xticks)))
  fy <- function(v) 100 * (1 - (ty(v) - ty(min(yticks))) / (ty(max(yticks)) - ty(min(yticks))))
  gy <- paste0('<span class="edc-gy" style="top:', sprintf("%.2f", fy(yticks)), '%"><em>', vapply(yticks, format, ""), "</em></span>", collapse = "")
  gx <- paste0('<span class="edc-gx" style="left:', sprintf("%.2f", fx(xticks)), '%"></span>', collapse = "")
  xl <- paste0('<span style="left:', sprintf("%.2f", fx(xticks)), '%">', vapply(xticks, format, ""), "</span>", collapse = "")
  dots <- paste0('<i class="pt" style="left:', sprintf("%.2f", fx(x)), "%;top:", sprintf("%.2f", fy(y)), "%;background:", colours[group], '" title="',
                 .edc_esc(paste0(label, ": ", format(x), " jobs, median ", format(y), " days")), '"></i>', collapse = "")
  labs <- paste0('<span class="edc-pl', ifelse(fx(x[show]) > 62, " l", ""), '" style="left:', sprintf("%.2f", fx(x[show])), "%;top:", sprintf("%.2f", fy(y[show])), '%">', .edc_esc(label[show]), "</span>", collapse = "")
  body <- paste0('<div class="edc-lines"><div class="edc-ylab">', .edc_esc(ylab), '</div><div class="edc-plot">', gx, gy, dots, labs, '</div><div class="edc-x">', xl, "</div>",
                 '<div class="edc-xlab">', .edc_esc(xlab), "</div></div>")
  .edc_card(title, subtitle, .edc_key(names(colours), unname(colours)), body, source, paste0(title, ". ", length(x), " points"))
}
