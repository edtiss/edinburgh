# Post the latest Omni Centre cycle lane count to Bluesky, if it has not been posted already.
# Run by .github/workflows/bluesky-omni.yml. Needs BLUESKY_HANDLE and BLUESKY_APP_PASSWORD.
# The post carries the animation from animate_day.R; if that fails, the text still goes out.
# To see the post without sending it: Rscript projects/picardy/pipeline/post_bluesky.R --dry-run
library(httr); library(jsonlite)
dry <- "--dry-run" %in% commandArgs(TRUE)
source("projects/picardy/pipeline/weather.R")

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


# Is a value a record against everything before it? "all" = since counting began, "year" = so far this calendar
# year (from 31 January, as almost anything is a record in the first few weeks), otherwise "none".
record_level <- function(value, date, values, dates) {
  earlier <- dates < date
  same_year <- earlier & format(dates, "%Y") == format(date, "%Y")
  if (value > max(values[earlier], 0)) "all"
  else if (format(date, "%m") != "01" | format(date, "%d") == "31") {
    if (any(same_year) && value > max(values[same_year])) "year" else "none"
  } else "none"
}
day_label <- function(level, date) switch(level, all = "All-time record: ", none = "",
                                          year = sprintf("Busiest day of %s so far: ", format(date, "%Y")))
day_record <- record_level(latest, last, d$count, d$date)
headline <- sprintf("%s%s cyclists on %s.", day_label(day_record, last), fmt(latest), fday(last))

# averages only when most of the week was counted; the counter is not always online
week_line <- character()
if (nrow(week) >= 5) {
  # the same 7-day average ending on every earlier day, to compare against
  avg <- sapply(d$date, function(day) { v <- d$count[d$date > day - 7 & d$date <= day]
                                        if (length(v) >= 5) mean(v) else NA })
  ok <- !is.na(avg)
  week_record <- record_level(mean(week$count), last, avg[ok], d$date[ok])
  week_line <- paste0("Average over the last 7 days: ", fmt(mean(week$count)),
                      switch(week_record, all = ", an all-time record", none = "",
                             year = sprintf(", the best week of %s so far", format(last, "%Y"))))
}
last_year <- if (length(week_line) && nrow(before) >= 5) sprintf("Same week last year: %s", fmt(mean(before$count)))
# counts can arrive several days at once, so also catch a record day that was never a headline
best_record <- record_level(best$count, best$date, d$count, d$date)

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

wx <- day_weather(last)
weather <- c(weather_line(wx), daylight_line(wx))

compose <- function(posted = character()) {
  second <- last_year
  # an earlier record day takes the place of last year's line, to fit, unless a past post has covered that day
  if (best$date != last && best_record != "none" && !any(grepl(fday(best$date), posted, fixed = TRUE)))
    second <- sprintf("%s%s on %s", day_label(best_record, best$date), fmt(best$count), fday(best$date))
  build <- function(second, weather) {
    lines <- c(week_line, second)
    paste(c(paste(c(headline, weather), collapse = "\n"), if (length(lines)) paste(lines, collapse = "\n"),
            paste(totals, collapse = "\n"), "Data: Cycling Scotland\n@edtiss"), collapse = "\n\n")
  }
  text <- build(second, weather)
  # too long on some record days: drop last year's line first, then daylight, then the weather
  if (nchar(text) > 300 && identical(second, last_year)) { second <- NULL; text <- build(second, weather) }
  if (nchar(text) > 300) text <- build(second, weather_line(wx))
  if (nchar(text) > 300) text <- build(second, NULL)
  stopifnot(nchar(text) <= 300)                            # Bluesky's limit
  text
}

# the animation of the same day; NULL if it cannot be made
make_video <- function() {
  video <- "projects/picardy/animation/omni_day.mp4"
  unlink(video)
  status <- system2(file.path(R.home("bin"), "Rscript"), "projects/picardy/pipeline/animate_day.R")
  if (status == 0 && file.exists(video)) video else { message("No animation; posting the text only."); NULL }
}

