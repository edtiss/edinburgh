library(leaflet)
library(tidyverse)
library(scales)
library(htmltools)
library(ggsci)
library(lubridate)
library(sf)
library(readxl)

# Show colour palette
show_col(pal_jco("default")(10))

# =============================================================================
# Read in data
# =============================================================================

data_24 <- read_csv("data_24.csv")
data_25 <- read_csv("data_25.csv")

requests_24 <- read_csv("requests_24.csv")
requests_25 <- read_csv("requests_25.csv") %>%
  select(1:4)

postcode <- read_csv("ukpostcodes.csv")

# --- 2026 arrives differently to previous years: one workbook with two
# sheets, hangar locations given as Easting/Northing (BNG, EPSG:27700)
# rather than Lat/Long, and no Street name on either sheet. Handled below.

hangars_26_raw  <- read_excel("both.xlsx", sheet = "Existing hangars")
requests_26_raw <- read_excel("both.xlsx", sheet = "Requests")

# The workbook's last "hangar" row is actually a column-totals row (no
# Hangar ID or coordinates, Number of users/Size of waitlist are just the
# sums of everything above). Drop it, or it corrupts the spatial join and
# inflates every downstream total.
hangars_26_raw <- hangars_26_raw %>%
  filter(!is.na(`Hangar ID`), !is.na(Easting), !is.na(Northing))

# Three postcodes in the Requests sheet are truncated (e.g. "EH6 8") and
# won't match a real postcode -- drop them rather than let them silently
# fail the later postcode join.
requests_26_raw <- requests_26_raw %>%
  mutate(Postcode = str_squish(str_to_upper(Postcode))) %>%
  filter(str_detect(Postcode, "^[A-Z]{1,2}[0-9][A-Z0-9]?\\s?[0-9][A-Z]{2}$"))

# Convert Easting/Northing (EPSG:27700) to Longitude/Latitude (EPSG:4326)
# so 2026 hangars sit in the same coordinate system as 2024/2025.
hangars_26_sf <- hangars_26_raw %>%
  st_as_sf(coords = c("Easting", "Northing"), crs = 27700) %>%
  st_transform(4326)

data_26 <- hangars_26_raw %>%
  mutate(
    Longitude     = st_coordinates(hangars_26_sf)[, 1],
    Latitude      = st_coordinates(hangars_26_sf)[, 2],
    spaces_filled = `Number of users`,
    waiting_list  = `Size of waitlist`,
    total_demand  = spaces_filled + waiting_list,
    Street        = `Hangar ID`  # no street name supplied for 2026 -- ID is the closest label we have
  ) %>%
  select(Longitude, Latitude, Street, spaces_filled, waiting_list, total_demand)

# 2026 requests give only a Postcode + a raw count -- no "weighted" figure
# the way 2024/2025 do. weighted_26 falls back to the raw count (i.e.
# unweighted). This turned out NOT to be cosmetic: 2024/2025's "weighted"
# is your own weighting (not the council's, and not verified against a
# plain count) -- plotting it next to 2026's unweighted figure with the
# same radius formula made 2025 render as enormous gold circles and 2026
# as barely-there dots, a unit mismatch rather than a real collapse in
# demand. Every request-circle radius on the maps below now uses the raw
# Requests_XX count instead of weighted_XX for exactly this reason --
# weighted_XX is still computed and still summed into
# citywide_summary_long for reference, just no longer driving anything
# visual. If the original weighting formula gets applied to 2026's raw
# counts too, the request circles could go back to being weighted
# without reintroducing this mismatch.
requests_26 <- requests_26_raw %>%
  rename(postcode = Postcode, Requests = `Number of requests`) %>%
  mutate(weighted = Requests)


# =============================================================================
# Combine three years of hangar demand data
# =============================================================================
# 2024/2025 already share the same Lat/Long source, so they match on exact
# coordinate equality (as before). 2026's coordinates come from a fresh
# Easting/Northing -> Lat/Long conversion and will NOT exactly equal
# 2024/2025's values for the same physical hangar, even though it's the
# same spot on the ground. Joining across all three years therefore uses a
# coordinate rounded to 5 decimal places (~1m) as the matching key, while
# the actual plotted Longitude/Latitude keeps full precision, preferring
# the most recent year available for a given hangar.

data_25 <- data_25 %>%
  group_by(Latitude, Longitude, Street) %>%
  summarise(
    n_hangars     = n(),  # how many physical hangar units (each holding 6 bikes) this row represents, not just "1 location"
    spaces_filled = sum(spaces_filled, na.rm = TRUE),
    waiting_list  = sum(waiting_list, na.rm = TRUE),
    total_demand  = sum(total_demand, na.rm = TRUE),
    .groups = "drop"
  )

data_24 <- data_24 %>%
  group_by(Latitude, Longitude) %>%
  summarise(
    n_hangars     = n(),  # this grouping has always merged co-located hangars into one row -- now actually counted, not just summed away
    spaces_filled = sum(spaces_filled, na.rm = TRUE),
    waiting_list  = sum(waiting_list, na.rm = TRUE),
    total_demand  = sum(total_demand, na.rm = TRUE),
    .groups = "drop"
  )

# A single location can hold more than one physically distinct hangar --
# confirmed to happen (the 2025 write-up noted "100 people... in 2
# hangars" at one street, and the 2026 workbook has 90 such co-located
# pairs -- verified directly against the raw file: 277 hangar units sit
# across 187 distinct coordinates, 97 solo and 90 in pairs). Joining on
# coordinates alone would pair EVERY hangar at that spot in one year with
# EVERY hangar at that spot in another -- a many-to-many "fan-out" that
# silently duplicates and misattributes figures (and, further down,
# breaks the symmetry the proximity adjustment relies on). Ranking
# hangars at the same coordinate by waiting-list size within each year,
# and joining on that rank as well as location, gives each "slot" a
# stable, single partner across years instead of a cross-product of
# partners. It isn't a true identity match (there's no hangar ID linking
# years for 2024/2025), but it's a deterministic, defensible stand-in
# given what the source data offers.
data_26 <- data_26 %>%
  group_by(Latitude, Longitude) %>%
  summarise(
    Street        = paste(unique(Street), collapse = " + "),
    n_hangars     = n(),  # physical hangar units merged into this location -- 187 LOCATIONS is not the same as 277 HANGARS
    spaces_filled = sum(spaces_filled, na.rm = TRUE),
    waiting_list  = sum(waiting_list, na.rm = TRUE),
    total_demand  = sum(total_demand, na.rm = TRUE),
    .groups = "drop"
  )

rank_within_location <- function(df) {
  df %>%
    mutate(lon_key = round(Longitude, 5), lat_key = round(Latitude, 5)) %>%
    group_by(lon_key, lat_key) %>%
    arrange(desc(waiting_list), .by_group = TRUE) %>%
    mutate(instance = row_number()) %>%
    ungroup()
}

data_24 <- rank_within_location(data_24)
data_25 <- rank_within_location(data_25)
data_26 <- rank_within_location(data_26)

d24 <- data_24 %>%
  transmute(
    lon_key, lat_key, instance,
    Longitude_24 = Longitude, Latitude_24 = Latitude,
    n_hangars_24 = n_hangars,
    spaces_filled_24 = spaces_filled, waiting_list_24 = waiting_list, total_demand_24 = total_demand
  )

d25 <- data_25 %>%
  transmute(
    lon_key, lat_key, instance,
    Longitude_25 = Longitude, Latitude_25 = Latitude, Street_25 = Street,
    n_hangars_25 = n_hangars,
    spaces_filled_25 = spaces_filled, waiting_list_25 = waiting_list, total_demand_25 = total_demand
  )

