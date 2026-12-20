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

@@ heading_prices
What each power station is paid

@@ prices
These are the power stations that each supply at least 5% of Edinburgh's electricity, or about 10 MW on average, with all the other wind farms together in one row. The price is what each gets per megawatt-hour (MWh), in 2026 prices. A Contract for Difference (CfD) fixes a station's price. If the market price is lower, the station is topped up, and if it is higher, it pays the difference back. The other prices are my estimates of what stations earned on average from November 2025 to November 2026.

@@ note_beatrice
One of the first large offshore wind farms in Scotland, so the technology was still new. The government set its price without bidding.

@@ note_torness
Cheap mainly because most of its power was sold in advance, for less than this year's market price. It has no fixed price or subsidy. It opened in 1988, so there is no new building cost to recover. Due to close in 2030.

@@ note_peterhead
Fully variable. It has no fixed price, so what it gets moves with the price of gas. About £39 of this is a payment for being ready to run when it is needed, such as when the wind drops.

@@ note_moray_west
New wind farm, fully running since April 2025. It sells at the market price for now. CfDs then start on about a third of it: a quarter at about £55 from 2027, and a smaller part at about £80 from 2028.

@@ note_moray_east
Newer wind farm. It won its price at auction, after offshore wind had become much cheaper to build.

@@ note_other_wind
Average for {n} other wind farms, weighted by how much each supplies. They range from about £{low} to £{high}. The two dearest, Hywind and Aberdeen Bay, were test projects (see below). Many of the farms are on an older scheme that pays certificates on top of the market price. The share also includes small wind farms whose price I do not know.

@@ prices_note
"Price agreed" is the year the CfD was won or set. The price for Torness is the average that Centrica, which owns a fifth of it, reported for its share of Britain's nuclear power stations. Many stations sell their power in advance, so what they really earned may differ from the market price. The payment to Peterhead is a fixed amount each year, which I have spread over the power it made.

@@ heading_gap
Why some wind farms cost so much more

@@ gap
Beatrice and Moray East are close together in the Moray Firth, but Beatrice gets £206 per MWh and Moray East £82. The main difference is when and how the prices were set.

Beatrice's contract is from 2014, when offshore wind was still new. The government set the price itself, at £140 in 2012 money, to get early projects built. The [National Audit Office](https://www.nao.org.uk/reports/early-contracts-for-renewable-electricity-2/) criticised those first contracts for being awarded without price competition. Moray East won its contract at auction in 2017, at £57.50 in 2012 money. By then developers had to bid against each other, and offshore wind had become cheaper to build.

Two smaller wind farms cost even more. Hywind, off Peterhead, gets about £370 per MWh, and Aberdeen Bay about £290. Hywind was the world's first floating wind farm when it opened in 2017, with only five turbines. Aberdeen Bay opened in 2018, with 11 turbines, as a place to test new offshore technology. Both are on the older certificate scheme, which gives more certificates to newer technology. Hywind gets 3.5 for each MWh and Aberdeen Bay 2.5, while most onshore wind farms get about one. Each certificate is worth about £77.

None of this makes electricity dearer in Edinburgh than elsewhere. That is true of all electricity, not just wind: there is one market price across Great Britain, and the cost of support is spread across everyone's bills. So being supplied by an expensive or a cheap power station does not change what the city pays. Bills do differ a little between regions, but that is because of the cost of the local network.

@@ heading_upcoming
What is coming next

@@ upcoming
These are the new wind farms of 50 MW or more that are being built or have planning permission, and are likely to contribute to Edinburgh's electricity. I chose them by where they are due to join the grid, as power from those places already reaches the city. It is too early to say how much each would supply, and not all of them will be built.

Where a project joins the grid matters more than how far away it is. Many of these are in the Moray Firth, Moray and Aberdeenshire, because power from there flows south towards Edinburgh.

@@ upcoming_note
"Grid date" is the first year the project is due to have a grid connection, where I could find one. Projects often start later, and Inch Cape expects to be fully running in 2027. The CfD column shows the price in 2026 prices, where a project has one. Approved only means it has planning permission, so many do not have a price yet. Two prices mean two contracts, and most of Inch Cape is on the lower one.

Green Volt's price is about the same as Beatrice's. It is a floating wind farm, and floating wind is now where offshore wind was when Beatrice's price was set.

@@ batteries
There are also {n} battery sites of 50 MW or more within about 50 km of the city that are being built or have planning permission, about {mw} MW in total. Batteries store power rather than generate it, so they are not in the table.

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
National Energy System Operator (Open Data Licence), Elexon BMRS, Low Carbon Contracts Company, Ofgem, SP Energy Networks (CC BY 4.0), Sheffield Solar PV_Live, Carbon Intensity API, Department for Energy Security and Net Zero renewables register, Power Station Dictionary, OpenStreetMap contributors (ODbL), ONS and Scottish Government boundaries. Model and charts: @edtiss.

@@ map_link
Every power station and its share, on a map.

@@ map_intro
Each circle is a source of Edinburgh's electricity, sized by its share.