# --- Bluesky
api <- function(method) paste0("https://bsky.social/xrpc/", method)
sign_in <- function() {
  clean <- function(name) gsub("[^!-~]", "", Sys.getenv(name))     # drop spaces, line ends and invisible characters
  handle <- tolower(sub("^@", "", clean("BLUESKY_HANDLE"))); password <- clean("BLUESKY_APP_PASSWORD")
  if (handle == "" || password == "") stop("Set BLUESKY_HANDLE and BLUESKY_APP_PASSWORD")
  if (!grepl("[.@]", handle)) handle <- paste0(handle, ".bsky.social")
  res <- POST(api("com.atproto.server.createSession"), body = list(identifier = handle, password = password),
              encode = "json")
  if (status_code(res) != 200) stop(sprintf("Sign-in failed (%s %s: %s)", status_code(res), content(res)$error, content(res)$message))
  content(res)
}

# Send a video through Bluesky's video service and wait until it can be played. NULL if it cannot be.
upload_video <- function(video, session, auth) tryCatch({
  pds <- Filter(function(x) x$id == "#atproto_pds", session$didDoc$service)[[1]]$serviceEndpoint
  res <- GET(api("com.atproto.server.getServiceAuth"), auth, query = list(
    aud = paste0("did:web:", sub("^https://", "", pds)), lxm = "com.atproto.repo.uploadBlob",
    exp = as.integer(Sys.time()) + 1500))
  stop_for_status(res, "get permission to upload the video")
  token <- add_headers(Authorization = paste("Bearer", content(res)$token))
  res <- POST("https://video.bsky.app/xrpc/app.bsky.video.uploadVideo", token, content_type("video/mp4"),
              query = list(did = session$did, name = paste0("omni-", as.integer(Sys.time()), ".mp4")),
              body = upload_file(video, "video/mp4"), timeout(600))
  body <- content(res, as = "parsed", type = "application/json")
  job <- if (!is.null(body$jobStatus)) body$jobStatus else body
  if (is.null(job$jobId)) stop(sprintf("upload refused (%s %s: %s)", status_code(res), body$error, body$message))
  for (i in 1:60) {
    if (!is.null(job$blob)) return(job$blob)                       # also the answer for a video seen before
    if (identical(job$state, "JOB_STATE_FAILED")) stop("processing failed: ", job$error, " ", job$message)
    Sys.sleep(5)
    job <- content(GET("https://video.bsky.app/xrpc/app.bsky.video.getJobStatus", query = list(jobId = job$jobId)),
                   as = "parsed", type = "application/json")$jobStatus
  }
  stop("still processing after 5 minutes")
}, error = function(e) { message("Video not attached: ", conditionMessage(e)); NULL })

if (dry) {
  cat(compose(), "\n")
  if (nzchar(Sys.getenv("CI"))) {                                   # on GitHub, also try the upload; nothing is posted
    video <- make_video(); session <- sign_in()
    blob <- upload_video(video, session, add_headers(Authorization = paste("Bearer", session$accessJwt)))
    if (is.null(blob)) stop("The video could not be processed")
    cat("Video processed:", blob$size, "bytes\n")
  }
  quit(save = "no")
}

# --- send it
session <- sign_in()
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
text <- compose(posted)
cat(text, "\n")
end <- nchar(text, type = "bytes")
record <- list(`$type` = "app.bsky.feed.post", text = text,
               createdAt = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), langs = list("en-GB"),
               facets = list(list(index = list(byteStart = end - nchar("@edtiss"), byteEnd = end),
                                  features = list(list(`$type` = "app.bsky.richtext.facet#mention",
                                                       did = content(res)$did)))))
video <- make_video()
blob <- if (!is.null(video)) upload_video(video, session, auth)
if (!is.null(blob)) {
  size <- av::av_media_info(video)$video
  record$embed <- list(`$type` = "app.bsky.embed.video", video = blob,
                       aspectRatio = list(width = size$width, height = size$height),
                       alt = sprintf("Animated map of cyclists at the top of Leith Walk on %s. %s passed the counter.",
                                     fday(last), fmt(latest)))
}
res <- POST(api("com.atproto.repo.createRecord"), auth, encode = "json",
            body = list(repo = session$did, collection = "app.bsky.feed.post", record = record))
stop_for_status(res, "post to Bluesky")
cat("Posted: https://bsky.app/profile/", session$did, "/post/", basename(content(res)$uri), "\n", sep = "")