d26 <- data_26 %>%
  transmute(
    lon_key, lat_key, instance,
    Longitude_26 = Longitude, Latitude_26 = Latitude, Street_26 = Street,
    n_hangars_26 = n_hangars,
    spaces_filled_26 = spaces_filled, waiting_list_26 = waiting_list, total_demand_26 = total_demand
  )

combined_data <- d24 %>%
  full_join(d25, by = c("lon_key", "lat_key", "instance")) %>%
  full_join(d26, by = c("lon_key", "lat_key", "instance")) %>%
  mutate(
    Longitude = coalesce(Longitude_26, Longitude_25, Longitude_24),
    Latitude  = coalesce(Latitude_26, Latitude_25, Latitude_24),
    # Street_26 holds the Hangar ID (2026 has no real street name of its
    # own). When a hangar also has a real name from Street_25, show both
    # rather than letting the ID disappear once matched -- "West
    # Montgomery Street (CHP-4184)" -- so it's still traceable back to
    # the source row. Falls back to whichever one is actually available.
    Street = case_when(
      !is.na(Street_25) & !is.na(Street_26) ~ paste0(Street_25, " (", Street_26, ")"),
      !is.na(Street_25) ~ Street_25,
      TRUE ~ Street_26
    ),
    demand_ratio = total_demand_25 / spaces_filled_25
  ) %>%
  select(-lon_key, -lat_key, -instance, -Longitude_24, -Latitude_24, -Longitude_25, -Latitude_25,
         -Longitude_26, -Latitude_26, -Street_25, -Street_26) %>%
  relocate(Longitude, Latitude, Street)


# --- proximity adjustment ---------------------------------------------------
# Assumption, not derived: total_demand = spaces_filled + waiting_list, and
# only people still on the waiting list can plausibly be double-counted
# across nearby hangars (someone who already has spaces_filled a spot
# isn't also queueing elsewhere for it). For any pair of hangars, the
# largest number of people who could possibly be on both lists is capped
# at the SMALLER of the two waiting lists -- a 100-person list next to a
# 50-person list can share at most 50 people, regardless of how large the
# bigger list is. How much of that theoretical maximum we assume is REAL
# depends on distance:
#   <= 25m  -> 100% assumed shared (essentially the same catchment)
#   <= 100m -> 75% assumed shared
#   <= 200m -> 25% assumed shared
#   > 200m  -> 0% (no adjustment)
#
# Rather than subtracting the full assumed-shared amount from BOTH
# hangars in a pair (which would double-remove the same people and
# understate the true combined total), each hangar keeps its own
# non-shared people in full, plus an even HALF of any shared pool it's
# part of -- so the two adjusted figures, added back together, reproduce
# the assumed true number of unique people across the pair.
#
# The same distance matrix covers all three years -- a hangar's location
# is treated as fixed over time, so one set of pairwise distances serves
# the 2024, 2025, and 2026 adjustments alike.

combined_data <- combined_data %>% mutate(hangar_id = row_number())

