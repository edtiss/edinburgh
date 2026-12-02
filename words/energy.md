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
The model works through the year half an hour at a time, in four steps.

1. **Generation.** It takes the recorded output of the larger power stations, and estimates the output of smaller sites such as small wind farms and solar panels.
2. **Demand.** The total used across Scotland is worked out from what was generated and what flowed in or out of the country. I don't have half-hourly figures for every part of the network, so the total is shared between areas in fixed proportions, based on forecasts and, for most of Edinburgh, measured averages.
3. **Flows.** It calculates how power moves from where it is generated to where it is used. Where there is more than one route, the split depends on the electrical properties of each line.
4. **Mix.** Where power from different sources meets at a substation, the model assumes it blends evenly. Following this through to the substations serving Edinburgh gives the city's share.

Electricity from one source can't be told apart from another once it is on the network, so this is an estimate of where Edinburgh's power comes from rather than a measurement. It is unrelated to which supplier or tariff you pay for.

@@ heading_limits
Uncertainty

@@ limits
The model has to make assumptions about how the electricity network is set up. To see how much they matter, I ran it with a number of different assumptions. The ranges near the top of the page show the lowest and highest results.

Nuclear is the least certain figure. It comes mainly from Torness power station in East Lothian, and I have not found any measurements for the power lines next to it. This makes it hard to say how much of its output reaches Edinburgh. For example, if one of those lines is taken out of the model, the estimate for nuclear rises from 13% to 22% (using a sample of days from the year).

Where measurements do exist, from SP Energy Networks, the model is reasonably close to them. This is not a completely independent check, as I used some of the same measurements to adjust the model.

The yearly figures are more reliable than those for any single day.

You may see figures elsewhere showing much more nuclear power in South Scotland. These are calculated in a different way, based mostly on what is generated in the area rather than on where power flows, so they are not directly comparable.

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
