# ==============================================================================
# edchart.R - charts drawn by the web page itself (HTML and CSS), not as pictures.
# The text is the site's own font at fixed sizes, it stays sharp, it follows light
# and dark mode, and it re-flows on a phone. Each chart is a self-contained card
# (title, key, chart, source), so a screenshot of it stands alone when shared.
#
#   edchart_bars(c("A", "B"), c(10, 4), title = "...", subtitle = "...", source = "...")
#     one bar per label; `value` can be a matrix (one column per series) to stack them
#   edchart_columns(c("2022", "2023"), c(3, 5), ...)   upright columns, for years
# Colours are the JCO ones. Styles: assets/edtiss.scss (.edc). @edtiss
# ==============================================================================
.edc_esc <- function(x) gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE)
.edc_num <- function(x) trimws(format(round(x), big.mark = ",", scientific = FALSE))

.edc_card <- function(title, subtitle, key, body, source, alt) {
  htmltools::HTML(paste0(
    '<figure class="edc" role="group" aria-label="', .edc_esc(alt), '">',
    '<figcaption><b class="edc-title">', .edc_esc(title), "</b>",
    if (!is.null(subtitle)) paste0('<span class="edc-sub">', .edc_esc(subtitle), "</span>"), "</figcaption>",
    key, body,
    '<div class="edc-src">', if (!is.null(source)) paste0("Data: ", .edc_esc(source), "; "), "graph by @edtiss</div></figure>"))
}

edchart_bars <- function(label, value, title, subtitle = NULL, source = NULL, colours = "#CD534C",
                         format = .edc_num, key_title = NULL) {
  m <- as.matrix(value); total <- rowSums(m, na.rm = TRUE); top <- max(total)
  series <- colnames(m); stacked <- ncol(m) > 1
  colours <- rep_len(unname(colours), ncol(m))
  key <- if (stacked) paste0('<ul class="edc-key">', if (!is.null(key_title)) paste0("<li>", key_title, "</li>"),
    paste0('<li><i style="background:', colours, '"></i>', .edc_esc(series), "</li>", collapse = ""), "</ul>")
  rows <- vapply(seq_along(label), function(i) {
    seg <- paste0(vapply(seq_len(ncol(m)), function(j) {
      if (is.na(m[i, j]) || m[i, j] <= 0) return("")
      tip <- paste0(label[i], if (stacked) paste0(", ", series[j]), ": ", format(m[i, j]))
      sprintf('<i style="width:%.3f%%;background:%s" title="%s"></i>', 100 * m[i, j] / top, colours[j], .edc_esc(tip))
    }, ""), collapse = "")
    paste0('<li><span class="edc-lab">', .edc_esc(label[i]), '</span><span class="edc-track"><span class="edc-bar" style="--w:',
           sprintf("%.3f", total[i] / top), '">', gsub("width:([0-9.]+)%", "flex:\\1 0 0", seg), "</span><span class=\"edc-val\">", format(total[i]), "</span></span></li>")
  }, "")
  .edc_card(title, subtitle, key, paste0('<ol class="edc-bars">', paste(rows, collapse = ""), "</ol>"), source,
            paste0(title, ". ", paste0(label, " ", vapply(total, format, ""), collapse = "; ")))
}

edchart_columns <- function(label, value, title, subtitle = NULL, source = NULL, colour = "#0073C2", format = .edc_num) {
  cols <- paste0('<li><span class="edc-col"><span class="edc-val">', vapply(value, format, ""),
                 '</span><i style="height:', sprintf("%.2f", 100 * value / max(value)), "%;background:", colour,
                 '"></i></span><span class="edc-lab">', .edc_esc(label), "</span></li>", collapse = "")
  .edc_card(title, subtitle, NULL, paste0('<ol class="edc-columns">', cols, "</ol>"), source,
            paste0(title, ". ", paste0(label, " ", vapply(value, format, ""), collapse = "; ")))
}
