Change any wording you like. Keep anything in {curly brackets}: it is replaced with the numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are.

@@ title
Cycling wins

@@ subtitle
For short trips in central Edinburgh, a bicycle is quicker than the bus.

@@ data_line
Data: 8 to 18 December 2026, 2022 census and December 2026 timetables

@@ warning
Experimental, from nine weekdays of data. Bus positions come from a live feed which the council says is run by Lothian Buses, and the bicycle uses a typical speed, adjusted for hills. This is not an official release.

@@ map_link
Would a bicycle win on your street?

@@ finding_bike
minutes to cycle three miles, at any time of day, hills included

@@ finding_bus
minutes on the bus in the evening rush hour

@@ intro
Buses in the middle of Edinburgh average only around {mph} mph in the evening rush hour, including stops. A bicycle can pass the queue, get to the front at the lights, and does not have to pull in at every stop.

@@ chart_hours
A bicycle beats the bus all day

@@ chart_hours_sub
Minutes to travel three miles across central Edinburgh on a weekday, by hour

@@ hours
The gap is widest between 3 and 6pm. Late at night the bus takes around {night} minutes, so the two are nearly level.

@@ map_para
At peak times, a bicycle is quicker on around {share} of central roads with a bus route. Across the whole city it is around {city}, as buses move faster further out.

@@ heading_door
Door to door

@@ door
That only counts time on the bus. Most people also have to walk to a stop, wait, and walk at the other end. For bus commutes of up to four miles into the centre, that comes to around {bus} minutes: {walk} walking, {wait} waiting and {ride} on the bus. Cycling the same trip takes around {bicycle}.

@@ chart_door
Cycling takes around half as long as the bus

@@ chart_door_sub
Minutes from home to work in central Edinburgh in the morning peak, by length of the trip

@@ ride
A bicycle is quicker door to door on almost every one of these trips. On around {share} of them, cycling the whole way is quicker than the bus ride alone.

@@ heading_method
Method

@@ method
**Buses.** Buses report where they are around every 30 seconds. I use that to work out their average speed by hour and for each 100 metres of road, including time at stops and lights. Buses parked for more than three minutes are left out. On the map, peak is 7.30 to 9.30am and 4 to 6.30pm, and all day is 7am to 10pm.

**Bicycles.** I use 10 mph on the flat, all day. A [study of cyclists' GPS tracks](https://arxiv.org/pdf/2406.10069) found that most average 9 to 11 mph, including stops.

**Hills.** Street slopes come from a Scottish Government laser survey of ground height, with a height every 8 metres. A [GPS study of commuters in Leeds](https://mcstrmi.org/wp-content/uploads/2024/09/Parkin-and-Rotheram-Paper-on-Cycling-Speed-Manuscript.pdf) found that each 1% of climb slowed them by around 7%, and each 1% down sped them up by around 4%. I apply the same changes here. The chart by hour and the map average going up and coming down, because the bus speeds cover both directions. Hills add around a minute to three miles in the centre.

**Door to door.** I take real pairs of home and work areas from the 2022 census where people take the bus into the centre, with ten sample trips for each pair. Bus times come from the timetable for 7.30 to 9.30am. I use the quickest direct bus, which covers 98% of these commuters. People walk at 3 mph and wait for half the gap between buses, but never more than five minutes. Cyclists go by quieter streets and paths where they can, and avoid the worst climbs: each climb counts for three times the time it costs, close to what [CycleStreets](https://www.cyclestreets.net/help/journey/routing/) does. Trips that are quicker on foot are left out.

I also tried a slower cyclist, at 8 mph with three minutes to lock up. They were still quicker on around {hard} of trips of up to four miles.

**Central Edinburgh.** Bus timetables allow extra time where buses are usually held up. I take the smallest area that holds 40% of that extra time, around {sqkm} square kilometres. I also tried nine other areas, from {small} to {large} square kilometres, and the bicycle was quicker at rush hour in all of them.

@@ heading_limits
Limitations

@@ limits
- Quicker is not always better. The bus is dry, needs no effort, and works for people who cannot cycle or do not feel safe doing so.
- The cycling speeds are not from Edinburgh. The Leeds study followed only 16 people, mostly experienced, so hills may slow other people down more.
- A steep climb can put people off, even when it is quicker.
- Trips that need a change of bus are only counted if there is also a direct one.
- Nine weekdays in December may not be typical of the rest of the year.

@@ map_intro
Where a bicycle is quicker than the bus, including the bus's time at stops. The bicycle does 10 mph on the flat, adjusted for hills. Experimental, from nine weekdays of bus positions, from a live feed which the council says is run by Lothian Buses.
