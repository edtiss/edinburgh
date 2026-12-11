# The site's wording lives in words/<page>.md, so it can be edited without touching code.
# In a page:  w <- words("hangars")   then   `r w("intro", want = "7,100")`
# Each piece starts with a line "@@ name"; {curly} words are filled in with numbers. @edtiss
words <- function(page) {
  lines <- readLines(file.path("words", paste0(page, ".md")), encoding = "UTF-8", warn = FALSE)
  lines <- sub("^﻿", "", lines)
  at <- grep("^@@ ", lines)
  key <- trimws(sub("^@@ ", "", lines[at]))
  body <- mapply(function(a, b) trimws(paste(lines[seq_len(b - a) + a], collapse = "\n")), at, c(at[-1] - 1, length(lines)))
  names(body) <- key
  function(k, ...) {
    if (!k %in% names(body)) stop("words/", page, ".md has no piece called '@@ ", k, "'")
    s <- body[[k]]; v <- list(...)
    for (n in names(v)) s <- gsub(paste0("{", n, "}"), as.character(v[[n]]), s, fixed = TRUE)
    s
  }
}

# Figures on the site are shown to two significant figures (7,100; 23,000; 1.8), except exact one-off
# counts such as a record day, and the reference tables. @edtiss
sig2 <- function(x) trimws(format(signif(x, 2), big.mark = ",", scientific = FALSE))
