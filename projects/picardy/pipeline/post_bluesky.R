# Post the latest Omni Centre cycle lane count to Bluesky, if it has not been posted already.
# Run by .github/workflows/bluesky-omni.yml. Needs BLUESKY_HANDLE and BLUESKY_APP_PASSWORD.
# To see the post without sending it: Rscript projects/picardy/pipeline/post_bluesky.R --dry-run
library(httr); library(jsonlite)
dry <- "--dry-run" %in% commandArgs(TRUE)

# --- counts, read straight from Cycling Scotland so the post does not wait for the site to rebuild
url <- paste0("https://api.usmart.ai/org/d1b773fa-d2bd-4830-b399-ecfd18e832f3/5421f510-69b1-4deb-a319-135289598388/",
              "latest/urql?limit(10000,0)&sort(-startTime)&eq(location,Edinburgh%2C%20Picardy%20Place)")
res <- GET(url, timeout(120)); stop_for_status(res)
raw <- fromJSON(content(res, as = "text", encoding = "UTF-8"))
d <- unique(data.frame(date = as.Date(substr(raw$startTime, 1, 10)), count = raw$count)[raw$class == "cycle", ])
d <- d[d$count != 0 & d$date > as.Date("2021-07-31"), ]     # same filter as pull_counts.R
stopifnot(nrow(d) > 0)

# --- the post
fmt <- function(x) format(round(x), big.mark = ",", trim = TRUE)
fday <- function(x) paste(format(x, "%A"), as.integer(format(x, "%d")), format(x, "%B"))
last <- max(d$date)
latest <- d$count[d$date == last][1]
week <- d[d$date > last - 7, ]
before <- d[d$date > last - 371 & d$date <= last - 364, ]  # same weekdays a year earlier
best <- week[which.max(week$count), ]

headline <- sprintf("%s cyclists on %s.", fmt(latest), fday(last))
lines <- character()
# averages only when most of the week was counted; the counter is not always online
if (nrow(week) >= 5) {
  lines <- sprintf("Average over the last 7 days: %s", fmt(mean(week$count)))
  if (nrow(before) >= 5) lines <- c(lines, sprintf("Same week last year: %s", fmt(mean(before$count))))
}
if (best$count > max(d$count[d$date < best$date], 0))   # takes the place of last year's line, to fit
  lines <- c(head(lines, 1), sprintf("New daily record: %s on %s", fmt(best$count), fday(best$date)))

# This year's total and year-end projection, by the same method as the site (index.qmd): days with no count,
# both gaps and the rest of the year, are imputed, and the projection is the mean of 20 imputations.
yr <- as.integer(format(last, "%Y"))
x <- data.frame(date = seq(as.Date("2022-01-01"), as.Date(paste0(yr, "-12-31")), by = "day"))
x$count <- d$count[match(x$date, d$date)]
x$doy <- as.POSIXlt(x$date)$yday + 1
x$wd <- factor(format(x$date, "%u")); x$mo <- factor(as.integer(format(x$date, "%m")))
x$y <- factor(format(x$date, "%Y"))
imp <- mice::mice(x[c("count", "doy", "wd", "mo", "y")], method = "norm", m = 20, seed = 42, printFlag = FALSE)
est <- sapply(1:20, function(i) pmax(0, mice::complete(imp, i)$count))
this_year <- x$y == yr
so_far <- mean(colSums(est[this_year & x$date <= last, , drop = FALSE]))
year_end <- mean(colSums(est[this_year, , drop = FALSE]))
# In December the imputation alone misses how sharply Christmas drops, so average its figure for the remaining
# days with one from the previous three years: their drop from October-November, applied to this year's.
if (format(last, "%m") == "12" && format(last, "%d") != "31") {
  between <- function(a, b) mean(d$count[d$date >= a & d$date <= b])
  autumn <- function(y) between(as.Date(paste0(y, "-10-01")), as.Date(paste0(y, "-11-30")))
  rest <- function(y) between(as.Date(paste0(y, format(last, "-%m-%d"))) + 1, as.Date(paste0(y, "-12-31")))
  past <- autumn(yr) * mean(sapply((yr - 3):(yr - 1), function(y) rest(y) / autumn(y)))
  days_left <- as.integer(as.Date(paste0(yr, "-12-31")) - last)
  year_end <- so_far + (year_end - so_far + past * days_left) / 2
}
k <- function(v, to) format(round(v / to) * to, big.mark = ",", scientific = FALSE, trim = TRUE)
totals <- sprintf("Total cyclists so far this year: around %s", k(so_far, 1000))
# projection from the end of January (the earliest date tested against past years) until the year is complete
if (last >= as.Date(paste0(yr, "-01-31")) && format(last, "%m-%d") != "12-31")
  totals <- c(totals, sprintf("Projected %d total: around %s", yr, k(year_end, 10000)))

text <- paste(c(headline, if (length(lines)) paste(lines, collapse = "\n"),
                paste(totals, collapse = "\n"), "Data: Cycling Scotland\n@edtiss"), collapse = "\n\n")
stopifnot(nchar(text) <= 300)                              # Bluesky's limit

cat(text, "\n")
if (dry) quit(save = "no")

# --- send it
handle <- Sys.getenv("BLUESKY_HANDLE"); password <- Sys.getenv("BLUESKY_APP_PASSWORD")
if (handle == "" || password == "") stop("Set BLUESKY_HANDLE and BLUESKY_APP_PASSWORD")
api <- function(method) paste0("https://bsky.social/xrpc/", method)

res <- POST(api("com.atproto.server.createSession"), body = list(identifier = handle, password = password),
            encode = "json")
stop_for_status(res, "sign in to Bluesky")
session <- content(res)
auth <- add_headers(Authorization = paste("Bearer", session$accessJwt))

# skip if one of the recent posts already reports this day
res <- GET(api("com.atproto.repo.listRecords"), auth,
           query = list(repo = session$did, collection = "app.bsky.feed.post", limit = 10))
stop_for_status(res, "read earlier posts")
posted <- vapply(content(res)$records, function(r) r$value$text, "")
if (any(grepl(paste0("cyclists on ", fday(last), "."), posted, fixed = TRUE))) {
  cat("Already posted; nothing to do.\n")
  quit(save = "no")
}

# make the closing @edtiss a real mention
res <- GET(api("com.atproto.identity.resolveHandle"), auth, query = list(handle = "edtiss.bsky.social"))
stop_for_status(res, "look up @edtiss")
end <- nchar(text, type = "bytes")
record <- list(`$type` = "app.bsky.feed.post", text = text,
               createdAt = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), langs = list("en-GB"),
               facets = list(list(index = list(byteStart = end - nchar("@edtiss"), byteEnd = end),
                                  features = list(list(`$type` = "app.bsky.richtext.facet#mention",
                                                       did = content(res)$did)))))
res <- POST(api("com.atproto.repo.createRecord"), auth, encode = "json",
            body = list(repo = session$did, collection = "app.bsky.feed.post", record = record))
stop_for_status(res, "post to Bluesky")
cat("Posted.\n")
