# One table of every collision site (junctions and stretches of street), with the raw DfT
# cost and the adjusted value used to rank danger. Used by the cost of collisions pages. @edtiss
collision_places <- function(dir = "projects/junction-costs/data") {
  j <- utils::read.csv(file.path(dir, "junction_costs.csv"))
  s <- utils::read.csv(file.path(dir, "segment_costs.csv"))
  short <- function(x) {
    x <- vapply(strsplit(x, " / "), function(p) paste(utils::head(p, 2), collapse = " / "), "")
    for (r in list(c("Street", "St"), c("Road", "Rd"), c("George IV Bridge", "George IV Br"), c("Duddingston Park South", "Duddingston Pk S")))
      x <- gsub(r[1], r[2], x, fixed = TRUE)
    x
  }
  pick <- function(d, name, type) data.frame(
    type = type, name = name, collisions = d$collisions, serious = d$fatal + d$serious, fatal = d$fatal,
    cost_raw = d$value_raw_gbp, adjusted = d$value_ksi_basis_gbp,
    pedestrian_hit = d$pedestrian_hit, cyclist_hit = d$cyclist_hit, lat = d$lat, lon = d$lon)
  p <- rbind(pick(j, j$junction, "Junction"), pick(s, s$street, "Street"))
  p$short <- ifelse(p$type == "Junction", short(p$name), paste(short(p$name), "(stretch)"))
  p
}
