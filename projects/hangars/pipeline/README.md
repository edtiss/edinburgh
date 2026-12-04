# Hangars pipeline

`hangars.R` is the original script: it reads the council's Freedom of Information files (hangar lists
for 2024, 2025 and 2026, requests by postcode), joins them across years, adjusts for overlap between nearby
hangars, and draws the maps. The tidy tables the website page uses are in `../data/`. The council files and the
ONS postcode lookup are not stored here.

`latent_demand.R` makes the tables behind the latent demand option on the demand charts (`../data/latent_*.csv`): the rate of demand where
hangars are densest today, applied to every household in a flat, with a lower figure weighted by cycling to work.