hangar_pts <- combined_data %>%
  filter(!is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_transform(27700)

dist_m <- st_distance(hangar_pts) %>% units::drop_units()
diag(dist_m) <- Inf

overlap_rate_mat <- matrix(0, nrow(dist_m), ncol(dist_m))
overlap_rate_mat[dist_m <= 200] <- 0.25
overlap_rate_mat[dist_m <= 100] <- 0.75
overlap_rate_mat[dist_m <= 25]  <- 1.00

adjust_for_overlap <- function(wl, overlap_rate_mat) {
  wl <- coalesce(wl, 0)
  min_mat      <- outer(wl, wl, pmin)          # max possible shared people, each pair
  shared_mat   <- overlap_rate_mat * min_mat   # assumed-real shared people, each pair
  shared_total <- pmin(rowSums(shared_mat), wl)  # total shared pool this hangar sits in, capped at its own list --
  # a hangar with several overlapping neighbours can otherwise sum to
  # MORE shared people than it actually has, and the old final pmin()
  # then quietly rounded that back down to a ZERO visible adjustment
  # instead of a bounded one
  unique_only  <- pmax(wl - shared_total, 0)   # this hangar's own people, once shared pools removed
  half_shared  <- 0.5 * shared_total           # this hangar's even split of those shared pools
  pmin(unique_only + half_shared, wl)          # safety cap -- never show more than the raw figure
}

hangar_pts <- hangar_pts %>%
  mutate(
    waiting_list_24_adj = adjust_for_overlap(waiting_list_24, overlap_rate_mat),
    waiting_list_25_adj = adjust_for_overlap(waiting_list_25, overlap_rate_mat),
    waiting_list_26_adj = adjust_for_overlap(waiting_list_26, overlap_rate_mat)
  )

adj_lookup <- hangar_pts %>%
  st_drop_geometry() %>%
  select(hangar_id, waiting_list_24_adj, waiting_list_25_adj, waiting_list_26_adj)

combined_data <- combined_data %>%
  left_join(adj_lookup, by = "hangar_id") %>%
  mutate(
    waiting_list_24_adj = coalesce(waiting_list_24_adj, waiting_list_24, 0),
    waiting_list_25_adj = coalesce(waiting_list_25_adj, waiting_list_25, 0),
    waiting_list_26_adj = coalesce(waiting_list_26_adj, waiting_list_26, 0),
    total_demand_24_adj = coalesce(spaces_filled_24, 0) + waiting_list_24_adj,
    total_demand_25_adj = coalesce(spaces_filled_25, 0) + waiting_list_25_adj,
    total_demand_26_adj = coalesce(spaces_filled_26, 0) + waiting_list_26_adj
  )

# =============================================================================
# Combine three years of request data
# =============================================================================

requests_25 <- requests_25 %>%
  mutate(postcode = str_squish(str_to_upper(postcode))) %>%
  group_by(postcode) %>%
  summarise(Requests = sum(Requests), weighted = sum(weighted), Street = first(Street), .groups = "drop")

requests_24 <- requests_24 %>%
  mutate(postcode = str_squish(str_to_upper(postcode))) %>%
  group_by(postcode) %>%
  summarise(Requests = sum(Requests), weighted = sum(weighted), Street = first(Street), .groups = "drop")

requests_26 <- requests_26 %>%
  group_by(postcode) %>%
  summarise(Requests = sum(Requests), weighted = sum(weighted), .groups = "drop")

r24 <- requests_24 %>% rename(Requests_24 = Requests, weighted_24 = weighted)
r25 <- requests_25 %>% rename(Requests_25 = Requests, weighted_25 = weighted)
r26 <- requests_26 %>% rename(Requests_26 = Requests, weighted_26 = weighted)  # no Street column -- 2026 has none

combined_requests <- r24 %>%
  full_join(r25, by = c("postcode", "Street")) %>%
  full_join(r26, by = "postcode") %>%
  mutate(
    across(c(Requests_24, weighted_24, Requests_25, weighted_25, Requests_26, weighted_26), ~replace_na(.x, 0)),
    Street = coalesce(Street, postcode)  # postcodes only appearing in 2026 get no real street name -- fall back to showing the postcode
  )

sum(combined_requests$Requests_26)
sum(combined_requests$Requests_25)
sum(combined_requests$Requests_24)

# add postcode data to the requests
combined_requests <- combined_requests %>%
  left_join(postcode)


# =============================================================================
# leaflet - quick single-view snapshot (superseded by the full ward map
# below, kept here as a fast sanity check -- always shows the latest year)
# =============================================================================

leaflet() %>%
  addProviderTiles(providers$CyclOSM, options = providerTileOptions(opacity = 0.3)) %>%
  addCircles(data = combined_data, radius = ~total_demand_26 * (50 / 12), opacity = 0, fillOpacity = 0.6, fillColor = "#A73030FF",
             popup = ~paste(total_demand_26, 'total demand (', spaces_filled_26, 'spots taken +', waiting_list_26, 'on the waiting list)')) %>%
  addCircles(data = combined_data, radius = ~spaces_filled_26 * (50 / 12), opacity = 0, fillOpacity = 1, fillColor = "#003C67FF", label = ~paste(spaces_filled_26, 'spots taken,', waiting_list_26, 'on the waiting list')) %>%
  addCircles(data = combined_requests, radius = ~Requests_26 * (50 / 8), opacity = 0.9, color = "#8F7700FF", weight = 1.5, dashArray = "4,4", fillOpacity = 0.5, fillColor = "#EFC000FF") %>%
  addCircles(data = combined_requests, radius = 25, opacity = 0, fillOpacity = 0, fillColor = "#EFC000FF", label = ~paste('Requests from', Requests_26, 'cyclists')) %>%
  addLegend(title = "Map by @edtiss using data from Edinburgh City Council (2026)",
            position = "topright",
            colors = c("#A73030FF", "#EFC000FF", "#003C67FF"),
            labels = c("Total demand", "Requests for a new hangar", "Spots taken"), opacity = 1
  )


# =============================================================================
# summary
# =============================================================================

# Create a tidy summary
citywide_summary_long <- tibble(
  Metric = c("Spaces Filled", "Waiting List", "Waiting List (Adjusted)",
             "Total Demand", "Total Demand (Adjusted)",
             "Weighted Requests", "Raw Requests"),
  `2024` = c(
    sum(combined_data$spaces_filled_24, na.rm = TRUE),
    sum(combined_data$waiting_list_24, na.rm = TRUE),
    sum(combined_data$waiting_list_24_adj, na.rm = TRUE),
    sum(combined_data$total_demand_24, na.rm = TRUE),
    sum(combined_data$total_demand_24_adj, na.rm = TRUE),
    sum(combined_requests$weighted_24, na.rm = TRUE),
    sum(combined_requests$Requests_24, na.rm = TRUE)
  ),
  `2025` = c(
    sum(combined_data$spaces_filled_25, na.rm = TRUE),
    sum(combined_data$waiting_list_25, na.rm = TRUE),
    sum(combined_data$waiting_list_25_adj, na.rm = TRUE),
    sum(combined_data$total_demand_25, na.rm = TRUE),
    sum(combined_data$total_demand_25_adj, na.rm = TRUE),
    sum(combined_requests$weighted_25, na.rm = TRUE),
    sum(combined_requests$Requests_25, na.rm = TRUE)
  ),
  `2026` = c(
    sum(combined_data$spaces_filled_26, na.rm = TRUE),
    sum(combined_data$waiting_list_26, na.rm = TRUE),
    sum(combined_data$waiting_list_26_adj, na.rm = TRUE),
    sum(combined_data$total_demand_26, na.rm = TRUE),
    sum(combined_data$total_demand_26_adj, na.rm = TRUE),
    sum(combined_requests$weighted_26, na.rm = TRUE),
    sum(combined_requests$Requests_26, na.rm = TRUE)
  )
) %>%
  mutate(
    `Change (26 v 25)`   = `2026` - `2025`,
    `% Change (26 v 25)` = round((`Change (26 v 25)` / `2025`) * 100, 1),
    `Change (26 v 24)`   = `2026` - `2024`,
    `% Change (26 v 24)` = round((`Change (26 v 24)` / `2024`) * 100, 1)
  )



# summary graph

summary_year <- read_csv("summary_year.csv")  # Adjust the file path if needed

# Convert date column to Date type if it's not already
summary_year <- summary_year %>%
  mutate(date = as.Date(Date, "%d/%m/%Y")) %>%
  rename("Spaces filled" = `Spaces Filled`, "People on waiting list for a hangar" = "Demand") %>%
  # Defensive: if either of these came in as text (e.g. "1,200" with a
  # thousands separator, which read_csv won't auto-convert), a later
  # bind_rows() with the purely-numeric current-year row below would
  # coerce the WHOLE combined column to character -- silently breaking
  # every historical point on the chart, not just the new one. parsing
  # explicitly here prevents that regardless of which type it arrived as.
  mutate(
    `Spaces filled` = readr::parse_number(as.character(`Spaces filled`)),
    `People on waiting list for a hangar` = readr::parse_number(as.character(`People on waiting list for a hangar`))
  )

# Diagnostic -- confirms at a glance whether history actually came through,
# rather than silently plotting just the appended current-year point.
cat("summary_year.csv:", nrow(summary_year), "existing rows, dates",
    format(min(summary_year$date, na.rm = TRUE)), "to",
    format(max(summary_year$date, na.rm = TRUE)), "\n")

summary_year <- summary_year %>%
  select(date, `Spaces filled`, `People on waiting list for a hangar`)

# summary_year.csv is a manually-maintained log and may not have a 2026 row
# yet -- add this run's citywide totals as the latest point so the
# provision-vs-demand gap actually extends to today's data rather than
# stopping at whatever was last logged.
current_year_point <- tibble(
  date = Sys.Date(),
  `Spaces filled` = sum(combined_data$spaces_filled_26, na.rm = TRUE),
  # summary_year.csv's "Demand" column (renamed above) is TOTAL demand -- spaces filled
  # plus the waiting list (its 2024 and 2025 values match total_demand_24/25) -- so the
  # new point must be total demand too, not the waiting list alone.
  `People on waiting list for a hangar` = sum(combined_data$total_demand_26, na.rm = TRUE)
)

# Adjusted demand and requests never had historical columns in
# summary_year.csv to begin with -- rather than showing those two lines
# as a single 2026 dot, build an actual 3-point trend from the
# adjusted-waiting-list and requests figures already computed above for
# all three years (waiting_list_XX_adj, Requests_XX). Dates are
# approximate (matching the ~September FOI snapshots referenced
# elsewhere in this script) since we don't have exact pull dates for
# 2024/2025. Kept as separate rows from the points above, so they don't
# touch the Spaces-filled/raw-waiting-list lines' own dates or values.
internal_points <- tibble(
  date = c(as.Date("2024-09-01"), as.Date("2025-09-01"), Sys.Date()),
  `People on waiting list for a hangar (adjusted)` = c(
    sum(combined_data$waiting_list_24_adj, na.rm = TRUE),
    sum(combined_data$waiting_list_25_adj, na.rm = TRUE),
    sum(combined_data$waiting_list_26_adj, na.rm = TRUE)
  ),
  `People who have requested a hangar` = c(
    sum(combined_requests$Requests_24, na.rm = TRUE),
    sum(combined_requests$Requests_25, na.rm = TRUE),
    sum(combined_requests$Requests_26, na.rm = TRUE)
  )
)

# Pivot data to long format for plotting
summary_long <- summary_year %>%
  bind_rows(current_year_point) %>%
  bind_rows(internal_points) %>%
  pivot_longer(
    cols = c(`People on waiting list for a hangar`,
             `People on waiting list for a hangar (adjusted)`,
             `Spaces filled`,
             `People who have requested a hangar`),
    names_to = "Metric", values_to = "Value"
  )

ggplot(summary_long, aes(x = date, y = Value, color = Metric, group = Metric)) +
  scale_y_continuous(labels = comma) +
  scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
  geom_line(linewidth = 1) +
  geom_point(size = 1.5) +
  scale_color_jco() +
  labs(title = "Demand and Spaces Filled Over Time",
       x = "Date",
       y = "Value",
       color = "Metric") +
  theme_classic() +
  theme(legend.position = "top", legend.title = element_blank()) +
  theme(axis.title.x = element_blank(), axis.title.y = element_blank()) +
  ggtitle("Demand and supply of cycle hangars, Edinburgh", subtitle = "Source: City of Edinburgh Council. Chart: @edtiss")



# Prepare ward boundaries
wards <- st_read("Edinburgh_Ward_Boundaries.shp") %>%
  st_transform(crs = 4326)

# Prepare spatial points for demand/provision (one row per hangar location,
# covering all three years at once)
points_sf <- combined_data %>%
  filter(!is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326)

# Prepare spatial points for requests
points_sf_requests <- combined_requests %>%
  filter(!is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

# Spatial joins to assign ward names
joined <- st_join(points_sf, wards, join = st_within)
joined_requests <- st_join(points_sf_requests, wards, join = st_within)

# --- Change layers: 2026 vs 2025, and 2026 vs 2024 --------------------------

change_data_26_25 <- combined_data %>%
  mutate(across(c(total_demand_25, total_demand_26, total_demand_25_adj, total_demand_26_adj), ~coalesce(.x, 0))) %>%
  mutate(
    change_demand     = total_demand_26 - total_demand_25,
    change_demand_adj = total_demand_26_adj - total_demand_25_adj
  ) %>%
  filter(change_demand > 0, !is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_join(wards, join = st_within)

change_data_26_24 <- combined_data %>%
  mutate(across(c(total_demand_24, total_demand_26, total_demand_24_adj, total_demand_26_adj), ~coalesce(.x, 0))) %>%
  mutate(
    change_demand     = total_demand_26 - total_demand_24,
    change_demand_adj = total_demand_26_adj - total_demand_24_adj
  ) %>%
  filter(change_demand > 0, !is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_join(wards, join = st_within)

change_requests_26_25 <- combined_requests %>%
  mutate(across(c(weighted_25, weighted_26, Requests_25, Requests_26), ~coalesce(.x, 0))) %>%
  mutate(
    change_weighted = weighted_26 - weighted_25,
    change_raw      = Requests_26 - Requests_25
  ) %>%
  filter(change_weighted > 0, !is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_join(wards, join = st_within)

change_requests_26_24 <- combined_requests %>%
  mutate(across(c(weighted_24, weighted_26, Requests_24, Requests_26), ~coalesce(.x, 0))) %>%
  mutate(
    change_weighted = weighted_26 - weighted_24,
    change_raw      = Requests_26 - Requests_24
  ) %>%
  filter(change_weighted > 0, !is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_join(wards, join = st_within)

# Build the map -- five mutually exclusive views. baseGroups (rather than
# overlayGroups) makes the layer control behave like radio buttons: only
# one of 2024 / 2025 / 2026 / Change (26 v 25) / Change (26 v 24) is ever
# shown at once, and Leaflet defaults to showing the first one listed.
leaflet() %>%
  addProviderTiles(providers$CyclOSM, options = providerTileOptions(opacity = 0.3)) %>%
  
  # Ward boundaries
  addPolylines(data = wards,
               color = "#444444",
               weight = 1.5,
               opacity = 0.8,
               label = ~Ward_Name) %>%
  
  # --- 2024 Layer ---
  addCircles(data = joined,
             radius = ~total_demand_24 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               total_demand_24, "total demand (", spaces_filled_24, "spots taken + ",
               waiting_list_24, "on the waiting list)"
             ),
             group = "2024") %>%
  addCircles(data = joined,
             radius = ~spaces_filled_24 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               spaces_filled_24, "spots taken<br/>",
               waiting_list_24, "on the waiting list"
             ),
             group = "2024") %>%
  addCircles(data = joined_requests,
             radius = ~Requests_24 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               Requests_24, "cyclists have requested a hangar"
             ),
             group = "2024") %>%
  
  # --- 2025 Layer ---
  addCircles(data = joined,
             radius = ~total_demand_25 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               total_demand_25, "total demand (", spaces_filled_25, "spots taken + ",
               waiting_list_25, "on the waiting list)"
             ),
             group = "2025") %>%
  addCircles(data = joined,
             radius = ~spaces_filled_25 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               spaces_filled_25, "spots taken<br/>",
               waiting_list_25, "on the waiting list"
             ),
             group = "2025") %>%
  addCircles(data = joined_requests,
             radius = ~Requests_25 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               Requests_25, "cyclists have requested a hangar"
             ),
             group = "2025") %>%
  
  # --- 2026 Layer ---
  addCircles(data = joined,
             radius = ~total_demand_26 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               total_demand_26, "total demand (", spaces_filled_26, "spots taken + ",
               waiting_list_26, "on the waiting list)"
             ),
             group = "2026") %>%
  addCircles(data = joined,
             radius = ~spaces_filled_26 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               spaces_filled_26, "spots taken<br/>",
               waiting_list_26, "on the waiting list"
             ),
             group = "2026") %>%
  addCircles(data = joined_requests,
             radius = ~Requests_26 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               postcode, "<br/>",
               Requests_26, "cyclists have requested a hangar"
             ),
             group = "2026") %>%
  
  # --- Change: 2026 vs 2025 ---
  addCircles(data = change_data_26_25,
             radius = ~change_demand * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               "New demand for a spot in a hangar:", change_demand, "(raw),",
               round(change_demand_adj, 1), "(adjusted)"
             ),
             group = "Change (26 v 25)") %>%
  addCircles(data = change_requests_26_25,
             radius = ~change_raw * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               "New requests for a hangar:", change_raw
             ),
             group = "Change (26 v 25)") %>%
  
  # --- Change: 2026 vs 2024 ---
  addCircles(data = change_data_26_24,
             radius = ~change_demand * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               "New demand for a spot in a hangar:", change_demand, "(raw),",
               round(change_demand_adj, 1), "(adjusted)"
             ),
             group = "Change (26 v 24)") %>%
  addCircles(data = change_requests_26_24,
             radius = ~change_raw * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Ward_Name, "</strong><br/>",
               Street, "<br/>",
               "New requests for a hangar:", change_raw
             ),
             group = "Change (26 v 24)") %>%
  
  # --- Exclusive layer control ---
  # baseGroups gives the radio-button UI, but Leaflet still shows every
  # group's layers on load unless told otherwise -- hideGroup sets 2026 as
  # the actual default view, not just the top item in the list.
  addLayersControl(
    baseGroups = c("2026", "2025", "2024", "Change (26 v 25)", "Change (26 v 24)"),
    options = layersControlOptions(collapsed = FALSE)
  ) %>%
  hideGroup(c("2024", "2025", "Change (26 v 25)", "Change (26 v 24)")) %>%
  
  # --- Legend ---
  addLegend(title = "Clickable map by @edtiss using data from Edinburgh City Council",
            position = "topright",
            colors = c("#A73030FF", "#EFC000FF", "#003C67FF", "#8F7700FF"),
            labels = c("Total demand", "Requests (dashed outline)", "Spots taken", "Increase between years"),
            opacity = 1)


