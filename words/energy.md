Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ title
Wind supplies most of Edinburgh's electricity

@@ subtitle
Estimated from how electricity flows through the grid, half an hour at a time.

@@ status
This model is a work in progress. The figures are estimates, not measurements, and the share from nuclear is the least certain.

@@ inspired
The analysis here was inspired by Robin Hawkes' [energy maps](https://renewables-map.robinhawkes.com/) and Kate Morley's [National Grid: Live](https://grid.iamkate.com/).

@@ intro
I estimate that wind supplied {wind}% of Edinburgh's electricity in the 12 months to 18 November 2026, with nuclear supplying {nuclear}% and gas {gas}%.

@@ finding_wind
wind (range {range} when assumptions are changed)

@@ finding_nuclear
nuclear (range {range} when assumptions are changed)

@@ finding_gas
gas (range {range} when assumptions are changed)

@@ chart_source
What generates Edinburgh's electricity

@@ chart_source_sub
Estimated share, 12 months to 18 November 2026

@@ chart_place
Where Edinburgh's electricity comes from

@@ chart_place_sub
Estimated share by place of generation, 12 months to 18 November 2026

@@ heading_method
Method

@@ method
The model works through the year half an hour at a time, in four steps.

1. **Generation.** It uses the recorded output of larger power stations, and estimates the output of smaller ones, such as small wind farms and solar panels.
2. **Demand.** It works out how much electricity Scotland used, from how much was generated and how much was sent to or received from elsewhere. I don't have half-hourly figures for every area, so some of this is estimated. 
3. **Routes.** It then estimates how much power travels along each major power line to reach the places using it. Where there are several routes from A to B, I assume the power uses all of them, with the easiest (usually the most direct) carrying the most.
4. **Mix.** Substations are the junctions where power lines meet. The model assumes that power from different sources mixes evenly there, so every line leaving a substation carries the same blend of energy. Following this through to the substations that supply Edinburgh gives the city's mix, with the busier substations counting for more.

Once on the network, electricity from one source can't be told apart from any other. So this is an estimate of where Edinburgh's power comes from, not a measurement. It can also be misleading at a GB level: when the wind does not blow, Torness nuclear power station is likely to supply more of Edinburgh's power, but other areas, such as north-east England, may then rely more on gas. So whether Edinburgh's electricity counts as green depends partly on whether you look at the city on its own or at Great Britain as a whole. 

@@ heading_limits
Limitations

@@ limits
The model has to make assumptions about how the electricity network is set up. To see how much those assumptions matter, I ran it with a number of different scenarios. The ranges near the top of the page show the lowest and highest results.

Nuclear is the least certain figure. It comes from Torness power station in East Lothian, and I have not found any measurements for the power lines next to it. This makes it hard to say how much of its output reaches Edinburgh. For example, if the model is run as though one of the lines next to Torness were switched off, the estimate for nuclear rises from 13% to 22% (using a sample of days from the year).

Where measurements do exist, from SP Energy Networks, the model is reasonably close to them. This is not a completely independent check, as I used some of the same measurements to adjust the model.

The yearly figures are more reliable than those for any single day, and so I have only presented a 12-month average.

You may see figures elsewhere showing much more nuclear power in southern Scotland. Those are based on what is generated, whereas my model tries to follow where the power is consumed. 

@@ heading_next
Still to come

@@ next
Next, I plan to add live figures and, if suitable data becomes available, the gas and water supply to Edinburgh. 

@@ sources
National Energy System Operator (Open Data Licence), Elexon BMRS, SP Energy Networks (CC BY 4.0), Sheffield Solar PV_Live, Carbon Intensity API, Department for Energy Security and Net Zero renewables register, Power Station Dictionary, OpenStreetMap contributors (ODbL), ONS and Scottish Government boundaries. Model and charts: @edtiss.

@@ map_link
Every power station and its share, on a map.

@@ map_intro
Each circle is a source of Edinburgh's electricity, sized by its share.
