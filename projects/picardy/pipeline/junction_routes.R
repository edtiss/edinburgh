# The ways through the Picardy Place junction, as agreed from the check diagram. Used by animate_day.R
# and animation/movements.R, after the street network has been built. @edtiss
k <- 1080 / width
# waypoints are pixel positions on the 1080-wide animation frame
at <- list(walk = c(1040, 80), walkroad = c(1050, 0), fork = c(750, 402), count = c(689, 482), street = c(575, 960),
           east = c(655, 418), middle = c(430, 470), yorkw = c(100, 515), yorkroad = c(5, 540), brough = c(85, 150), top = c(255, 413), north1 = c(800, 245), north2 = c(975, 15), rightfork = c(337, 440),
           picardy = c(550, 335), bend = c(715, 325), join = c(742, 383))
node <- function(p, ok = nodes$k) { s <- nodes[nodes$k %in% ok, ]; s$k[which.min((s$x - p[1] / k)^2 + (s$y - p[2] / k)^2)] }
both_ways <- edges
# the same streets, but one-way carriageways only in their legal direction
one_way <- do.call(rbind, lapply(ways, function(e) {
  g <- xy(e); x <- px(g$lon); y <- py(g$lat); m <- length(x); if (m < 2) return(NULL)
  carriageway <- isTRUE(e$tags$highway %in% c("primary", "secondary", "tertiary", "trunk", "unclassified", "residential", "service"))
  fw <- data.frame(x1 = x[-m], y1 = y[-m], x2 = x[-1], y2 = y[-1], road = carriageway, cyc = is_cycle(e$tags))
  bw <- data.frame(x1 = fw$x2, y1 = fw$y2, x2 = fw$x1, y2 = fw$y1, road = fw$road, cyc = fw$cyc)
  if (carriageway && identical(e$tags$oneway, "yes")) fw else rbind(fw, bw)
}))
one_way$a <- key(one_way$x1, one_way$y1); one_way$b <- key(one_way$x2, one_way$y2)
one_way$len <- sqrt((one_way$x2 - one_way$x1)^2 + (one_way$y2 - one_way$y1)^2)
# how = "lane" prefers cycle lanes; "road" keeps to the carriageway
via <- function(how, ..., table = both_ways) {
  edges <<- table; w <- c(...)
  cost <- if (how == "lane") table$len * ifelse(table$cyc, 1, ifelse(table$road, 2.5, 4)) else table$len * ifelse(table$road, 1, 60)
  ok <- if (how == "lane") table$a[table$cyc] else table$a[table$road]
  do.call(rbind, lapply(seq_len(length(w) - 1), function(i) shortest(node(at[[w[i]]], ok), node(at[[w[i + 1]]], ok), cost)))
}
northbound <- function(to) tryCatch(via("road", "street", to, table = one_way), error = function(e) {
  message("no one-way route to ", to, "; drawn ignoring one-way"); via("road", "street", to) })
moves <- list(
  list("1  Leith Walk \u2192 Leith Street", "southbound, passes the counter", via("lane", "walk", "fork", "count", "street")),
  list("2  Leith Walk \u2192 York Place", "southbound, turns off before the counter", via("lane", "walk", "fork", "east", "middle", "yorkw")),
  list("3  Broughton Street \u2192 Leith Street", "southbound, round the junction, passes the counter",
       rbind(via("road", "brough", "picardy", "bend", "join"), via("lane", "fork", "count", "street"))),
  list("4  Leith Street \u2192 Broughton Street", "northbound on the road, misses (most)", northbound("brough")),
  list("5  Leith Street \u2192 York Place", "northbound on the road, misses (very few)", northbound("yorkroad")),
  list("6a  Leith Street \u2192 Leith Walk", "northbound up the lane, passes the counter", via("lane", "street", "count", "fork", "walk")),
  list("6b  Leith Street \u2192 Leith Walk", "clockwise round the junction on the road, misses",
       via("road", "street", "rightfork", "picardy", "north1", "north2")),
  list("7  York Place \u2192 Broughton Street", "on the road, misses", via("road", "yorkroad", "top", "brough")),
  list("8a  York Place \u2192 Leith Walk", "along the lane, misses", via("lane", "yorkw", "middle", "east", "fork", "walk")),
  list("8b  York Place \u2192 Leith Walk", "on the road, misses", via("road", "yorkroad", "picardy", "north1", "north2")))


