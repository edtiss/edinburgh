Wording for the Clusters page and its map page. Each piece starts with "@@ name"; {curly} words are filled in with numbers.

@@ title
Clusters

@@ subtitle
Edinburgh's small areas sorted by how people live and get around.

@@ experimental
Experimental. These clusters are a way of seeing patterns, not rules. The city changes gradually from one kind of area to the next, so the edges between clusters are soft.

@@ intro
If you sort Edinburgh's census data zones by how people live and get around, a few clusters show up. A cluster is a set of areas that look alike on car ownership, tenure, house type, how people get to work, jobs, cycle hangar requests, collisions, low traffic streets and what is within a short walk. The interesting part is what separates them.

@@ map_link
[Explore the map](map.qmd), with two to five clusters and every small area.

@@ heading_three
Three clusters

@@ three
The clearest picture is three clusters.

@@ tenement
**Tenement.** Flats, often with no car, and a short walk to most things. This is also where households ask for cycle hangars, which points to a lot of latent demand for cycling. For example {places}.

@@ bus
**Bus-reliant.** About as likely to be without a car as the tenements, but with less on the doorstep, so the bus does more of the work. Social renting is much more common. For example {places}.

@@ suburbia
**Car suburbia.** Houses, cars and driving to work. The most low traffic streets, mostly because of how the streets were laid out, but the least within a short walk. For example {places}.

@@ table_note
Shares of households, except travel to work, which is of people who travel to work. Jobs are people travelling to work in the area.

@@ heading_more
Four and five clusters

@@ more
Each number of clusters is worked out from scratch. With four, the tenements split into **central tenements** (around the Old Town, Tollcross and Marchmont) and **tenement commuters** (such as Stockbridge, Broughton and Pilrig). With five, a group of **inner-ring owners** appears: mostly owner-occupiers, who cycle to work more than any other cluster.

@@ heading_sites
Jobs sites and the city centre

@@ sites
Nine small areas that look like business parks, hospitals and campuses are left out of the clustering, because few people live in them. The city centre's households are clustered like everyone else, and its jobs are shown on the map as a pale circle.

@@ heading_firm
How far to trust it

@@ firm
Two and three clusters come out the same way when the areas are resampled. Four and five are less firm. No number of clusters separates the city cleanly: on a measure where 1 is perfectly separate, three clusters score {sil}.

@@ heading_method
Method

@@ method
**Areas.** 644 census data zones are clustered; nine jobs sites are left out.

**Measures.** Car-free households, social and private renting, flats, how people get to work, workers per resident and jobs in the wider area (all Scotland's Census 2022); cycle hangar requests; the cost of injury collisions; households on low traffic streets and with everyday needs within a 10-minute walk.

**Clustering.** Each number of clusters is a separate k-means run on the standardised measures. A cluster is described by what stands out about it compared with the rest of the city. The names are my own shorthand.

**Limits.** The census was taken in March 2022, when more people than usual worked from home. Travel to work leaves out school, shopping and leisure trips. Each cluster is an average, not a description of every household. "Wannabe cyclists" means households asking for a cycle hangar space, some of whom already cycle. Requests also reflect where hangars are known about. Jobs are counted for wider areas and shared out, so are rough. Area edges on the map are approximate, and the jobs sites have not been checked on the ground.
