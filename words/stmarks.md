Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
Who relies on St Mark's footbridge?

@@ subtitle
The footbridge over the Water of Leith in St Mark's Park has been closed since June 2026.

@@ map_link
The routes from home to places across the bridge, and the way round.

@@ finding_cycle
people live within a five-minute cycle of the bridge

@@ finding_walk
people live within a five-minute walk

@@ finding_walk10
people live within a ten-minute walk

@@ intro
St Mark's footbridge links Powderhall and Broughton with Warriston and the north Edinburgh path network. The council closed it on 24 June 2026. In October two community councils [wrote jointly to the council](https://theedinburghreporter.co.uk/2026/10/community-councils-want-council-to-move-more-quickly-on-st-marks-footbridge/), calling the proposed diversion too long and unsuitable for many users and objecting to a timeline pointing to reopening in 2028.

@@ heading_near
Who lives near it

@@ near
Counting along today's paths and streets, {walk5} people live within a five-minute walk of the bridge, {walk10} within ten minutes and {walk15} within fifteen. By bike, {cycle5} live within five minutes and {cycle10} within ten. The next sections look at the wider area it serves.

@@ heading_places
Getting to places

@@ places
About {park} Edinburgh residents who could walk or cycle to St Mark's Park would cross the bridge on the way, and with it closed about {park_lose} would no longer be within range of the park. For Warriston Crematorium the number crossing is about {crematorium}, for Easter Road stadium {easter}, for the Fiveways junction {fiveways} and for McDonald Road tram stop {tram}.

@@ chart_places
St Mark's footbridge, Edinburgh: who would cross it to get to each place

@@ chart_places_sub
Residents within walking or cycling distance whose best route uses the bridge when it is open

@@ heading_detour
How much further

@@ detour
With the bridge closed, most of those walking across it would go further, by up to about {high} metres on average for the places below. To St Mark's Park it is about {park_walk} metres more on foot and {park_cycle} metres by bike. For a few places the other way is shorter, but along busier streets. These are the model's preferred routes. A diversion that people can find, or are willing to use, may well be longer.

@@ table_caption
Places with at least 500 residents crossing the bridge. Extra distance is the average one way for those who cross it; a minus means the other route is shorter but along busier streets.

@@ heading_commute
Getting to work

@@ commute
The census counts journeys to work. That is only part of what a park footbridge is used for, but it is the part with real numbers. About {cycle} people who cycle to work today have the bridge on their best route, and about {walk} who walk. Another {drive} people who drive to work live within cycling distance of their job by a route that crosses it, and {drive_walk} within walking distance. With the bridge closed, those cycling to work go {cycle_extra} metres further on average and those walking {walk_extra}. About {over250} cyclists and drivers who could cycle would go more than 250 metres further. So for the daily commute the bridge matters to few people, and the diversion is short for most of them.

@@ heading_powderhall
If the Powderhall path were built

@@ powderhall
The proposed Powderhall path would cross the Water of Leith on the old railway bridge, a short way from the footbridge, so it would give a second crossing. I tested the case where the footbridge stays closed and the path is built, with the entrances from my Powderhall analysis. For {same_n} of the {n} places in the table, nine in ten or more of the people who cross the footbridge today would have a route within 100 metres of today's, or shorter. For getting about, the footbridge would be largely redundant.

It would not be for the park it serves. Of the {park} people who cross to reach St Mark's Park, {park_same} would be within 100 metres of their route today, {park_far} would go more than 250 metres further and {park_lose} would be out of range altogether. Warriston Crematorium and Pilrig Park are also affected: {warr} in ten of the people who cross to reach the crematorium, and {pil} in ten for Pilrig Park, would go more than 100 metres further.

@@ table_caption_powderhall
Places with at least 5,000 residents crossing the footbridge today. Counts are of residents, once per place; places overlap, so they do not add up.

@@ heading_model
Method

@@ model
OpenStreetMap marks the closed footbridge as disused. I added it back for the open case and compared the best routes with and without it, from every census output area in Edinburgh (2022 population, all ages) to {places} places. These are social and leisure routes, so the model assumes people favour quiet and traffic-free ways over busy roads, as long as that adds no more than about a fifth to the shortest route, plus 150 metres. It treats the network the same way as my Powderhall path analysis.

Each resident is counted once per place: on foot if the walk is {walk_limit} km or less, otherwise by bike if the ride is {cycle_limit} km or less. These limits are a quarter more than the distance that covers seven in ten of today's walking and cycling commutes.

The old railway bridge nearby, on the line of the proposed Powderhall path, is gated, so it and the informal tracks around it are left out of the main results; the Powderhall section above adds the path. Commuting uses the same census journeys, trip points and routes as the Powderhall analysis, safer routes by bike and the shortest on foot.

@@ heading_limits
Uncertainty

@@ limits
This shows who could make each trip, not how many do. The commuting figures count work journeys only, which miss most of what a park footbridge is used for, and I have no count of people crossing it. The Powderhall comparison assumes the path is built as drawn, with entrances where I have placed them. Lighting, steps, hills, road crossings and signs on the diversion are not included.

@@ map_intro
St Mark's footbridge is shown in red. Blue lines show how people would get from home to a place across it; the thicker the line, the more people. Switch between bridge open and bridge closed; when closed, yellow marks the streets that gain people. Click a yellow dot to pick a place.

