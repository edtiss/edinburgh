Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ data_line
Data: 2022 census, adjusted to 2024

@@ title
The Powderhall path could carry over 10,000 walking and cycling trips a day

@@ subtitle
How a disused railway could extend Edinburgh's excellent path network.

@@ campaign
The [Powderhall.Link](https://powderhalllink.wordpress.com/) campaign is pushing for a linear park, with a walking and cycling route along it. To find out how Edinburgh got its existing path network, read Andy Arthur's excellent [Rails to Trails](https://threadinburgh.scot/2026/06/01/rails-to-trails-the-thread-about-how-north-edinburgh-got-its-cycle-paths/).

@@ map_link
See the routes people would take.

@@ finding_people
people live within a five-minute cycle of the path

@@ finding_walk
people live within a five-minute walk

@@ intro
A disused railway runs from Restalrig Road to St Mark's Park, and it could become a new walking and cycling path. It would pass behind Meadowbank, with key links at Leith Walk, Easter Road and Abbeyhill, and join up with the existing (and extensive) north Edinburgh path network.

The path would be safer and quieter than cycling on the road. However, the council does not own the line yet, and has been negotiating with Network Rail for several years. Converting it into a path is now expected to cost between £10 million and £15 million.

@@ heading_places
Getting to places

@@ places
The path would make it easier to get around north Edinburgh, and not only for commuters. I'd also expect it to be popular with runners, like the Meadows, given who lives nearby.

For around {meadowbank} people living within cycling distance (8 km) of Meadowbank Sports Centre, the best route there would use the path. For Newhaven Harbour, it is around {newhaven}.

@@ heading_model
Method

@@ model
I added the path to my own version of OpenStreetMap, following the old railway (the Craigentinny and Powderhall Branch). It has 15 entrances, and a link to the north Edinburgh path network at its north-west end. I assume that people can easily get onto the path wherever a street crosses it.

I then found the best route for commutes in the 2022 census, with and without the path, and counted everyone whose best route would use it. I assume that cyclists prefer safer routes, such as cycle lanes and traffic-free paths, and that walkers take the shortest one. For most cyclists the path means little or no detour: at most 300 metres extra on a 3 km journey.

Cyclists will also go out of their way to avoid a hill, so I count each climb as three times the time it takes. This is based on [a GPS study in Portland](https://doi.org/10.1016/j.tra.2012.07.005), and [CycleStreets](https://www.cyclestreets.net/help/journey/routing/) plans routes in a similar way. How much a hill slows people down comes from [a study of commuters in Leeds](https://mcstrmi.org/wp-content/uploads/2024/09/Parkin-and-Rotheram-Paper-on-Cycling-Speed-Manuscript.pdf). The old railway is almost flat, which makes it more attractive.

I count drivers as potential walkers if their commute is 2.7 km or less, and as potential cyclists if it is 6.4 km or less. Seven in ten people who walk or cycle to work travel no further than that.

There are far too many commutes to plot every one, so I use a sample of 100 routes between each pair of neighbourhoods.

@@ heading_numbers
Who would use it

@@ numbers
Around {cycle_commuters} people who already cycle to work would find that the path is their safest route, and would use it twice each weekday, there and back.

Commuting is only part of the picture. Including social and leisure trips, I estimate that there would be around {bikes} trips a day by bike and {foot} on foot. If half of those with a short drive to work nearby switched to walking or cycling, the total would rise to around {switch}.

@@ chart_sections
Potential commutes on the Powderhall path, by section

@@ chart_sections_sub
Trips each weekday, from west to east, including half of the drivers who could switch

@@ heading_roseburn
Compared with the Roseburn Path

@@ roseburn
The Powderhall path would probably be busier than the Roseburn Path. I estimate that it would carry around {powderhall} trips a day, compared with around {roseburn} on the Roseburn Path.

This is mainly because more people live nearby. Around {times} times as many people live within 400 metres of each kilometre of the Powderhall line, and today's commuters would make around {commute_times} times as many walking and cycling trips on it.

I also expect Powderhall to be more popular with runners, so I assume at least three people on foot for every cyclist, compared with {rb_ratio} on the Roseburn Path. Using the Roseburn figure for both, Powderhall would still be busier, at around {same} trips a day.

@@ chart_roseburn
Trips a day on the Powderhall and Roseburn paths

@@ chart_roseburn_sub
Estimated walking and cycling trips of all kinds; the Powderhall path is proposed, the Roseburn Path already exists

@@ heading_limits
Limitations

@@ limits
These are rough figures, and the number of people walking and running is the least certain. The total counts everyone who uses any part of the path. On its busiest stretch there would be around {busy} trips a day, around {busy_bike} of them by bike. For comparison, around 1,600 cyclists a day used Middle Meadow Walk in 2017.

The totals for both paths could be too high. My model puts around {rb_viaduct} cyclists a day on the Roseburn Path near Coltbridge, around twice as many as the counter there recorded in 2023 ([Spokes](http://www.spokes.org.uk/2024/02/roseburn-path-tramline/)).

@@ map_intro
The proposed Powderhall path is shown in yellow. The blue lines show how people would get to it: the thicker the line, the more people.

**Commutes** shows journeys to work, now and if some drivers switched. **Social trips** shows who could reach places such as Meadowbank Sports Centre: click a yellow dot to choose a place.

@@ scaling
The census only covers commuting, so I multiply cycle commutes by {factor} to allow for social and leisure trips. Counts at Picardy Place and on Leith Walk suggest a figure between 1.1 and 1.7. I also assume at least {ratio} people on foot for every cyclist. Counts on nearby paths range from 1.2 to 3.4, and I have chosen a figure towards the top because I expect the path to be popular with runners.
