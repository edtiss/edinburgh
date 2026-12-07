Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
The Powderhall path would carry over 10,000 walking and cycling trips a day

@@ subtitle
A proposed extension to Edinburgh's excellent path network, following the course of a disused railway.

@@ campaign
The [Powderhall.Link](https://powderhalllink.wordpress.com/) campaign is pushing for a linear park with a walking and cycling route. For how Edinburgh got its existing path network, read Andy Arthur's [Rails to Trails](https://threadinburgh.scot/2026/06/01/rails-to-trails-the-thread-about-how-north-edinburgh-got-its-cycle-paths/).

@@ map_link
The routes people would take to use the path.

@@ finding_people
people live within a five-minute cycle of the path

@@ finding_trips
trips a day on foot and by bike (a rough estimate)

@@ finding_walk
people live within a five-minute walk

@@ intro
The Powderhall path could run from Restalrig Road to St Mark's Park, behind Meadowbank, with its key links at Leith Walk, Easter Road and Abbeyhill. It would also connect with the existing (and extensive) north Edinburgh path network. 

As a cycle route it would be safer and quieter than the road. The council does not yet own the line and has been negotiating with Network Rail for several years. Updated estimates put the cost of converting the line into a path at £10 million to £15 million. 

@@ heading_places
Getting to places

@@ places
The path would benefit walking and cycling journeys across north Edinburgh, including a significant number of commutes. It would also be an excellent location for runners, akin to the Meadows, when taking into account the demographics of the neighbouring areas. 

Around {meadowbank} Edinburgh residents within cycling distance (8 km) of Meadowbank Sports Centre would have the path on their best route there. For Easter Road stadium the figure is around {easter}, and for Newhaven Harbour around {newhaven}. See the map for more detail.

@@ heading_model
Method

@@ model
I adjusted my own version of OpenStreetMap to include the new path along the old railway (the Craigentinny and Powderhall Branch), with 15 entrances and a link from its north-west end to the north Edinburgh path network. Where a street crosses this path, I assume that people can easily get onto the new path. 

I then plotted commutes from the 2022 census twice, with and without the path, and counted everyone whose best route would use it. The model assumes cyclists prioritise speed and safety, avoiding busy roads and favouring cycle lanes and traffic-free paths, while walkers take the shortest route.

Drivers are counted as potential walkers if their route is 2.7 km or less, and potential cyclists if it is 6.4 km or less, in line with the 70th percentile of current walking and cycling commutes. 

There are far too many combinations of home and workplace to route every commute, so journeys are sampled: routes run from the 10 most populated census output areas of each neighbourhood to 10 random street junctions in the workplace neighbourhood, giving 100 routes between each pair of neighbourhoods.

For most people who cycle, using the path means little or no detour: at most 300 metres extra on a 3 km journey, while being significantly safer and more pleasant than the road network. 

@@ heading_numbers
Who would use it

@@ numbers
Around {cycle_commuters} people who already cycle to work would find the path their safest route. Commuters would make {bike_trips} trips a weekday on it by bike.

Add in social and leisure trips and the total is around {bikes} trips a day by bike and {foot} on foot. If half the drivers with a short commute switched, it would be around {switch}.

@@ chart_sections
Powderhall path, Edinburgh: potential commute trips by section

@@ chart_sections_sub
Trips a weekday by today's walking and cycling commuters, plus half the drivers who could switch; west to east

@@ heading_roseburn
Compared with the Roseburn Path

@@ roseburn
The Powderhall path would likely be significantly busier than the existing Roseburn Path. I estimate around {powderhall} trips a day on foot and by bike, against around {roseburn} on the Roseburn Path.

An important factor is the number of people who live nearby: around {times} times as many people live within 400 metres of each kilometre of the Powderhall line. Today's commuters would make {ph_bike} cycle and {ph_walk} walking trips a weekday on it, compared with {rb_bike} and {rb_walk} on the Roseburn Path, or {commute_times} times as many in all.

The rest of the gap comes from how I allow for everyone else. For Roseburn, cycling at {rb_factor} times commute trips matches the automatic counter near Coltbridge, which recorded around 340,000 trips in 2023, taken here to be bicycles ([Spokes](http://www.spokes.org.uk/2024/02/roseburn-path-tramline/)). I assume {rb_ratio} people on foot for every cyclist, as counted on the path over Ferry Road, which also follows an old railway. That makes around {rb_year} million trips a year, well above the 600,000 reported by the Walk Wheel Cycle Trust (formerly Sustrans).

I have assumed more leisure cycling and walking for Powderhall. With the Roseburn assumptions it would come out at around {same} trips a day, still above the Roseburn Path.

@@ chart_roseburn
Powderhall and Roseburn paths, Edinburgh: modelled trips a day

@@ chart_roseburn_sub
All purposes, by bike and on foot; the Powderhall path is proposed, the Roseburn Path exists and its cycling is fitted to a counter

@@ heading_limits
Limitations

@@ limits
Treat these as rough figures. The daily total counts every trip that uses any part of the path; the busiest stretch, where the most people would pass a single point, comes out at around {busy} trips a day, around {busy_bike} of them by bike. For cycling, that would be somewhat below Middle Meadow Walk, where the counter recorded around 1,600 cyclists a day in 2017. There is less to compare walking with: {counted} people were counted over 12 hours on the bridge at the Shore. The walking and running figure is the least certain.

@@ map_intro
The proposed Powderhall path, a walking and cycling route along an old railway, is shown in red. Blue lines show how people would get to it; the thicker the line, the more people.

**Commutes** shows journeys to work, now and if some drivers switched. **Social trips** shows who could reach places such as Meadowbank Sports Centre: click a yellow dot to pick a place.

@@ scaling
Commuters are only some of those who use the Edinburgh path network. I multiply the commuter cycle trips by {factor} to allow for social and leisure cycling, and assume {ratio} people on foot for every cyclist. These are my own judgement, informed by counts and by population demographics. On Leith Walk, south of McDonald Road, Cycling Scotland counted 2,372 cyclists a day in September 2025, against around 1,355 commute trips in my model (1.75 times), though that is one site in a busy month; the counter at Picardy Place suggests around 1.2. Counts on nearby paths show between 1.2 and 3.4 people on foot per cyclist. My figure of {ratio} is towards the top of that, because I expect Powderhall to become a popular running route.

