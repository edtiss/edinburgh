Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
How many people would use the Powderhall path?

@@ subtitle
An old railway that could become a safer, more pleasant route for walking and cycling.

@@ map_link
The routes people would take to use the path.

@@ finding_people
people live within a five-minute cycle of the path

@@ finding_trips
trips a day on foot and by bike (a rough estimate)

@@ finding_walk
people live within a five-minute walk

@@ intro
The north of Edinburgh has a network of old railway paths: quiet, leafy and broad, with runners, cyclists and walkers enjoying a respite from the tenements and the traffic. The Powderhall line, from Restalrig Road South, behind Meadowbank, under Leith Walk and on to St Mark's Park, could join it.

The main benefit is that it would be a far more pleasant place to cycle than the road: safer, quieter and more attractive. The council does not yet own the line: negotiations with Network Rail were still going in April 2026.

@@ heading_model
Method

@@ model
I took the old railway, the Craigentinny and Powderhall Branch, as mapped in OpenStreetMap, added a short link to the Chancelot and Warriston paths, and gave it 13 entrances. This new path then joins the rest of the OpenStreetMap street network.

I routed commutes from the 2022 census twice, with and without the path. Homes are the 10 census output areas with most residents in each zone (about 38% of residents in a typical zone), each put on its nearest residential street; work ends are 10 random street junctions in the zone. Cycle routes are chosen for safety rather than speed: busy roads count against a route, and traffic-free paths and cycle lanes count in its favour. Walks take the shortest route. If the path is on someone's best route, they are counted. Drivers count as able to walk if the route is up to 2.7 km, and otherwise to cycle if it is up to 6.4 km: the distances 70% of walking and cycling commutes into Edinburgh stay within.

For most people who cycle, using it means little or no detour: at most 300 metres extra on a 3 km journey.

@@ heading_numbers
Who would use it

@@ numbers
About {cycle_commuters} people who already cycle to work would find the path their safest route, and about {walk_commuters} who walk to work would find it their shortest. That is {bike_trips} commute trips a weekday by bike and {walk_trips} on foot.

That gives about {bikes} trips a day by bike and {foot} on foot. If half the drivers with a short commute switched, it would be about {switch} in all.

@@ chart_sections
Powderhall path, Edinburgh: potential commute trips by section

@@ chart_sections_sub
Today's walking and cycling commuters plus half the drivers who could switch, trips a weekday, west to east

@@ heading_limits
Uncertainty

@@ limits
Treat these as the rough size of the thing, and the upper end of it. The busiest stretch, at about {busy} trips a day, is around {times} times the {counted} people counted over 12 hours on the bridge at the Shore. Treat the walking figure with most caution. Hills, junction delays, the quality of the entrances and short cycle trips inside one area are not modelled.

@@ map_intro
Switch between the commutes that would use the path and all commutes. The path is shown in red.

@@ scaling
I scale the cycle commute up by {factor} to allow for social and leisure cycling on a traffic-free path. That is my judgement. Cycling Scotland's 48-hour survey of Leith Walk, south of McDonald Road, in September 2025 counted 2,372 cyclists a day against about 1,355 modelled commute trips, though that is one site in a busy month. I allow {ratio} people on foot for every cyclist, also my judgement: counts on paths nearby range from 1.2 to 3.4.