# =============================================================================
# requests within 50m of an existing hangar -- table-only adjustment
# =============================================================================
# Assumption, not derived: someone requesting a NEW hangar right next to
# one that already exists is quite plausibly already on THAT hangar's
# waiting list -- their "request" may not be genuinely unmet demand for
# a new location, just the same person showing up in two different
# columns of the same problem. This ONLY affects the ward table below --
# every map keeps showing every raw reported request exactly as given,
# since silently dropping individual circles would misrepresent what
# people actually submitted. "Existing hangar" means one present in the
# 2026 data specifically (matching the table's own snapshot year).

existing_hangar_pts_26 <- combined_data %>%
  filter(!is.na(spaces_filled_26), !is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_transform(27700)

request_pts_26 <- combined_requests %>%
  filter(!is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_transform(27700)

near_existing <- st_is_within_distance(request_pts_26, existing_hangar_pts_26, dist = 50)

requests_near_lookup <- request_pts_26 %>%
  st_drop_geometry() %>%
  mutate(near_existing_hangar = lengths(near_existing) > 0) %>%
  select(postcode, near_existing_hangar)

cat("Requests within 50m of an existing 2026 hangar (excluded from the table only):",
    sum(combined_requests$Requests_26[combined_requests$postcode %in% requests_near_lookup$postcode[requests_near_lookup$near_existing_hangar]], na.rm = TRUE),
    "of", sum(combined_requests$Requests_26, na.rm = TRUE), "total 2026 requests\n")

combined_requests <- combined_requests %>%
  left_join(requests_near_lookup, by = "postcode") %>%
  mutate(
    near_existing_hangar  = coalesce(near_existing_hangar, FALSE),
    Requests_26_for_table = if_else(near_existing_hangar, 0, Requests_26)
  )


# =============================================================================
# summary by ward (current year = 2026)
# =============================================================================

joined_df <- st_drop_geometry(joined)
# joined_requests was built earlier in the script, from combined_requests
# as it stood BEFORE the 50m adjustment above -- join the flag on by
# postcode now rather than assuming it carried through automatically.
joined_requests_df <- st_drop_geometry(joined_requests) %>%
  left_join(requests_near_lookup, by = "postcode") %>%
  mutate(
    near_existing_hangar  = coalesce(near_existing_hangar, FALSE),
    Requests_26_for_table = if_else(near_existing_hangar, 0, Requests_26)
  )

# Summarise demand and provision by ward
ward_summary <- joined_df %>%
  group_by(Ward_Name) %>%
  summarise(
    demand_24     = sum(total_demand_24, na.rm = TRUE),
    demand_25     = sum(total_demand_25, na.rm = TRUE),
    demand_26     = sum(total_demand_26, na.rm = TRUE),
    demand_26_adj = sum(total_demand_26_adj, na.rm = TRUE),
    provision_24  = sum(spaces_filled_24, na.rm = TRUE),
    provision_25  = sum(spaces_filled_25, na.rm = TRUE),
    provision_26  = sum(spaces_filled_26, na.rm = TRUE),
    hangars_26    = sum(n_hangars_26, na.rm = TRUE),  # true physical hangar units in this ward's 2026 data, not merged-location rows
    n_locations   = n()
  )

# Summarise requests by ward -- both the raw figure (shown as-is) and the
# table-only version with near-existing-hangar requests excluded
ward_requests <- joined_requests_df %>%
  group_by(Ward_Name) %>%
  summarise(
    requests_26           = sum(Requests_26, na.rm = TRUE),
    requests_26_adj       = sum(Requests_26_for_table, na.rm = TRUE),
    weighted_requests_26  = sum(weighted_26, na.rm = TRUE),
    n_request_points      = n()
  )

# Combine summaries
ward_combined <- full_join(ward_summary, ward_requests, by = "Ward_Name") %>%
  mutate(across(where(is.numeric), ~replace_na(.x, 0))) %>%
  
  mutate(
    # Ratio 1: (Demand + Provision) / Provision
    pressure_ratio_26 = (demand_26 + provision_26) / provision_26,
    
    # Ratio 2: (Demand + Requests + Provision) / Provision
    total_pressure_ratio_26 = (demand_26 + requests_26 + provision_26) / provision_26,
    
    # Unmet demand: raw and adjusted for the proximity effect, kept side by side.
    # The adjusted version also drops requests within 50m of an existing
    # hangar (requests_26_adj) -- see the block above this section --
    # since those are assumed to already be captured in that hangar's own
    # waiting list, not separate unmet demand.
    unmet_demand_26     = demand_26 + requests_26 - provision_26,
    unmet_demand_26_adj = demand_26_adj + requests_26_adj - provision_26,
    
    # Hangars required and the pressure ratios use the ADJUSTED figure, not raw
    hangars = ceiling(unmet_demand_26_adj / 6)) %>%
  arrange(desc(total_pressure_ratio_26))

sum(ward_combined$requests_26)


people <- read_csv("people.csv", skip = 10)

ward_summary_table <- ward_combined %>%
  select(
    Ward_Name,
    demand_26,
    demand_26_adj,
    requests_26,
    requests_26_adj,
    provision_26,
    hangars_26,
    unmet_demand_26,
    unmet_demand_26_adj,
    hangars
  ) %>%
  mutate(
    Ward_Name = str_replace_all(Ward_Name, "\\s*/\\s*", "/"),  # removes spaces around slashes
    Ward_Name = if_else(Ward_Name == "DrumBrae/Gyle", "Drumbrae/Gyle", Ward_Name),
    demand_26_adj = round(demand_26_adj, 1),
    unmet_demand_26_adj = round(unmet_demand_26_adj, 1)
  ) %>%
  
  
  arrange(desc(unmet_demand_26)) %>%
  rename(
    `Ward` = Ward_Name,
    `Demand for current hangars` = demand_26,
    `Demand for current hangars (adjusted)` = demand_26_adj,
    `Requests for hangars` = requests_26,
    `Requests for hangars (adjusted)` = requests_26_adj,
    `Provision (spaces)` = provision_26,
    `Number of hangars` = hangars_26,
    `Unmet demand` = unmet_demand_26,
    `Unmet demand (adjusted)` = unmet_demand_26_adj,
    `Additional hangars required` = hangars
  ) %>%
  left_join(people, by = c("Ward" = "Type of accomodation")) %>%
  rename(`People living in flats` = `Flat, maisonette or apartment: Total`) %>%
  # ratio and proportion below use the ADJUSTED demand AND adjusted
  # requests (i.e. requests within 50m of an existing hangar excluded,
  # per your steer -- assumed already on that hangar's waiting list)
  mutate(`Unmet demand (ratio)` = round((`Demand for current hangars (adjusted)` + `Requests for hangars (adjusted)`) / `Provision (spaces)`, 1),
         `Demand as proportion of people living in flats` = round((`Demand for current hangars (adjusted)` + `Requests for hangars (adjusted)`) / `People living in flats` * 100, 1)) %>%
  # grouped so related figures sit next to each other: demand, then supply,
  # then the unmet-demand cluster (raw/adjusted/ratio) with the hangars that
  # follow from it, then the flats denominator with its own proportion
  select(Ward,
         `Demand for current hangars`, `Demand for current hangars (adjusted)`,
         `Requests for hangars`, `Requests for hangars (adjusted)`,
         `Provision (spaces)`, `Number of hangars`,
         `Unmet demand`, `Unmet demand (adjusted)`, `Unmet demand (ratio)`,
         `Additional hangars required`,
         `People living in flats`, `Demand as proportion of people living in flats`)

library(DT)

# Create the datatable
DT::datatable(
  ward_summary_table,
  caption = htmltools::tags$caption(
    style = 'caption-side: top; text-align: left; font-size: 18px; font-weight: bold; font-family: Arial;',
    "🚲 Edinburgh hangar demand and provision by ward (2026)"
  ),
  extensions = c('Buttons'),
  options = list(
    autoWidth = TRUE,
    paging = FALSE,       # ✅ disables pagination
    searching = FALSE,    # ✅ disables search box
    dom = 'Bfrtip',
    buttons = c('copy', 'csv', 'excel', 'pdf', 'print'),
    columnDefs = list(
      list(className = 'dt-center', targets = "_all"),
      list(width = '180px', targets = 0)
    )
  ),
  class = 'stripe hover row-border compact',
  rownames = FALSE
) %>%
  formatStyle(
    columns = names(ward_summary_table),
    fontFamily = 'Arial'
  ) %>%
  formatCurrency(
    columns = c(
      "Demand for current hangars",
      "Demand for current hangars (adjusted)",
      "Requests for hangars",
      "Requests for hangars (adjusted)",
      "Provision (spaces)",
      "Number of hangars",
      "Unmet demand",
      "Unmet demand (adjusted)",
      "Additional hangars required",
      "People living in flats"
    ),
    currency = "",
    interval = 3,
    mark = ",",
    digits = 0
  ) %>%
  htmlwidgets::prependContent(
    htmltools::tags$style(
      HTML("
        table.dataTable th,
        table.dataTable td,
        .dataTables_wrapper .dataTables_info,
        .dataTables_wrapper .dataTables_paginate,
        .dataTables_wrapper .dataTables_filter,
        .dataTables_wrapper .dataTables_length,
        .dt-button,
        .dataTables_wrapper .dataTables_processing {
          font-family: Arial !important;
        }
      ")
    )
  )


# =============================================================================
# Leith only -- exclusive year/change views, same as the citywide map
# =============================================================================

# --- Load and isolate Leith ward ---
leith_ward <- wards %>% filter(Ward_Name == "Leith")

# --- Filter and spatially join demand/provision data ---
leith_data <- combined_data %>%
  filter(!is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

# --- Filter and spatially join request data ---
leith_requests <- combined_requests %>%
  filter(!is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

# --- Change layers for Leith only ---
leith_change_data_26_25 <- combined_data %>%
  mutate(across(c(total_demand_25, total_demand_26, total_demand_25_adj, total_demand_26_adj), ~coalesce(.x, 0))) %>%
  mutate(
    change_demand     = total_demand_26 - total_demand_25,
    change_demand_adj = total_demand_26_adj - total_demand_25_adj
  ) %>%
  filter(change_demand > 0, !is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

leith_change_data_26_24 <- combined_data %>%
  mutate(across(c(total_demand_24, total_demand_26, total_demand_24_adj, total_demand_26_adj), ~coalesce(.x, 0))) %>%
  mutate(
    change_demand     = total_demand_26 - total_demand_24,
    change_demand_adj = total_demand_26_adj - total_demand_24_adj
  ) %>%
  filter(change_demand > 0, !is.na(Longitude), !is.na(Latitude)) %>%
  st_as_sf(coords = c("Longitude", "Latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

leith_change_requests_26_25 <- combined_requests %>%
  mutate(across(c(weighted_25, weighted_26, Requests_25, Requests_26), ~coalesce(.x, 0))) %>%
  mutate(
    change_weighted = weighted_26 - weighted_25,
    change_raw      = Requests_26 - Requests_25
  ) %>%
  filter(change_weighted > 0, !is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

leith_change_requests_26_24 <- combined_requests %>%
  mutate(across(c(weighted_24, weighted_26, Requests_24, Requests_26), ~coalesce(.x, 0))) %>%
  mutate(
    change_weighted = weighted_26 - weighted_24,
    change_raw      = Requests_26 - Requests_24
  ) %>%
  filter(change_weighted > 0, !is.na(longitude), !is.na(latitude)) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_join(leith_ward, join = st_within) %>%
  filter(Ward_Name == "Leith")

# --- Build the map ---
leaflet() %>%
  addProviderTiles(providers$CyclOSM, options = providerTileOptions(opacity = 0.3)) %>%
  addPolylines(data = leith_ward,
               color = "#444444",
               weight = 2,
               opacity = 0.9,
               label = ~Ward_Name) %>%
  
  # 2024 Layer
  addCircles(data = leith_data,
             radius = ~total_demand_24 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               total_demand_24, "total demand (", spaces_filled_24, "spots taken + ",
               waiting_list_24, "on the waiting list)"
             ),
             group = "2024") %>%
  addCircles(data = leith_data,
             radius = ~spaces_filled_24 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               spaces_filled_24, "spots taken<br/>",
               waiting_list_24, "on the waiting list"
             ),
             group = "2024") %>%
  addCircles(data = leith_requests,
             radius = ~Requests_24 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               Requests_24, "cyclists have requested a hangar"
             ),
             group = "2024") %>%
  
  # 2025 Layer
  addCircles(data = leith_data,
             radius = ~total_demand_25 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               total_demand_25, "total demand (", spaces_filled_25, "spots taken + ",
               waiting_list_25, "on the waiting list)"
             ),
             group = "2025") %>%
  addCircles(data = leith_data,
             radius = ~spaces_filled_25 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               spaces_filled_25, "spots taken<br/>",
               waiting_list_25, "on the waiting list"
             ),
             group = "2025") %>%
  addCircles(data = leith_requests,
             radius = ~Requests_25 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               Requests_25, "cyclists have requested a hangar"
             ),
             group = "2025") %>%
  
  # 2026 Layer
  addCircles(data = leith_data,
             radius = ~total_demand_26 * (50 / 12),
             opacity = 0,
             fillOpacity = 0.6,
             fillColor = "#A73030FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               total_demand_26, "total demand (", spaces_filled_26, "spots taken + ",
               waiting_list_26, "on the waiting list)"
             ),
             group = "2026") %>%
  addCircles(data = leith_data,
             radius = ~spaces_filled_26 * (50 / 12),
             opacity = 0,
             fillOpacity = 1,
             fillColor = "#003C67FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               spaces_filled_26, "spots taken<br/>",
               waiting_list_26, "on the waiting list"
             ),
             group = "2026") %>%
  addCircles(data = leith_requests,
             radius = ~Requests_26 * (50 / 8),
             opacity = 0.9,
             color = "#8F7700FF",
             weight = 1.5,
             dashArray = "4,4",
             fillOpacity = 0.5,
             fillColor = "#EFC000FF",
             popup = ~paste(
               "<strong>", postcode, "</strong><br/>",
               Requests_26, "cyclists have requested a hangar"
             ),
             group = "2026") %>%
  
  # Change: 2026 vs 2025
  addCircles(data = leith_change_data_26_25,
             radius = ~change_demand * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "New demand for a spot in a hangar:", change_demand, "(raw),",
               round(change_demand_adj, 1), "(adjusted)"
             ),
             group = "Change (26 v 25)") %>%
  addCircles(data = leith_change_requests_26_25,
             radius = ~change_raw * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "New requests for a hangar:", change_raw
             ),
             group = "Change (26 v 25)") %>%
  
  # Change: 2026 vs 2024
  addCircles(data = leith_change_data_26_24,
             radius = ~change_demand * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "New demand for a spot in a hangar:", change_demand, "(raw),",
               round(change_demand_adj, 1), "(adjusted)"
             ),
             group = "Change (26 v 24)") %>%
  addCircles(data = leith_change_requests_26_24,
             radius = ~change_raw * (50 / 6),
             opacity = 0,
             fillOpacity = 0.5,
             fillColor = "#8F7700FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "New requests for a hangar:", change_raw
             ),
             group = "Change (26 v 24)") %>%
  
  # Exclusive layer control -- 2026 is the default view, same as the citywide map
  addLayersControl(
    baseGroups = c("2026", "2025", "2024", "Change (26 v 25)", "Change (26 v 24)"),
    options = layersControlOptions(collapsed = FALSE)
  ) %>%
  hideGroup(c("2024", "2025", "Change (26 v 25)", "Change (26 v 24)")) %>%
  addLegend(title = "Clickable map by @edtiss using data from Edinburgh City Council (Leith ward only)",
            position = "topright",
            colors = c("#A73030FF", "#EFC000FF", "#003C67FF", "#8F7700FF"),
            labels = c("Total demand", "Requests (dashed outline)", "Spots taken", "Increase between years"),
            opacity = 1)


