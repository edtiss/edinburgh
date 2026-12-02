Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ title
Energy

@@ subtitle
Where Edinburgh's electricity comes from, and what generates it.

@@ status
This model is a work in progress. The figures are estimates, not measurements, and Torness's share of Edinburgh's supply cannot yet be verified.

@@ inspired
The map here was inspired by Robin Hawkes' [energy maps](https://renewables-map.robinhawkes.com/) and built with the same principles. For the picture across Great Britain, see Kate Morley's [National Grid: Live](https://grid.iamkate.com/).

@@ intro
I estimate that wind supplied {wind}% of Edinburgh's electricity in the 12 months to 18 November 2026, with nuclear supplying {nuclear}% and gas {gas}%.

@@ finding_wind
wind (range {range} in checks)

@@ finding_nuclear
nuclear (range {range} in checks)

@@ finding_gas
gas (range {range} in checks)

@@ chart_source
What generates Edinburgh's electricity

@@ chart_source_sub
Estimated share, 12 months to 18 November 2026

@@ chart_place
Where Edinburgh's electricity comes from

@@ chart_place_sub
Estimated share by place of generation, 12 months to 18 November 2026

@@ heading_method
How it is estimated

@@ method
The model traces electricity across Scotland's high-voltage network, half hour by half hour. It uses power station output and estimated demand to calculate the flow on each line, and assumes that power leaving a substation has the same mix as the power entering it. This is a way of apportioning the totals: individual electrons cannot be traced, and the results say nothing about who buys what.

@@ heading_limits
Uncertainty

@@ limits
I ran the model 38 times, changing one assumption each time, and the ranges show how far the results move. The largest uncertainty is around Torness: switching off one nearby line raises nuclear from 13% to 22%, and there are no measurements for those lines. Elsewhere the model agrees reasonably well with SP Energy Networks' measurements, although some settings were tuned using part of that data. Figures for single days are much less certain than the yearly average. Published figures for South Scotland show far more nuclear, but they measure something different.

@@ heading_next
Still to come

@@ next
I plan to add live figures, and gas and water if the data is available.

@@ sources
National Energy System Operator (Open Data Licence), Elexon BMRS, SP Energy Networks (CC BY 4.0), Sheffield Solar PV_Live, Carbon Intensity API, Department for Energy Security and Net Zero renewables register, Power Station Dictionary, OpenStreetMap contributors (ODbL), ONS and Scottish Government boundaries. Model and charts: @edtiss.

@@ map_link
Every power station and its share, on a map.

@@ map_intro
Each circle is a source of Edinburgh's electricity, sized by its share.
