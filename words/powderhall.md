Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
How many people would use the Powderhall path?

@@ subtitle
A proposed extension to Edinburgh's excellent path network, following the course of a disused railway.

@@ campaign
The [Powderhall.Link](https://powderhalllink.wordpress.com/) campaign is pushing for a linear park with a walking and cycling route. For how north Edinburgh got its path network, read Andy Arthur's [Rails to Trails](https://threadinburgh.scot/2026/06/01/rails-to-trails-the-thread-about-how-north-edinburgh-got-its-cycle-paths/).

@@ map_link
The routes people would take to use the path.

@@ finding_people
people live within a five-minute cycle of the path

@@ finding_trips
trips a day on foot and by bike (a rough estimate)

@@ finding_walk
people live within a five-minute walk

@@ intro
The Powderhall path could run from Restalrig Road to St Mark's Park, behind Meadowbank, with its key links at Leith Walk and Easter Road. It would also connect with the Chancelot and Warriston paths.

As a cycle route it would be safer and quieter than the road. The council does not yet own the line. It has been negotiating with Network Rail for several years, and in November 2026 there was still no agreement. Updated estimates put the cost at £10 million to £15 million or more. 

@@ heading_places
Getting to places

@@ places
The path would benefit journeys across north Edinburgh, for social and leisure trips as well as commuting.

About {meadowbank} Edinburgh residents within cycling distance (8 km) of Meadowbank Sports Centre would be able to use the path to get there. For Easter Road stadium the figure is about {easter}, and for Newhaven Harbour about {newhaven}. See the map for more detail. 

@@ heading_model
Method

@@ model
I adjusted OpenStreetMap to include the new path along the old railway (the Craigentinny and Powderhall Branch), with 15 entrances and a link from its north end to the north Edinburgh path network. 

I then plotted commutes from the 2022 census twice, with and without the path, and counted everyone whose best route would use it. The model assumes cyclists prioritise speed and safety, avoiding busy roads and favouring cycle lanes and traffic-free paths, while walkers take the shortest route.

Drivers are counted as potential walkers if their route is 2.7 km or less, and potential cyclists if it is 6.4 km or less. Seven in ten of today's walking and cycling commutes are within those distances.

To keep this manageable, journeys are sampled: all commutes start in the 10 most populated census output areas of each neighbourhood and end at 10 random street junctions in the workplace neighbourhood, for 100 different combinations between zones. 

For most people who cycle, using the path means little or no detour: at most 300 metres extra on a 3 km journey, while being significantly safer and more pleasant than the road network. 

@@ heading_numbers
Who would use it

@@ numbers
About {cycle_commuters} people who already cycle to work would find the path their safest route. Commuters would make {bike_trips} trips a weekday on it by bike.

Add in social and leisure trips and the total is about {bikes} trips a day by bike and {foot} on foot. If half the drivers with a short commute switched, it would be about {switch}.

@@ chart_sections
Powderhall path, Edinburgh: potential commute trips by section

@@ chart_sections_sub
Trips a weekday by today's walking and cycling commuters, plus half the drivers who could switch; west to east

@@ heading_roseburn
Compared with the Roseburn Path

@@ roseburn
The Powderhall path would likely be significantly busier than the existing Roseburn Path. Modelled the same way, it comes out at about {powderhall} trips a day on foot and by bike, against about {roseburn} on the Roseburn Path.

The main reason is who lives nearby: about {times} times as many people live within 400 metres of each kilometre of the Powderhall line. Today's commuters would make {ph_bike} cycle and {ph_walk} walking trips a weekday on it, compared with {rb_bike} and {rb_walk} on the Roseburn Path. The gap in walking may well be wider than the chart shows, because both paths are given the same number of people on foot for every cyclist.

Treat the totals with care. The automatic counter on the Roseburn Path near Coltbridge recorded about 340,000 trips in 2023, nearly 1,000 a day ([Spokes](http://www.spokes.org.uk/2024/02/roseburn-path-tramline/)), while the model puts about {rb_viaduct} cyclists a day there. The figures for both paths may be on the high side, so the comparison between them is the more useful result.

@@ chart_roseburn
Powderhall and Roseburn paths, Edinburgh: modelled trips a day

@@ chart_roseburn_sub
All purposes, by bike and on foot; the Powderhall path is proposed, the Roseburn Path exists

@@ heading_limits
Uncertainty

@@ limits
Treat these as rough figures. The busiest stretch comes out at about {busy} trips a day, around {times} times the {counted} people counted over 12 hours on the bridge at the Shore. The walking and running figure is the least certain, but I would expect this to become one of the best places for runners in the city, given the demographics. 

@@ map_intro
The proposed Powderhall path, a walking and cycling route along an old railway, is shown in red. Blue lines show how people would get to it; the thicker the line, the more people.

**Commutes** shows journeys to work, now and if some drivers switched. **Social trips** shows who could reach places such as Meadowbank Sports Centre: click a yellow dot to pick a place.

@@ scaling
Commuting is only part of the picture. I multiply the commuter cycle trips by {factor} to allow for social and leisure cycling, and assume {ratio} people on foot for every cyclist. Both are based on counts from Cycling Scotland's survey on Leith Walk and from monitoring of nearby paths for the council, with some judgement of my own. The Leith Walk survey, south of McDonald Road, counted 2,372 cyclists a day in September 2025, against about 1,355 commute trips in my model, though that is one site in a busy month. Counts on nearby paths show between 1.2 and 3.4 walkers per cyclist.
