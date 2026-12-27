Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ data_line
Data: places from OpenStreetMap, households from the 2022 census

@@ title
Around half of Edinburgh households can meet their basic needs within a 10-minute walk

@@ subtitle
20-minute neighbourhoods: everyday services within a short walk or cycle ride, and where people already live on low traffic streets.

@@ intro
In a 20-minute neighbourhood, everyday needs are within a 10-minute trip from home: 20 minutes there and back. The analysis presented here looks at both walking and cycling. An estimated {walk} households in Edinburgh ({walk_pct}%) can meet their basic needs on foot, and {cycle} ({cycle_pct}%) by bike. Therefore, if cycling became more widespread, nearly all of Edinburgh would be a 20-minute neighbourhood.

Basic needs are a food shop, primary school, GP surgery, pharmacy, park or green space and bus or tram stop. GP surgeries are the biggest gap: only 58% of households have one within a 10-minute walk. The other tabs look at a wider list of services, cycle hangars and pubs.

@@ map_link
Check whether your postcode is in a 20-minute neighbourhood, a low traffic neighbourhood, both or neither.

@@ heading_ltn
Low traffic neighbourhoods (experimental)

@@ ltn_warning
These low traffic areas are my own experimental estimate using OpenStreetMap data. They are not the council's list of schemes, they use no traffic counts or speeds, and few have been checked on the ground. However, they help to show that many people in Edinburgh already live in an LTN without realising it.

@@ ltn
In a low traffic neighbourhood, drivers cannot use residential streets as a short cut: either there is no way through, or such a detour wouldn’t save much time. I estimate that around {ltn} households ({ltn_pct}%) live on a street like this.

Areas built before the car were not usually designed this way, though the oldest low traffic neighbourhood in Scotland is in Edinburgh (Moray Place and Great Stuart Street), and some Roman settlements such as Pompeii were designed as such too. Estates built since the car arrived almost always are, with dead ends, cul-de-sacs and filters. In some places this layout also makes walking and cycling routes less direct, so a quiet street can be further from the shops and services that a 20-minute neighbourhood needs.

@@ finding_ltn
of households live on a low traffic street

@@ finding_low
On a low traffic street

@@ finding_near
In a 20-minute neighbourhood

@@ finding_both
Both

@@ finding_neither
Neither

@@ heading_venn
Goldilocks neighbourhoods - low traffic areas with good access

@@ venn_intro
How many Edinburgh households are in both, in only one, or in neither.

@@ chart_ltn
Low traffic streets and 20-minute neighbourhoods (experimental)

@@ chart_ltn_sub
Edinburgh households by whether they are on a low traffic street, in a 20-minute neighbourhood, both or neither; basic needs test, {mode}; circle areas are in proportion

@@ tab_basic
Basic needs

@@ tab_wider
Wider list

@@ tab_hangars
Cycle hangars

@@ tab_pubs
Pubs

@@ tab_ltn
Low traffic (experimental)

@@ about_wider
The basic needs, plus a post office, library, sports or community centre, nursery and café.

@@ about_hangars
People in flats often have nowhere at home to keep a bike. This looks at whether there is a cycle hangar within a 5-minute walk of those flats ({metres} m).

@@ about_pubs
Households with a pub within a 10-minute walk or cycle ride.

@@ finding_walk
of households, walking

@@ finding_cycle
of households, cycling

@@ column_walk
Walking

@@ column_cycle
Cycling

@@ finding_hangar
of households in flats have a cycle hangar within a 5-minute walk

@@ finding_nohangar
households in flats do not

@@ finding_places
hangar locations

@@ chart_walk
What is within a 10-minute walk

@@ chart_walk_sub
Share of households with each within {metres} m

@@ chart_cycle
What is within a 10-minute cycle

@@ chart_cycle_sub
Share of households with each within {km} km; bus and tram stops within {metres} m

