Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ title
20-minute neighbourhoods

@@ subtitle
How many Edinburgh households have everyday services within a short walk or ride.

@@ intro
I look at two kinds of 20-minute neighbourhood: one for walking and one for cycling. I estimate that {walk} households in Edinburgh ({walk_pct}%) can meet their basic needs on foot, and {cycle} ({cycle_pct}%) by bike.

Basic needs are a food shop, primary school, GP surgery, pharmacy, park or green space and bus or tram stop, each within 10 minutes of home. The other tabs look at a wider list, cycle hangars and pubs.

@@ map_link
Check whether your postcode is in a 20-minute neighbourhood, a low traffic neighbourhood, both or neither.

@@ heading_ltn
Low traffic neighbourhoods (experimental)

@@ ltn_warning
The low traffic neighbourhoods are experimental. They are not a list of council schemes, use no traffic counts or speeds, and few have been checked on the ground.

@@ ltn
Here a low traffic neighbourhood means streets that drivers have little reason to use as a way through. I estimate that {ltn} households ({ltn_pct}%) are on such a street. Many are quiet because of how they were laid out, such as cul-de-sacs, rather than because of a filter.

The table sets this beside the basic needs test, walking and cycling. Households with both are also counted in the first two rows.

@@ finding_low
Low traffic

@@ finding_near
20-minute neighbourhood

@@ finding_both
Both

@@ finding_neither
Neither

@@ tab_basic
Basic needs

@@ tab_wider
Wider list

@@ tab_hangars
Cycle hangars

@@ tab_pubs
Pubs

@@ about_wider
The basic needs, plus a post office, library, sports or community centre, nursery and café.

@@ about_hangars
People in flats often have nowhere at home to keep a bike. This looks at whether there is a cycle hangar within a 5-minute walk ({metres} m).

@@ about_pubs
Households with a pub within reach.

@@ finding_walk
of households, walking

@@ finding_cycle
of households, cycling

@@ column_walk
Walking

@@ column_cycle
Cycling

@@ finding_hangar
of flats have a cycle hangar within a 5-minute walk

@@ finding_nohangar
households in flats do not

@@ finding_places
hangar locations

@@ chart_walk
What is within a 10-minute walk

@@ chart_walk_sub
Share of households with each within {metres} m in a straight line

@@ chart_cycle
What is within a 10-minute ride

@@ chart_cycle_sub
Share of households with each within {km} km in a straight line; bus and tram stops within {metres} m

@@ map_intro
Enter a postcode to see whether it is in a 20-minute neighbourhood, a low traffic neighbourhood (experimental), both or neither, and what is close to it. Use Show to switch what the map displays. In the 20-minute view each dot is a census output area: the stronger the colour, the more of its households pass. The Low traffic and Both views colour the streets themselves; in Both, a street is highlighted if most of its homes also have their basic needs in reach. Walking and cycling results are given side by side; Map shows chooses which one colours the map. The cycle hangar map shows only areas where at least half of households live in flats.

@@ heading_method
How it is worked out

@@ method
- A household passes a test only if everything in that test is close enough. Basic needs is the main measure.
- A 10-minute walk is about 800 m along streets, and a 10-minute ride about 2.4 km. Streets are rarely straight, so I count places within {walk_m} m on foot, or {cycle_km} km by bike, in a straight line from the centre of each postcode. Bus and tram stops and cycle hangars are always measured as walks: {walk_m} m, and {hangar_m} m for a 5-minute walk to a hangar.
- Parks and green spaces are those of at least 0.2 hectares, measured to their edge. Places just outside the council boundary count.
- A street counts as low traffic if no route through it, between two main road junctions, is competitive with going by the main roads (no more than 10% longer). Main roads are those mapped as motorway to tertiary. One-way streets, bollards and other restrictions are taken into account, and each postcode takes the answer for its nearest street. Homes on main roads do not count.
- Some places are counted whole: the Edinburgh Colonies, the Moray Feu, Portobello between the High Street and the sea, Dalry and Kirkliston. The last three are my own judgement. Names are given only to larger connected areas.
- Households are those at the 2022 Census. The census does not say which postcodes are flats, so I apply each output area's share of flats to its postcodes.

@@ heading_limits
Limitations

@@ limits
- The allowance for indirect streets is a rule of thumb, the same everywhere. Some journeys are much longer than that, for instance round a railway or over water, and some are more direct.
- Nearness says nothing about quality, opening hours, school catchments or whether a GP is taking patients.
- Places come from OpenStreetMap, which may have gaps or be out of date.
- The low traffic areas are experimental. They use no traffic counts or speeds, ignore banned turns and timed restrictions, and few have been checked on the ground. Boundaries and names are approximate.

@@ sources
Places: [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL). Households, flats and postcodes: [Scotland's Census 2022](https://www.scotlandscensus.gov.uk/), National Records of Scotland. Cycle hangars: City of Edinburgh Council, Freedom of Information, 2026. Colony dates: [council conservation area appraisal](https://www.edinburgh.gov.uk/downloads/file/23354/colonies-conservation-area-character-appraisal). Table by output area: [download](data/output_areas.csv).
