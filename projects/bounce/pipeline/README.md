# Path surfaces: how the data is made

1. Raw phone recordings (Physics Toolbox CSVs) are in `R code/on GitHub/bounce` (not in this repository).
2. `01_ingest.R` turns each ride into 20 m stretches: vertical acceleration, ISO 2631-1 weighting, RMS per stretch.
3. `02_score.R` adjusts for speed (to 20 km/h), names the routes, sets the smooth / bumpy / rough cutoffs and the comfort bands from McKelvie Parade.
4. `export.R` writes `projects/bounce/data/segments.csv` and `cutoffs.csv`, which the page and map read.
5. `thumbnail.R` draws the light and dark thumbnails.

The Roseburn link ride (`new(1)`) is left out because the path has deteriorated since it was recorded. Where a ride was recorded twice, the "(1)" recording is used (leam, lw s, lw road, wol).

Rides left out: `new(1)` (Roseburn link, deteriorated since). Where a ride was recorded twice the "(1)" recording is used (leam, lw s, lw road, wol). Where several rides cover the same ground one is used: qr 2 (not qr 1 or qr meadow), black2 (not black1), war (not war tunnel). Restalrig Railway Path joins two rides end to end (ll and rest).
