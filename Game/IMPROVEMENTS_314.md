# What changed in HK314

This is an implementation inventory. The checks on this release cover source and package integrity. The outcomes below still need observation in Studio.

## Doors and travel

1. A diagonal approach can use an intermediate point on the axis of the opening.
2. The guide checks both legs of its detour for obstructions.
3. It keeps the original route destination for the arrival check.
4. Door plane tests include a segment ending exactly on the threshold.
5. An approaching walker can request opening from nine studs away when its course crosses the opening.
6. Nearby automatic doors receive service each tick.
7. The leaf has time to open before a renewed move across the threshold.
8. Approach speed is limited near the frame.
9. The automatic closing delay gives a following traveller time to enter.
10. A wider occupancy check protects people in the opening.
11. Movement observations between planning ticks give doorway diagnostics more information.
12. The route cache learns from arrivals.
13. Route reuse checks start proximity and height.
14. Reused routes have a limited age and a bounded entry count.
15. Changed geometry, destination and clearance can invalidate a learned walk.
16. Worn paths confer a 7 percent speed bonus.
17. A further 14 recorded passes can upgrade a path cell to paving.
18. Paved cells get stone detailing and a 24 percent speed bonus over ordinary ground.
19. Footpath wear is included in the saved path data.
20. The world health page shows guides used, walks reused and roads paved.

## Councils and work

21. Village registers expose their specialities and stores to the council.
22. Meeting options include jobs that require collaboration across villages.
23. The chair receives a tally and a proposed beneficiary with the requested outcome.
24. Qwen's structured response choices use the current agenda.
25. A chair's model response is constrained to the vote when a valid vote exists.
26. Each resident can remember their previous proposal.
27. Their next discussion can include what they heard in reply.
28. Explicit partner and beneficiary identities distinguish otherwise similar motions.
29. A well or mill can receive a longer work window than a routine domestic job.
30. Trade votes allow time for an outward and a return trip.
31. The speaker's event memory uses the same deadline as the order.
32. A high council assignment applies to the intended community.
33. A job can specify the particular resident who needs a home.
34. A worker can take responsibility for an open order.
35. The worker reservation expires so an interruption cannot lock the job indefinitely.
36. Workers yield to urgent needs and meeting obligations.
37. A failed approach allows a different worker to try the order.
38. Construction jobs can lead to material gathering before work begins.
39. An obstructed assignment can report the obstacle to the daybook.
40. The gardener check considers access rights and the state of the bed.
41. Sowing also requires seed and suitable soil.
42. Picking needs a ripe crop and room in the basket.
43. The chair can withdraw a stale crop job at signing.
44. An already satisfied building request can be stood down without claiming new work.
45. A withdrawn job does not penalize the elected keeper.
46. An active Hall order can guide a free Varkesh worker.
47. Another Varkesh resident need not duplicate an accepted task.
48. Council credit checks the action and beneficiary rather than just the broad topic.
49. The trading partner must match a specific trade order.
50. Completed orders can go to review before their nominal deadline.
51. A missed order can carry the worker's last report.
52. A finished press discovery no longer triggers a repeat invention order.
53. A mill with enough spare fruit and pantry capacity can receive a pressing order.
54. A well stocked workshop can be inspected in person instead of inventing an impossible repair.
55. A village election considers local trades, the last policy and confidence in the incumbent.
56. Repeated failures can call an early vote.

## Goods and collective building

57. The Fork prepares provisions from surplus fruit.
58. Emberfell supplies timber.
59. Lapis Ford supplies quarried stone.
60. The Hall of Salt supplies rock salt for food.
61. Quotes account for local need, reserves and destination storage.
62. Relations can block a proposed shipment.
63. A surface resident carries a local consignment to the roadhead.
64. Each community has a pair of named working horses with visible loads.
65. The sender gives up the cargo when the horses depart.
66. The pack route joins community roads around the outside of the council hall.
67. The team changes pace in a storm.
68. An unguarded team slows near wolves.
69. A store checks payment again when the horses arrive.
70. A failed exchange sends the original cargo home.
71. A paid return deposits the imported goods at the home gate.
72. A delivered shipment can improve relations.
73. A trading partner can bring a press design home to try.
74. Repeated successful journeys make a road shelter a possible project.
75. A completed station protects nearby teams from travel penalties.
76. New works look for clear, level sites near the village.
77. Other construction avoids reserved public works.
78. A well needs three paid building stages.
79. Rain replenishes a finished well faster.
80. A well can irrigate nearby dry soil from a finite supply.
81. The cider mill has its own foundations, frame and working machinery.
82. A miller converts carried fruit into stored portions.
83. A maker can test a stone counterweight at a workshop.
84. Practice and imported patterns affect the success of that experiment.
85. A successful design increases the yield of later pressings.
86. A player can fund a press with actual building supplies.
87. Its backer can collect a share of every fourth pressing.
88. Repeated strikes can remove a stage of a mill or well.
89. Repair spends materials to restore a stage.

## People and animals

90. Children can study with nearby adults they can see.
91. A parent's trade and continuity with an existing mentor affect the choice.
92. Repeated lessons improve the related skill.
93. An adult can enter the trade learned through qualifying lessons.
94. An estate records an inherited tool's original name and identity.
95. Memorials display the resident's name and profession.
96. An adult child can visit a parent's grave.
97. Accepted estate transfers record the next holder of a tool.
98. A recent death enters the village's information for meetings.
99. Sunforge can help a maker test a press at an energy cost.
100. Moonwell can replenish a low well when the gifted resident is present.
101. Villagers can meet around a finished hearth for supper.
102. At least two guests must be present before provisions are spent.
103. Imported salt improves the meal.
104. A harvest can prompt a seasonal feast.
105. The first winter precipitation can prompt a first-snow gathering.
106. A persistent food shortage can prompt a named appeal to Richard.
107. A stalled project with exhausted local materials can prompt a supply request.
108. A player at the hall can hand over up to three requested units.
109. An appeal can close when the shortage clears.
110. A hungry wolf can steal a ration from an exposed traveller.
111. Village stores can also lose a ration to a wolf.
112. A nearby adult hound can drive a wolf away.
113. Retreat and recovery intervals limit repeated losses.
114. Suitable pasture animals can have young in spring when food permits.
115. Foals, kids and pups retain parent identities and grow before taming.
116. The herd has limits by village and across the world.

## Presentation and inspection

117. Fir, alder, birch, beech and oak vary by position, colour and crown.
118. Residents have individual hair and age tones.
119. Occupation affects headgear, including field hats and helmets.
120. Traders can be recognised by their satchels.
121. Houses have dressed corners, braces, projecting sills and shutter hardware.
122. Gable and pier details distinguish settlements.
123. Workshops have their own trade sign.
124. A well develops stonework, windlass, pail and canopy with its stages.
125. The completed mill has moving sails.
126. Festive decorations appear for special gatherings.
127. The Windows sound service mixes footsteps according to nearby movement.
128. Moving horses feed a separate hoofbeat layer.
129. Nearby hearths supply fire ambience.
130. Settlements have a village ambience layer.
131. The local mixer fades when camera updates cease.
132. Village life shows the live register, worker, news and help request.
133. The daily chronicle records selected events with names and reasons.
134. Day navigation preserves a historical page across a refresh.
135. Observe can focus the camera on the selected pack team.
136. An exact match for the known Studio asset warning adds troubleshooting guidance to Audit.
137. The static checker verifies all four audio headers and the absence of the faulty asset URL.
138. A one-shot read-only native probe lists the visible works, working horses, paving, trees and current council stage.