# =============================================================================
# duplication reduction diagnostic map (2026, the current year)
# =============================================================================
# Only hangars actually touched by the overlap adjustment are drawn -- if this
# map is mostly empty, that's a real, visible answer, not a hidden average.
# Outer grey circle = raw total_demand_26 (as if unadjusted).
# Inner red circle  = total_demand_26_adj.
# The visible grey RING is the reduction itself -- no ring, no effect there.

duplication_map_data <- combined_data %>%
  filter(!is.na(Longitude), !is.na(Latitude)) %>%
  mutate(
    duplicate_removed = total_demand_26 - total_demand_26_adj,
    pct_removed = round(100 * duplicate_removed / pmax(total_demand_26, 1), 1)
  ) %>%
  filter(duplicate_removed > 0.01)  # drop hangars with no meaningful adjustment

cat("Hangars shown on this map (touched by the adjustment):", nrow(duplication_map_data),
    "out of", nrow(combined_data), "total\n")
cat("Median % of demand removed, among those touched:", median(duplication_map_data$pct_removed), "\n")
cat("Max % of demand removed, any single hangar:", max(duplication_map_data$pct_removed), "\n")

leaflet(duplication_map_data) %>%
  addProviderTiles(providers$CyclOSM, options = providerTileOptions(opacity = 0.3)) %>%
  
  # Outer circle: RAW figure, as if no adjustment had been applied
  addCircles(radius = ~total_demand_26 * (50 / 12),
             opacity = 0, fillOpacity = 0.35, fillColor = "#868686FF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "Raw total demand:", total_demand_26, "<br/>",
               "Adjusted total demand:", round(total_demand_26_adj, 1), "<br/>",
               "Assumed duplicate people removed:", round(duplicate_removed, 1),
               paste0("(", pct_removed, "%)")
             )) %>%
  
  # Inner circle: ADJUSTED figure -- the grey ring left over IS the reduction
  addCircles(radius = ~total_demand_26_adj * (50 / 12),
             opacity = 0, fillOpacity = 0.85, fillColor = "#CD534CFF",
             popup = ~paste(
               "<strong>", Street, "</strong><br/>",
               "Raw total demand:", total_demand_26, "<br/>",
               "Adjusted total demand:", round(total_demand_26_adj, 1), "<br/>",
               "Assumed duplicate people removed:", round(duplicate_removed, 1),
               paste0("(", pct_removed, "%)")
             )) %>%
  
  addLegend(title = paste0(nrow(duplication_map_data), " of ", nrow(combined_data), " hangars affected"),
            position = "topright",
            colors = c("#868686FF", "#CD534CFF"),
            labels = c("Raw demand (unadjusted)", "Adjusted demand -- grey ring = assumed duplicate removed"),
            opacity = 1)


