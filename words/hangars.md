Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
Around 7,100 people want to store their bike in a cycle hangar; there are only around 1,700 spaces

@@ subtitle
Who wants a space, where they live, and how much more demand there could be as hangars spread.

@@ map_link
Hangars, waiting lists and requests, street by street.

@@ finding_want
people who want a spot (my estimate, after adjusting for duplication)

@@ finding_spaces
spaces provided

@@ finding_waiting
on waiting lists for current hangars

@@ finding_requests
requests for a new hangar

@@ intro
In the year to September 2026, demand for spaces in cycle hangars in Edinburgh rose by {increase} ({pct}%). After adjusting for duplication across waiting lists, I estimate that around {want} people want a spot in one, but only around {spaces} spaces are provided.

64% of Edinburgh households live in flats, and the demand for hangar spaces suggests that having nowhere to keep a bike is a barrier to cycling.

@@ heading_trend
Demand and supply over time

@@ trend
The number of spaces has increased slightly, while demand has grown much faster.

@@ heading_ward
Demand by ward

@@ ward
Morningside and Leith Walk each have more than 1,000 people on waiting lists.

@@ heading_limits
Method

@@ limits
Demand is measured as the spaces filled plus the people on waiting lists for existing hangars, as well as those who have made requests for additional hangars. Many people join the lists for more than one nearby hangar, so simply adding the lists together would count them more than once.

To correct for this, I assume that nearby hangars share some of the same people. Where two hangars are within 25 metres of each other, I assume everyone on the shorter list is on both lists. Within 100 metres I assume 75% of the shorter list is on both, and within 200 metres 25%. Beyond that I assume there is no overlap. People on both lists are counted once, split between the two hangars, and hangars recorded at the same spot are combined first.

For 2026, this reduces the waiting lists from {raw} to {adjusted}. Adding the {inuse} spaces filled and the {requests} requests for new hangars, neither of which is adjusted, gives around {want} (the figures are rounded, so they do not add up exactly). The charts and map show spaces filled plus waiting lists before this adjustment.

The council's 2026 figures do not give the capacity of {hangars} hangars, so I assume six spaces each, as almost every hangar had in 2025.

@@ chart_trend
Cycle hangar demand and spaces filled

@@ chart_trend_sub
Spaces filled plus waiting lists, 2016 to 2026

@@ chart_ward
Cycle hangar demand by Edinburgh ward

@@ chart_ward_sub
Spaces filled and waiting list, 2026

@@ map_intro
Red circles show demand at each hangar (spaces filled plus waiting list); blue circles show spaces filled. Switch to see where people have requested a new hangar.

@@ option_now
Current demand

@@ option_latent
Show latent demand

@@ latent_warning
Experimental: an estimate of how demand could grow as more hangars are provided.

@@ key_upper
Latent demand, upper estimate

@@ key_lower
Latent demand, lower estimate

@@ key_provided
Spaces provided now

@@ key_now
Demand now

@@ chart_ward_latent
Latent demand for cycle hangars by Edinburgh ward

@@ chart_ward_latent_sub
Spaces provided, people wanting one now (including requests, adjusted for duplication) and how many could in future, 2026

@@ heading_latent
Latent demand

@@ latent
Demand is much higher where hangars are already on the street, perhaps because seeing one is what makes people consider using it. If that is right, between {lower} and {upper} people living in flats could want a space as hangars become more common across the city. The council tends to put hangars where people ask for them, though, so the direction of causation may be unclear, and the true figure could be below the lower estimate.

@@ latent_method
For each census output area, I count the hangars and the households in flats within 500 metres. Where there is more than one hangar for every 100 of those households, {rate} people want a space for every 100 households. The upper estimate applies that rate to every household in a flat. Like the {want} wanting a space today, it counts people wanting a space, not households. The lower estimate scales it by how much each area cycles to work: {cycle_there}% of people travelling to work cycle in those best supplied areas, against {cycle_all}% for households in flats across the city.

The best supplied areas are a small sample: {areas} output areas with {flats} households in flats. Counting within 300 metres instead gives {lower300} to {upper300}.

