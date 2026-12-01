Change any wording you like. Keep the words in {curly brackets}: they are replaced with the latest numbers.
Each piece starts with a line beginning @@ . Leave those lines as they are. Save, then double-click "Publish my words".

@@ title
How comfortable are Edinburgh's cycle paths?

@@ subtitle
The surface of Edinburgh's cycle paths, measured with a phone on the handlebars.

@@ map_link
Every 20 m of the paths I rode, coloured by how uncomfortable the surface is.

@@ intro
Cycling down Leith Walk's cycle lane, I realised I was having a deeply unpleasant time, and it was the surface. That seemed worth quantifying, so I rode {km} km of Edinburgh's cycle paths and quiet streets with a phone logging its accelerometer, and scored every 20 m.

Each stretch is rated against McKelvie Parade, the new path beside Lower Granton Road, which I treat as the benchmark for a good surface. {same}% of the distance is as comfortable as McKelvie Parade, and {worse}% is fairly uncomfortable or worse.

I first wrote about this in [Paths for posteriors](https://medium.com/@edward.tissiman/paths-for-posteriors-1b1eb401909c).

@@ heading_paths
Path by path

@@ paths_intro
Paths are listed roughest first. The comfort rating is the typical rating along the path.

@@ heading_method
Method

@@ method
I used a Google Pixel phone in a Quad Lock mount and the Physics Toolbox app, recording linear acceleration and GPS position about 50 times a second. The phone was in the same mount on every ride, so its vertical direction is the same in every file. I took the vertical acceleration and weighted it by frequency using the ISO 2631-1 vertical curve, which counts the vibration frequencies people find most uncomfortable more heavily. Each 20 m stretch is scored by the root mean square of that weighted vibration. Stretches below 10 km/h, and stretches where the phone stopped logging, are left out. Faster riding is bumpier, so every score is adjusted to 20 km/h, using how scores change with speed on stretches I rode more than once.

@@ comfort
The six comfort ratings come from the ISO 2631-1 comfort bands, whose edges are fixed multiples of one another. The standard is written for vibration through a seat, and a phone on the handlebars shakes far more, so I anchored the bands on McKelvie Parade, a newly laid path. A stretch is "not uncomfortable" if it is as smooth as 90% of McKelvie Parade, and each rating after that is a step rougher. The ratings say how much rougher a path is than McKelvie Parade, not how a rider would rate it.

@@ names
Path names are mine, checked against the street names in OpenStreetMap. Rides on the same path are combined. The Roseburn link is left out because the path has deteriorated since I recorded it.

@@ caveat
My phone isn't the best measurement tool, and these ratings are indicative only.

@@ map_intro
Every 20 m of the paths I rode, coloured by how uncomfortable the surface is compared with McKelvie Parade. Click a stretch to see its path.

@@ map_note
Each dot is a 20 m stretch. Paths ridden more than once are shown for each ride.

@@ sources
Recordings: my own, October 2024. Path names: OpenStreetMap contributors (ODbL). Map background: Esri light and dark grey canvas.