@@ map_intro
Enter your postcode to see whether it is in a 20-minute neighbourhood, a low traffic neighbourhood (experimental), both or neither, and what amenities are close by. Use Show to switch what the map displays. In the 20-minute view each dot is a census output area: the stronger the colour, the more of its households pass. The Low traffic view colours the low traffic streets; hover over one to see which neighbourhood it belongs to. The Both view highlights the low traffic streets where most homes also have their basic needs within reach. Walking and cycling results are shown side by side; use Map shows to choose which one colours the map. The cycle hangar map shows only areas where at least half of households live in flats.

@@ heading_method
Method

@@ method
- A household passes a test only if every condition of that test is within range. Basic needs is the main measure.
- A 10-minute walk is around 800 m, and a 10-minute cycle around 2.4 km. To take account of twists and turns, I adjust these distances: places count if they are within {walk_m} m on foot, or {cycle_km} km by bike. Routing every journey along the streets instead makes little difference compared with this basic method, but it does mean that some individual results may be out to a small extent. Bus and tram stops and cycle hangars are always measured as walks: {walk_m} m, or {hangar_m} m for a hangar, which is a 5-minute walk.
- Parks and green spaces are those of at least 0.2 hectares.
- A street counts as low traffic if a driver gains nothing by cutting through it: every route through it, between two main roads, is more than 10% longer than staying on the main roads. Main roads are those mapped as motorway to tertiary on OpenStreetMap. One-way streets, bollards and other filters are taken into account.
- The model also identifies groups of low traffic streets and gives them a name based on existing LTNs or dominant street names.
- Households are those at the 2022 Census. The census does not say which postcodes are flats, so I apply each output area's share of flats to its postcodes.

@@ heading_limits
Limitations

@@ limits
- The allowance for indirect streets is a rule of thumb. Some journeys are much longer than that, for instance round a railway or over water, and some are more direct. Individual results might make no sense, but overall the results should be broadly correct.
- Close proximity says nothing about quality, opening hours, school catchments and so on. This mapping may represent low quality access.
- Places come from OpenStreetMap, which may have gaps or be out of date.
- The low traffic areas are experimental. They ignore banned turns and timed restrictions, and their boundaries and names are approximate.

@@ sources
Places: [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL). Households, flats and postcodes: [Scotland's Census 2022](https://www.scotlandscensus.gov.uk/), National Records of Scotland. Cycle hangars: City of Edinburgh Council, Freedom of Information, 2026. Colony dates: [council conservation area appraisal](https://www.edinburgh.gov.uk/downloads/file/23354/colonies-conservation-area-character-appraisal). Table by output area: [download](data/output_areas.csv).

@@ wards_title
20-minute neighbourhoods by ward

@@ wards_subtitle
How the walking, cycling and low traffic results differ across Edinburgh's 17 council wards.

@@ wards_intro
The share of households that can meet their basic needs on foot ranges from {top_pct}% in {top} to {bottom_pct}% in {bottom}. If cycling became more widespread, nearly all of Edinburgh would be a 20-minute neighbourhood.

@@ chart_wards_walk
Basic needs within a 10-minute walk, by ward

@@ chart_wards_cycle
Basic needs within a 10-minute cycle ride, by ward

@@ chart_wards_low
Households on low traffic streets, by ward (experimental)

@@ chart_wards_sub
Share of households in each ward

@@ heading_wards_venn
Low traffic streets and 20-minute neighbourhoods in one ward (experimental)

@@ wards_venn
Pick a ward to see how many of its households are on a low traffic street, in a 20-minute neighbourhood, both or neither.

@@ pick_ward
Ward

@@ ward_all
Edinburgh

@@ chart_wards_venn
Low traffic streets and 20-minute neighbourhoods: {ward}

@@ chart_wards_venn_sub
{ward} households by whether they are on a low traffic street, in a 20-minute neighbourhood, both or neither; basic needs test, {mode}; circle areas are in proportion

@@ wards_table_note
Households are those at the 2022 Census. The last column is households that are both on a low traffic street and have their basic needs within a 10-minute walk.

@@ wards_link
Ward results are on their own page: [20-minute neighbourhoods by ward](wards.qmd).
