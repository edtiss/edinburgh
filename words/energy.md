Change any wording you like. Each piece starts with a line beginning @@ . Leave those lines as they are.
Save, then double-click "Publish my words".

@@ title
Wind supplies most of Edinburgh's electricity

@@ subtitle
Estimated from how electricity flows through the grid to Edinburgh from power stations and wind farms.

@@ status
This model is a work in progress. The figures are estimates, not measurements, and the figures for nuclear power are particularly uncertain.

@@ status_short
These are estimates, not measurements, and the share from nuclear is particularly uncertain.

@@ inspired
The analysis here was inspired by Robin Hawkes' [energy maps](https://renewables-map.robinhawkes.com/) and Kate Morley's [National Grid: Live](https://grid.iamkate.com/).

@@ intro
I estimate that wind supplied {wind}% of Edinburgh's electricity in the 12 months to 18 November 2026, with nuclear supplying {nuclear}% and gas {gas}%.

@@ chart_source
What generates Edinburgh's electricity

@@ chart_source_sub
Estimated share, 12 months to 18 November 2026

@@ heading_prices
How much power from each source costs

@@ prices
These are the power stations that each supply at least 5% of Edinburgh's electricity. The price is what each source gets per megawatt-hour (MWh) of electricity, in 2026 prices. Some power sources have a Contract for Difference (CfD), which in effect fixes the price of energy supplied to the grid; others are variable and depend on the demand and supply of electricity over short periods, and these are presented as an average.

@@ note_beatrice
The first large offshore wind farm in Scotland. The price set for Beatrice was unusually high and not subject to an auction, representing the risk that the developer took on with a novel technology. We still bear that cost today.

@@ note_torness
Cheap mainly because most of its power was sold into the grid in advance, for less than this year's market price. It has no fixed price or subsidy, with the station due to close in 2030.

@@ note_peterhead
Fully variable. The price here moves with the price of gas. However, this includes an additional cost worth about £39 per MWh which takes into account Peterhead’s standby overheads, as it waits to plug the gap when the wind drops.

@@ note_moray_west
New wind farm, fully operational since April 2025. It sells at the market price for now. CfDs then start on about a third of output in coming years: a quarter at about £55 from 2027, and the rest at about £80 from 2028.

@@ note_moray_east
New wind farm, fully operational since April 2022. Its CfD is set at £82.

@@ note_other_wind
Average for {n} other wind farms, weighted by how much each supplies. They range from about £{low} to £{high}. The two most expensive, Hywind and Aberdeen Bay, were test projects. Many of these farms are on an older scheme that isn’t based on CfDs.

@@ prices_note
"Price agreed" is the year the CfD was won or set. The price for Torness is the average that Centrica, which owns a fifth of it, reported for its share of Britain's nuclear power stations. Many stations sell their power in advance, so what they really earned may differ from the market price. The additional payment to Peterhead is a fixed amount each year, which I have spread over the power it made.

@@ heading_gap
Why some wind farms cost so much more

@@ gap
Beatrice and Moray East are close together in the Moray Firth, but Beatrice gets £206 per MWh and Moray East £82. The main difference is when and how the prices were set.

Beatrice's contract is from 2014, when offshore wind was still new. The UK government set the price at £140 in 2012 prices to get early projects moving. The [National Audit Office](https://www.nao.org.uk/reports/early-contracts-for-renewable-electricity-2/) criticised those first contracts for being awarded without price competition. Moray East won its contract at auction in 2017, at £57.50 in 2012 money. By then developers had to bid against each other, and offshore wind had become cheaper to build.

Two smaller wind farms cost even more. Hywind, off Peterhead, gets about £370 per MWh, and Aberdeen Bay about £290. Hywind was the world's first floating wind farm when it opened in 2017, with only five turbines. Aberdeen Bay opened in 2018, with 11 turbines, as a place to test new offshore technology.

None of this makes electricity more or less expensive in Edinburgh than elsewhere: there is one market price across Great Britain, and the cost of support is spread across everyone's bills. However, if the energy market were to move to a nodal or regional system, these prices would become important.

@@ heading_upcoming
What could power Edinburgh in the future

@@ upcoming
Below are the new generators of 50 MW or more that are being built or have planning permission, and are likely to contribute to Edinburgh's electricity in the future. It is too early to say how much each would supply, and not all of them will be built.

Where a project joins the grid matters more than how far away it is. Many of these new developments are in the Moray Firth, Moray and Aberdeenshire, and on current distribution patterns it’s likely that this power will flow to the central belt rather than be used in the north of Scotland.

@@ upcoming_note
"Grid date" is the first year the project is due to have a grid connection, where I could find one. Projects often start later: Inch Cape expects to be fully running in 2027.

Green Volt's price is about the same as Beatrice's. It is a floating wind farm, and floating wind is now where offshore wind was when Beatrice's price was set in terms of development of the technology.

@@ batteries
There are also {n} battery sites, large and small, within about 50 km of the city that are being built or have planning permission, about {mw} MW in total. Batteries store power rather than generate it, so they are not included in the table as that would double-count the energy being generated. If they can each run for two hours, which is typical, total storage would be about {mwh} MWh - enough to power Edinburgh for more than two days.

@@ heading_method
Method

@@ method
The model works through the year half an hour at a time, in four steps.

1. **Generation.** It finds the recorded output of larger power stations, and estimates the output of smaller ones such as small wind farms and solar panels.
2. **Demand and Supply.** It works out how much electricity Scotland used by comparing how much was generated and how much was sent to or received from elsewhere. I don't have half-hourly figures for every area, so some of this is estimated.
3. **Routes.** It then estimates how much power travels along each major power line to reach the places using it. Where there are several routes from A to B, I assume the power uses all of them up to capacity, with the most direct carrying the most power.
4. **Mix.** Substations are the junctions where power lines meet. The model assumes that power from different sources mixes evenly there, so every line leaving a substation carries the same blend of energy as entered it.

This method can also be misleading at a GB level: when the wind does not blow, Torness nuclear power station is likely to supply more of Edinburgh's power, meaning that other areas, such as the north-east of England, may then rely more on gas.

@@ heading_limits
Limitations

@@ limits
The model has to make assumptions about how the electricity network is set up. To see how much those assumptions matter, I ran it with several different scenarios. Across those scenarios, wind supplied {wind}, nuclear {nuclear} and gas {gas}.

Energy from nuclear is the least certain figure. There is no way to accurately measure the power that comes to Edinburgh from Torness power station in East Lothian. It could be anything from {nuclear}.

Where measurements do exist, the model does a decent job of matching them. The yearly figures are more reliable than those for any single day, and so I have only presented a 12-month average.

You may see figures elsewhere showing much more nuclear power in southern Scotland. Those are based on what is generated, whereas my model tries to follow where the power is consumed.

@@ heading_next
Still to come

@@ next
Next, I plan to add live figures and, if suitable data becomes available, the gas and water supply to Edinburgh. 

@@ sources
National Energy System Operator (Open Data Licence), Elexon BMRS, Low Carbon Contracts Company, Ofgem, SP Energy Networks (CC BY 4.0), Sheffield Solar PV_Live, Carbon Intensity API, Department for Energy Security and Net Zero renewables register, Power Station Dictionary, OpenStreetMap contributors (ODbL), ONS and Scottish Government boundaries. Model and charts: @edtiss.

@@ map_link
How energy flows into Edinburgh

@@ map_intro
Each circle is a source of Edinburgh's electricity, sized by its share of supply.
