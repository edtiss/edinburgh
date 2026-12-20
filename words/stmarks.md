Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
Over 20,000 people live within a five-minute cycle of the closed St Mark's footbridge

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
Counting along today's paths and streets, {walk5} people live within a five-minute walk of the bridge, {walk10} within ten minutes and {walk15} within fifteen. By bike, {cycle5} live within five minutes and {cycle10} within ten.

@@ heading_places
Getting to places

@@ places
For around {park} Edinburgh residents within walking or cycling distance of St Mark's Park, the best route there uses the bridge. With the bridge closed, around {park_lose} would no longer be within range of the park. The bridge is also on the best route to Easter Road stadium for around {easter} residents, to the Fiveways junction for {fiveways} and to McDonald Road tram stop for {tram}.

@@ chart_places
Residents whose best route crosses St Mark's footbridge, by destination

@@ chart_places_sub
Residents within walking or cycling distance whose best route uses the bridge when it is open

@@ heading_detour
How much further

@@ detour
With the bridge closed, the walk to most of the places below gets longer. The longest detour on foot is around {high} metres on average. To St Mark's Park it is around {park_walk} metres more on foot and {park_cycle} metres by bike. Even where it is not much longer, the diversion is convoluted and uses busier streets, where people cycling have to mix with vehicle traffic. For a few places the other way is shorter, but along busier or steeper streets. These figures use the best route available in the model; in practice, the diversion people are able to find or willing to use may be longer.

@@ table_caption
Places with at least 500 residents crossing the bridge. Extra distance is the average one way for those who cross it; a minus means the other route is shorter but along busier or steeper streets.

@@ heading_commute
Getting to work

@@ commute
Commuting is only part of how the footbridge is used, but it is the only part covered by census data. Around {cycle} people who cycle to work today have the bridge on their best route, and around {walk} who walk. Another {drive} people drive to work but live within cycling distance of their job by a route that crosses it, and {drive_walk} within walking distance. With the bridge closed, those cycling to work go {cycle_extra} metres further on average and those walking {walk_extra}. Around {over250} cyclists and drivers who could cycle would go more than 250 metres further. For most commuters who use the bridge, the diversion adds a relatively short distance.

@@ heading_powderhall
If the Powderhall path were built

@@ powderhall
The proposed Powderhall path would cross the Water of Leith on the old railway bridge, a short way from the footbridge, so it would give a second crossing. I tested the case where the footbridge stays closed and the path is built, with the entrances from my Powderhall analysis. For {same_n} of the {n} places in the table, nine in ten or more of the people who cross the footbridge today would have a route within 100 metres of today's, or shorter. So the path would be a good alternative for some journeys, such as to Easter Road stadium and Victoria Park, but not for all of them.

Trips to St Mark's Park itself are the largest group affected. Of the {park} people who cross to reach St Mark's Park, {park_same} would be within 100 metres of their route today, {park_far} would go more than 250 metres further and {park_lose} would be out of range altogether. Of those who cross to reach Pilrig Park, {pil} in 10 would go more than 100 metres further. Some of these longer routes avoid a climb, so a shorter but steeper way may exist.

@@ table_caption_powderhall
Places with at least 5,000 residents crossing the footbridge today. Shares are of those residents; each resident is counted once per place, and places overlap.

@@ heading_model
Method

@@ model
OpenStreetMap marks the closed footbridge as disused. I added it back for the open case and compared the best routes with and without it, from every census output area in Edinburgh (2022 population, all ages) to {places} places. These are social and leisure routes, so the model assumes people favour quiet and traffic-free ways over busy roads, as long as that adds no more than around a fifth to the shortest route, plus 150 metres. It treats the network the same way as my Powderhall path analysis.

**Hills.** Cycle routes take account of hills, using a Scottish Government laser survey of ground height, with a height every 8 metres. Each climb counts for three times the time it costs, because people who cycle will go further to avoid one: [a GPS study in Portland](https://doi.org/10.1016/j.tra.2012.07.005) found this, and [CycleStreets](https://www.cyclestreets.net/help/journey/routing/) plans routes in a similar way. How much a climb slows people comes from [a study of commuters in Leeds](https://mcstrmi.org/wp-content/uploads/2024/09/Parkin-and-Rotheram-Paper-on-Cycling-Speed-Manuscript.pdf). Walking routes do not count hills.

Each resident is counted once per place: on foot if the walk is {walk_limit} km or less, otherwise by bike if the ride is {cycle_limit} km or less. These limits are 25% above the 70th percentile of current walking and cycling commutes.

The old railway bridge nearby, on the line of the proposed Powderhall path, is gated, so it and the informal tracks around it are left out of the main results; the Powderhall section above adds the path. The commuting figures use the same census journeys and routes as the Powderhall analysis: safer routes by bike and the shortest routes on foot.

@@ heading_limits
Limitations

@@ limits
This shows who could make each trip, not how many do. The commuting figures count work journeys only, which miss most of what a park footbridge is used for, and I have no count of people crossing it. The Powderhall comparison assumes the path is built as drawn, with entrances where I have placed them. Lighting, steps, road crossings and signs on the diversion are not included, and hills are counted for cycling but not for walking.

The number of people living within a few minutes of the bridge is based on distance alone, without hills.

The figures for single places are the least certain. Often two routes are almost as good as each other, so a small change in how hills are counted can move many people from one to the other. For Newhaven Harbour, counting climbs less heavily puts around 48,000 people on the bridge instead of 10,000.

@@ map_intro
St Mark's footbridge is shown in yellow. Blue lines show how people would get from home to a place across it; the thicker the line, the more people. Switch between bridge open and bridge closed; when closed, yellow marks the streets that gain people. Click a yellow dot to pick a place.