# =============================================================================
# true-scale catchment radii -- the ground-truth check for the adjustment
# =============================================================================
# This draws the 25m/100m/200m bands at their REAL geographic size, with NO
# scaling by demand at all -- purely a sanity check that the distance
# thresholds the adjustment actually uses look right on the ground (e.g.
# in Marchmont/Bruntsfield/Leith Walk). If these rings barely overlap
# anywhere, the earlier demand-scaled diagnostic map SHOULD be mostly
# empty too; if these rings clearly overlap somewhere that map shows no
# reduction, that's a real bug worth tracing hangar-by-hangar (see
# dist_m / overlap_rate_mat for that specific pair).

catchment_check_data <- combined_data %>%
  filter(!is.na(Longitude), !is.na(Latitude))

leaflet(catchment_check_data) %>%
  addProviderTiles(providers$CyclOSM, options = providerTileOptions(opacity = 0.3)) %>%
  # TRUE-SCALE 200m band -- literal metres, not scaled by demand at all
  addCircles(radius = 200, color = "#868686FF", weight = 1,
             opacity = 0.6, fillOpacity = 0.05, fillColor = "#868686FF",
             popup = ~paste("<strong>", Street, "</strong><br/>200m band (25% assumed overlap)")) %>%
  # TRUE-SCALE 100m band
  addCircles(radius = 100, color = "#EFC000FF", weight = 1,
             opacity = 0.7, fillOpacity = 0.10, fillColor = "#EFC000FF",
             popup = ~paste("<strong>", Street, "</strong><br/>100m band (75% assumed overlap)")) %>%
  # TRUE-SCALE 25m band
  addCircles(radius = 25, color = "#CD534CFF", weight = 1,
             opacity = 0.9, fillOpacity = 0.35, fillColor = "#CD534CFF",
             popup = ~paste("<strong>", Street, "</strong><br/>25m band (100% assumed overlap)")) %>%
  # the hangar point itself, for scale reference
  addCircleMarkers(radius = 2, color = "#003C67FF", fillOpacity = 1, stroke = FALSE) %>%
  addLegend(title = "Real-scale overlap bands (metres -- NOT demand-scaled)",
            position = "topright",
            colors = c("#868686FF", "#EFC000FF", "#CD534CFF", "#003C67FF"),
            labels = c("200m band", "100m band", "25m band", "Hangar location"),
            opacity = 1)


