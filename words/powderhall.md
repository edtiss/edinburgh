Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
How many people would use the Powderhall path?

@@ subtitle
A proposed walking and cycling path on an old railway line.

@@ map_link
The routes people would take to use the path.

@@ finding_people
people live within a five-minute cycle of the path

@@ finding_trips
trips a day on foot and by bike (a rough estimate)

@@ finding_walk
people live within a five-minute walk

@@ intro
North Edinburgh has a network of paths on old railway lines, used by runners, cyclists and walkers. The Powderhall line could join it. It runs from Restalrig Road South, behind Meadowbank and under Leith Walk, to St Mark's Park.

As a cycle route it would be safer and quieter than the road. The council does not yet own the line: negotiations with Network Rail were still going in April 2026.

@@ heading_places
Getting to places

@@ places
The path would also be useful for social and leisure trips, mainly across the north of the city. Trips to and from the city centre would barely change.

We can measure how many people could use the path to get to a particular place. For Meadowbank Sports Centre, about {meadowbank} Edinburgh residents live within cycling distance (up to 8 km) and would have the path on their route there. The figure is about {easter} for Easter Road stadium and {newhaven} for Newhaven Harbour. The map shows more places.

@@ heading_model
Method

@@ model
I took the old railway, the Craigentinny and Powderhall Branch, as mapped in OpenStreetMap, and added it to the street network, with 12 entrances and a link from its north end to the Chancelot path.

I then worked out routes for commutes in the 2022 census twice, with and without the path. In each census zone, trips start from the 10 census output areas with the most residents (about 38% of residents in a typical zone), each placed on the nearest residential street, and end at 10 random street junctions in the workplace zone. Cycle routes are chosen for safety rather than speed: busy roads count against a route, and traffic-free paths and cycle lanes count in its favour. Walkers take the shortest route.

Anyone whose best route uses the path is counted. A driver counts as able to walk if the route is up to 2.7 km, and otherwise as able to cycle if it is up to 6.4 km. We take these limits from people who already walk or cycle to work in Edinburgh: 70% of walking commutes are no longer than 2.7 km, and 70% of cycling commutes are no longer than 6.4 km.

For most people who cycle, using the path means little or no detour: at most 300 metres extra on a 3 km journey.

@@ heading_numbers
Who would use it

@@ numbers
The path would be on the safest route for about {cycle_commuters} people who already cycle to work, and on the shortest route for about {walk_commuters} who walk. Between them they make {bike_trips} trips a weekday by bike and {walk_trips} on foot.

Adding social and leisure trips gives about {bikes} trips a day by bike and {foot} on foot. If half the drivers with a short commute switched, the total would be about {switch}.

@@ chart_sections
Powderhall path, Edinburgh: potential commute trips by section

@@ chart_sections_sub
Trips a weekday by today's walking and cycling commuters, plus half the drivers who could switch; west to east

@@ heading_limits
Uncertainty

@@ limits
These figures are rough, and probably at the high end. For scale, the busiest stretch has about {busy} trips a day, around {times} times the {counted} people counted over 12 hours on the bridge at the Shore. The walking figure is the least certain. The model leaves out hills, delays at junctions, the quality of the entrances and short cycle trips within one area.

@@ map_intro
The proposed Powderhall path, a walking and cycling route on an old railway line, is shown in red. Blue lines are the routes to it; thicker lines carry more people.

**Commutes:** journeys to work today, and if half the drivers who live close enough walked or cycled. **Social trips:** how many residents could reach places such as Meadowbank Sports Centre. Click a yellow dot to choose a place.

@@ scaling
To allow for social and leisure cycling on a traffic-free path, I multiply the cycle commuting figure by {factor}. This is my judgement. For comparison, Cycling Scotland's 48-hour survey of Leith Walk, south of McDonald Road, counted 2,372 cyclists a day in September 2025, against about 1,355 commute trips in the model, though that is only one site in a busy month. I also assume {ratio} people on foot for every cyclist. This too is my judgement: counts on nearby paths range from 1.2 to 3.4.
