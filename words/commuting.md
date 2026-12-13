Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ title
Six in seven car commutes into the city centre are avoidable

@@ subtitle
Who drives into Edinburgh, who could switch, and which roads that traffic uses.

@@ map_link
Commutes to and from every area, and how people travel.

@@ intro
This analysis looks at how people commute into Edinburgh, and how many car journeys could be made another way. It uses the 2022 census, adjusted for changes in working from home since then.

Of some 87,000 car commutes into Edinburgh, around 41,000 could be made by walking, cycling or public transport. Many could be made in more than one way: around 60% of them could be made by bus, 55% by bicycle and 10% by train, and around 7,500 are short enough to walk.

@@ heading_centre
The city centre

@@ middle
Around 86% of the 12,000 car commutes into the city centre could already be made another way. Around two in five of those are made by people who live inside the bypass, so surrounding council areas are not the only source of city centre congestion. Measures aimed at these commuters could work alongside existing incentives. As an illustration, a limited congestion zone stretching from Stockbridge to the Meadows and from Haymarket to Leith Walk, drawn on the map below, could reduce city centre congestion.

@@ heading_long
Commutes with no alternative

@@ after_map
The council aims to cut car mileage in Edinburgh by 30%. Looking at commuting alone, that would be very hard to meet. By my estimate, around 46,000 car commutes into Edinburgh currently have no alternative. They tend to be the long ones, using the bypass, Queensferry Road, the A1 beyond the city and the A702. Even adding theoretical new tram lines, train stations and park and rides, I cannot find a way to move most of them.

@@ chart_waffle
How people commute into Edinburgh, now and if avoidable car commutes switched

@@ chart_waffle_sub
One square is around 500 commuters, by where they live

@@ heading_scenario
The Dutch scenario: if everyone who could walk or cycle did so

@@ scenario
This is illustrative only: a picture of what Edinburgh could look like if everyone who lives close enough to walk or cycle to work did so. Note that some current cyclists are allocated to walking in this model, a result of considerable overlap in the lengths of current walking and cycling commutes. If we had high quality cycle infrastructure, I'd expect more short commutes to be cycled. 

@@ chart_sankey
How people commute into Edinburgh now, and how they could

@@ chart_sankey_sub
Share of commuters, 2024. "Could" assumes people walk if possible, then cycle, then take public transport, and otherwise drive

@@ chart_map
Avoidable car commutes into Edinburgh, by workplace

@@ chart_map_sub
Car commuters by workplace; the dark line is an illustrative congestion zone

@@ chart_roads
Share of Edinburgh car commute traffic that is avoidable, by road

@@ chart_roads_sub
Commuter car traffic, 2024

@@ heading_method
Method

@@ method
The figures come from the 2022 census, which asked where people live, where they work and how they get there. They cover everyone commuting into Edinburgh, updated to 2024 to reflect how many people have returned to the office.

A car commute counts as avoidable if it is short enough to walk or cycle, or if at least one in four people making a similar journey already use public transport.

"Short enough" is based on what people already do. Seven in ten walking commutes are 2.7 km or less, and seven in ten cycling commutes are 6.4 km or less, so car journeys within those distances count. These are the 70th percentiles of current walking and cycling commutes, so the model assumes a reasonable length of commute, not an unusually long one.

Distances follow streets and paths in OpenStreetMap, with walkers taking the shortest route and cyclists preferring safer streets. Between each home area and workplace area I measure ten sample journeys: ten homes in the home area, each paired with one of ten workplaces in the workplace area. If six are short enough, 60% of the people making that commute are counted. To check that ten is enough, I routed 500 of these commutes with all 100 combinations of the ten homes and ten workplaces. For three quarters of them the answer was exactly the same, and for 97% it was within 10 percentage points.

The Dutch scenario chart applies the same rules to everyone, however they travel now. People walk if they can, then cycle, then take public transport, and otherwise drive.

For the road chart, each car commute is placed on the quickest main-road route between home and work. The illustrative congestion zone covers the central areas where most car commuters could switch, with its edge following main roads.

Routing every walking and cycling journey along streets made only a marginal difference to the results compared with straight-line distances between census areas.

@@ map_intro
Commutes to and from each area, from the 2022 census adjusted to 2024.

@@ wards_title
How people get to work, by ward

@@ wards_subtitle
Method of travel to work for each Edinburgh council ward, by where people live and where they work, Scotland's Census 2022.

@@ wards_intro
{from_total} people who live in Edinburgh travel to work, {from_drive} of them by driving. {to_total} people travel to workplaces in Edinburgh, {to_drive} of them driving. The most workplaces are in {to_top} ward ({to_top_n} people), and the most commuters live in {from_top} ({from_top_n}). Use the drop-down to switch between where people live and where they work.

@@ wards_note
The census was taken in March 2022, when many people were still working from home, and people who mainly work from home are left out. Unlike the main commuting page, these figures are not adjusted to 2024. People with no fixed place of work are also left out. "Where people live" counts Edinburgh residents wherever they work; "where people work" counts everyone working in Edinburgh, wherever they live. The census publishes these counts for intermediate zones, so each zone is placed in the ward that holds most of its data zones and the ward figures are approximate. Passengers include taxis; train includes the tram.

@@ wards_link
Results by council ward are on their own page: [how people get to work, by ward](wards.qmd).

@@ wards_pick
Show wards by

@@ wards_view_from
Where people live (home ward)

@@ wards_view_to
Where people work (workplace ward)

@@ chart_wards_from
How people get to work, by the ward they live in

@@ chart_wards_to
How people get to work, by the ward they work in

@@ chart_wards_sub
Number of people who travel to work, 2022 census; people who mainly work from home are left out