# =============================================================================
# bluesky thread draft -- numbered posts, spelled out from the data
# =============================================================================
# Deliberately the LAST thing the script runs, so it's the last thing
# printed to console when running top-to-bottom -- not buried under every
# map/table that comes after it. Mirrors the phrasing of previous posts
# ("There are now X people waiting... that figure has grown by Y in the
# last year."). Prints as a numbered thread with each post's character
# count checked against Bluesky's 300 limit -- edit freely, this is a
# starting draft, not something to post verbatim.

fmt_n <- function(x) format(round(x), big.mark = ",", scientific = FALSE)
fmt_pct <- function(x) paste0(round(x), "%")
bsky_limit <- 300

cw_26 <- citywide_summary_long %>% select(Metric, `2026`) %>% deframe()
cw_25 <- citywide_summary_long %>% select(Metric, `2025`) %>% deframe()

n_hangars_26 <- sum(combined_data$n_hangars_26, na.rm = TRUE)
n_hangars_25 <- sum(combined_data$n_hangars_25, na.rm = TRUE)

# Headline posts use raw figures throughout -- consistent with each other
# and with every previous thread. The adjusted comparison gets its OWN
# post below rather than being blended into these, since mixing adjusted
# and raw numbers across posts with no clear signposting is what made
# the previous draft read as contradictory.
total_unmet_26 <- cw_26[["Waiting List"]] + cw_26[["Raw Requests"]]
total_unmet_25 <- cw_25[["Waiting List"]] + cw_25[["Raw Requests"]]
# total_unmet_26 is ALREADY people without a spot (waiting list + requests)
# -- Spaces Filled was never part of that sum, so subtracting it again
# here was double-counting the wrong direction and under-stated the true
# figure by roughly Spaces Filled / 6 (~240 hangars).
hangars_needed <- ceiling(total_unmet_26 / 6)

adj_growth_pct <- 100 * (cw_26[["Waiting List (Adjusted)"]] - cw_25[["Waiting List (Adjusted)"]]) / cw_25[["Waiting List (Adjusted)"]]

# Busiest single hangar (raw waiting list -- one specific site)
top_hangar <- combined_data %>%
  filter(!is.na(waiting_list_26)) %>%
  slice_max(waiting_list_26, n = 1, with_ties = FALSE)

# Busiest request postcode
top_request <- combined_requests %>%
  filter(!is.na(Requests_26)) %>%
  slice_max(Requests_26, n = 1, with_ties = FALSE)

thread <- c(
  glue::glue(
    "There are now {fmt_n(total_unmet_26)} people waiting for a spot in a secure cycle hangar in ",
    "Edinburgh -- that figure has grown by {fmt_n(total_unmet_26 - total_unmet_25)} in just the last year."
  ),
  glue::glue(
    "There are {fmt_n(cw_26[['Raw Requests']])} people who have made a request for a hangar on their ",
    "street and {fmt_n(cw_26[['Waiting List']])} people who are on a waiting list for an existing ",
    "hangar. Only {fmt_n(cw_26[['Spaces Filled']])} spots are currently provided across ",
    "{fmt_n(n_hangars_26)} hangars."
  ),
  glue::glue(
    "The number of hangars grew {fmt_pct(100 * (n_hangars_26 - n_hangars_25) / n_hangars_25)} this year, ",
    "but the waiting list grew {fmt_pct(100 * (cw_26[['Waiting List']] - cw_25[['Waiting List']]) / cw_25[['Waiting List']])} -- ",
    "the gap is widening, not closing."
  ),
  glue::glue(
    "Some of that waiting list will be people queued at more than one nearby hangar. Even adjusting for ",
    "that overlap, the underlying total is still up {fmt_pct(adj_growth_pct)} on last year -- this isn't ",
    "just double-counting."
  ),
  glue::glue(
    "The single largest waiting list is at hangar {top_hangar$Street} with {fmt_n(top_hangar$waiting_list_26)} people waiting for a spot."
  ),
  glue::glue(
    "The most requests for a new hangar have come from {top_request$postcode} ({fmt_n(top_request$Requests_26)} requests)."
  ),
  glue::glue(
    "To clear the entire backlog -- everyone on a waiting list plus everyone who's requested a hangar -- ",
    "at 6 spaces per hangar, the council would need {fmt_n(hangars_needed)} more hangars."
  )
)

# Numbered, with a character count per post so you can see at a glance
# what needs trimming before it'll fit as a single Bluesky post.
thread_table <- tibble(
  post = seq_along(thread),
  characters = nchar(thread),
  over_limit = nchar(thread) > bsky_limit,
  text = thread
)

print(thread_table, n = Inf, width = Inf)
cat("\n---\n\n")
cat(paste0(seq_along(thread), "/", length(thread), " ", thread), sep = "\n\n")


# =============================================================================
# headline narrative paragraph
# =============================================================================
# A specific requested wording, spelled out from the ward table and
# citywide figures above. Three things worth flagging about the choices
# made filling it in:
#  - the first sentence ("increased by X... a Y% increase") is fully raw
#    -- no adjustment of any kind, matching its own parenthetical
#    ("requests plus waiting list plus spots already taken").
#  - the second sentence uses BOTH adjustments: the overlap-based
#    adjusted waiting list, AND the 50m-adjusted requests total (the
#    same "requests near an existing hangar assumed already on that
#    hangar's waiting list" logic added for the ward table) -- this is
#    citywide, from combined_requests directly, not from the table
#    itself, which stays exactly as it was (raw column untouched, its
#    own separate adjusted column untouched).
#  - the final "extrapolated citywide" sentence is a genuine assumption,
#    not a derived fact: it takes the highest-density ward's rate of
#    unmet-demand-per-flat and assumes that rate would hold everywhere
#    if it were surfaced -- there's no way to verify that from this data,
#    it's an illustrative "what if" figure, not a forecast.

total_demand_full_26 <- cw_26[["Spaces Filled"]] + cw_26[["Waiting List"]] + cw_26[["Raw Requests"]]
total_demand_full_25 <- cw_25[["Spaces Filled"]] + cw_25[["Waiting List"]] + cw_25[["Raw Requests"]]
full_increase     <- total_demand_full_26 - total_demand_full_25
full_increase_pct <- round(100 * full_increase / total_demand_full_25)

# Citywide sum of the 50m-adjusted requests -- computed directly from
# combined_requests, entirely separate from the ward table's own copy of
# this same logic, so the table's columns are never touched by this.
requests_26_adj_citywide <- sum(combined_requests$Requests_26_for_table, na.rm = TRUE)

adj_total_demand_26 <- cw_26[["Spaces Filled"]] + cw_26[["Waiting List (Adjusted)"]] + requests_26_adj_citywide

hangars_needed_adj <- ceiling((cw_26[["Waiting List (Adjusted)"]] + requests_26_adj_citywide) / 6)

ward_waitlist <- ward_summary_table %>%
  mutate(ward_waiting_list = `Demand for current hangars` - `Provision (spaces)`) %>%
  slice_max(ward_waiting_list, n = 1, with_ties = FALSE)

ward_ratio <- ward_summary_table %>%
  filter(is.finite(`Unmet demand (ratio)`)) %>%  # a ward with zero provision gives X/0 = Inf, which would always "win" here regardless of any other ward's real ratio
  slice_max(`Unmet demand (ratio)`, n = 1, with_ties = FALSE)

ward_density <- ward_summary_table %>%
  slice_max(`Demand as proportion of people living in flats`, n = 1, with_ties = FALSE)

total_flats_citywide      <- sum(ward_summary_table$`People living in flats`, na.rm = TRUE)
hypothetical_total_demand <- (ward_density$`Demand as proportion of people living in flats` / 100) * total_flats_citywide
latent_hangars_total      <- ceiling(hypothetical_total_demand / 6)
latent_additional_hangars <- max(latent_hangars_total - hangars_needed_adj, 0)

narrative <- glue::glue(
  "Total demand for spots in cycle hangars has increased by {fmt_n(full_increase)} in the last 12 ",
  "months, a {full_increase_pct}% increase (requests plus waiting list plus spots already taken). ",
  "After adjusting for people being on more than one waiting list, I estimate total demand ",
  "(adjusted requests plus adjusted waiting list and current spots taken) to be currently ",
  "{fmt_n(adj_total_demand_26)}, with only {fmt_n(cw_26[['Spaces Filled']])} spots currently provided ",
  "by the council. The most popular spot is {top_hangar$Street} with {fmt_n(top_hangar$waiting_list_26)} ",
  "cyclists on the waiting list. Edinburgh Council provide {fmt_n(n_hangars_26)} hangars; to satisfy ",
  "demand they need an additional {fmt_n(hangars_needed_adj)} hangars -- and demand is increasing ",
  "rapidly. The largest absolute waiting list is in {ward_waitlist$Ward} ward with ",
  "{fmt_n(ward_waitlist$ward_waiting_list)}, but highest demand as a proportion of hangars provided is ",
  "{ward_ratio$Ward}, with a ratio of {ward_ratio$`Unmet demand (ratio)`}. The highest cyclist density ",
  "is in {ward_density$Ward}, where {ward_density$`Demand as proportion of people living in flats`}% ",
  "of flat dwellers have requested a spot in a hangar. If this density was extrapolated across the ",
  "city, an additional {fmt_n(latent_additional_hangars)} hangars would be required to satisfy ",
  "possible latent demand."
)

cat(narrative)