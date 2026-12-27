# HeelKawn 313  /  183 changes from the HK311 tick-one hotfix

This list counts player, simulation and operator changes. Test cases, build scripts, version labels and documentation are excluded. Source references under each heading point to the corresponding modules in Complete_Embedded_Source or the Game folder. CHANGES_313.patch contains the source differences.

## Horse movement and riding

*Beasts, NPCAnimate, HeelKawnWorld*

1. Finish drawing each animal at its grazing spot before adding its model to the world, avoiding a first frame at the origin.
2. Stream the connected pieces of each pasture animal together as an atomic model.
3. Remove the periodic replacement foal that could appear while an observer watched a paddock.
4. Map older horse entitlements to an existing unclaimed horse in the world, keeping the animal at its own position.
5. Require a horse to come within 1.35 studs before the rider climbs on. The old limit allowed a nine-stud snap.
6. Let a nearby player request a mount while the horse covers the last few steps at walking speed.
7. Cancel an outstanding pickup on a second request and tell the horse to wait.
8. Expire an unanswered pickup after five seconds or when the rider moves out of range.
9. Keep ordinary grazing from taking over while the horse is approaching the rider.
10. Check the actual animal species and the rider’s current mount before starting another ride.
11. Give the rider a seated height at the saddle using the character’s existing root joint.
12. Pose the hips astride the saddle and bring the shoulders forward to hold the reins.
13. Suspend ordinary NPC walk animation while a saddle pose is active.
14. Restore each surviving joint’s original transform when the ride ends.
15. Drop the old mount when a character body or root part is replaced.
16. End the ride if the keeper changes, death is pending, or a bed session starts.
17. Catch sudden horizontal relocations using the elapsed time and a much smaller minimum jump threshold.
18. Catch abrupt vertical relocations as a separate dismount condition.
19. Leave the animal at its last valid position on an unexpected jump and notify the rider.
20. Stop riding over an unsupported bank and explain that a bridge is needed.
21. Stop the horse at a tunnel descent and tell the rider where it is waiting.
22. Use a gradual turn toward the rider’s facing direction, including when turning in place.
23. Delay another NPC mount for three seconds after release to prevent rapid cycling.
24. Use the direct route destination when deciding whether a long trip warrants a horse.
25. Require a current movement command before an NPC mounts, avoiding a ride on a stale goal.
26. Make the NPC’s horse close the last gap at a catch-up pace instead of stopping four studs away.
27. Respect a wait order when evaluating an NPC’s long journey.
28. Attempt to restore a saved ride only when the real keeper and horse are together. Otherwise the horse waits.
29. Avoid evaluating the same candidate ground step twice when a roaming animal changes course.

## Trust and animal care

*Beasts, HeelKawnWorld, LivingFocus*

30. Give each newly registered animal an unused personal name across the herd.
31. Keep the animal’s name visible while it is wild and when it starts trusting someone.
32. Show who is feeding a wild animal while that bond is forming.
33. Reserve the feeding opportunity for that person for forty seconds after each successful offering.
34. Retain the time of the last feeding across a checkpoint so reloading cannot skip the eating interval.
35. Keep the herd’s elapsed time across a restart for feeding, trust and coat timers.
36. Require a reachable height for hand feeding and brushing, preventing interactions from another floor.
37. Check for solid obstructions between the handler and the animal at interaction time.
38. Ignore prompts from a stale player character or while the world is saving, paused at title or in a failed tick.
39. Require the rider to dismount before offering food to another animal.
40. Hide the conflicting wait prompt while the horse has a rider.
41. Clear scent tracking, pending pickups and summons when the keeper gives the wait command.
42. Stop a hound on arrival at the berry patch and tell the keeper it has arrived.
43. Stop a hound following an expired scent instead of carrying on toward the old spot.
44. Keep a wild animal of each species in each village available to the player when NPCs feed animals.
45. Require a food reserve before an NPC spends berries or food in a chance encounter.
46. Add a voluntary pasture visit for settled residents with sufficient food and energy.
47. Prefer a partially earned bond when choosing which horse to approach.
48. Limit a planned visit to a local paddock and a reachable search radius.
49. Use the ordinary movement planner to follow the selected horse on foot.
50. Stop a visit if the horse has been claimed, the caretaker needs food or the route takes too long.
51. Prevent chance feeding from spending berries on another animal during a planned visit.
52. Record a successful bond in the resident’s experience and in the world’s activity history.

## Hill goats and pasture art

*Beasts, Township*

53. Introduce two hill goats at each of the three surface villages.
54. Seed goats only once per world, including when opening an earlier herd without goats.
55. Give the six goats distinct names and three natural coat colours.
56. Build the goat silhouette with horns, beard, hooves and a separate fleece.
57. Give goats their own stride, grazing posture, follow distance and turning movement.
58. Allow a goat to bond with a keeper through three successful berry offerings.
59. Add a brush action that gives the keeper two fiber from a grown coat.
60. Refuse brushing if the pack lacks capacity, preserving the fleece.
61. Remove the visible fleece after a successful brushing and restore it after two active minutes.
62. Restore the regrowth deadline when returning to the world.
63. Let a resident low on fiber brush their own nearby goat when it is ready.
64. Give tame goats a collar and metal bell distinguishable from the wild herd.
65. Add a fabric saddle blanket, straps and metal stirrups to village horses.
66. Add a bridle and facial markings to make the horse’s head easier to read at close range.
67. Show riding and handling gear only once a keeper has earned the animal’s trust.
68. Place a timber water trough with iron bands and a water surface at each village pasture.

## Roads, halls and conversation

*Conclave, CreatorBoard, ResidentMind*

69. Save the position and heading of each of the four council road horses independently of its delegate.
70. Remember which end of its route an unmounted courier was travelling to across a save.
71. Clear the old rail destination on arrival or takeover by a mounted delegate.
72. Require the courier to close to the traveller’s stirrup before the traveller rides on.
73. Retain a horizontal facing direction for a seated or walking delegate when a route changes height.
74. Guard against an undefined look direction when a courier reaches a stationary rider.
75. Give each courier a settlement name and saddle cloth in its community’s colours.
76. Show the speaker’s familiar name above the table instead of their numbered simulation identity.
77. Give speech more room on the in-world panel and shorten long previews on a sentence or word boundary.
78. Leave fifteen simulation ticks between ordinary turns so the previous statement can be read.
79. Allow the chair a separate twelve-tick writing interval.
80. Clear the speech panels as the chair leaves the table for the desk.
81. Retain the settlement register used by each speaker so later decisions can be checked against the right village.
82. Link local replies to a meaningful extract of the previous statement with a Unicode-safe limit.
83. Let a local speaker respond to an earlier model reply without claiming to know an unrecorded plan.
84. Use different advice for successive speakers backing the same local job.
85. Allow a delegate to give precedence to a neighbour’s more urgent problem.
86. Let a speaker support the same priority while proposing a different local solution.
87. Let a dissenting speaker identify the proposal they would delay and the alternative they prefer.
88. Use a resident’s occupation and earlier experience when ranking proposals.
89. Reconsider a repeated unsuccessful job and respond to Richard’s request for another approach.
90. Distinguish the number supporting a priority from the people backing the specific proposal.
91. Choose between projects in the winning category by support, then by urgency.
92. Explain a tied vote in the chair’s letter.
93. Name a dissenting speaker and the alternative left for later.
94. Use the winning settlement and real task in the opening of a local chair’s letter.
95. Avoid attributing a sentence to a delegate unless that sentence appears in their recorded turn.

## Work that can be checked

*ResidentMind, Stewardship, DeepRoad, Township, HeelKawnWorld*

96. Count housing need from residents with usable assigned homes and exclude children from the adult housing gap.
97. Keep surplus housing from generating another default local housing demand.
98. Check vacant and pending chambers in the Hall of Salt before asking for more excavation.
99. Base food urgency on the community pantry relative to the population.
100. Distinguish a missing garden bed from an existing empty bed that needs seed.
101. Distinguish growing berries from fruit ready to harvest.
102. Give underground delegates terrace, masonry, school and salt-trade proposals appropriate to their settlement.
103. Ask for a workshop where there is none, and use actual repair stock where there is one.
104. Keep a High Council commission separate from the village’s own directive.
105. Send the intercommunity commission to the selected beneficiary.
106. Give an eligible resident a stronger reason to choose the matching task during an open commission.
107. Close a new trial on one specific, measurable result with a 600-tick deadline.
108. Exclude activity on the signing tick, after the deadline or in the wrong settlement.
109. Prevent duplicate successes from inflating a completed commission.
110. Keep unrelated woodcutting and mining out of a finished repair-kit count.
111. Credit sowing only after planting succeeds and harvesting only after a crop is collected.
112. Attribute garden work to the plot’s location even when a visitor did the work.
113. Count terrace food and quarried salt when the cargo arrives home.
114. Publish a finished result at the next review instead of waiting for the full deadline.
115. Name the worker when the beneficiary’s roster confirms their identity.
116. Attach the actual result or the next concrete check to the original signed letter.
117. Open follow-up investigations in the beneficiary settlement, sparing uninvolved villages.
118. Stop reporting a fulfilled commission as active in the next resident briefing.

## Workshop, routes and storage

*Township, HeelKawnWorld, Stewardship*

119. Bind a workshop bench to the original component identity and its building footprint.
120. Find a replacement bench in that footprint after the old bench is removed.
121. Reject reused or unfinished roof references when locating a workshop.
122. Give residents an actual repair-kit production task with a material-gathering prerequisite.
123. Require an interior covered working position for the kit order and try another standing point when necessary.
124. Allow time for the worker to craft at the bench and interrupt work on loss of contact.
125. Recheck the order, worker, materials, distance, floor and overhead cover when the kit is finished.
126. Charge one wood and one stone exactly once for each successful kit.
127. Cap village spare stock at two finished kits.
128. Display finished kits as bound oak cases with metal latches at the workshop.
129. Restore the shelf display after a load and refresh it when stock or workshop availability changes.
130. Use stored kits to reduce the timber cost of a real structural repair.
131. Validate the remaining repair cost before spending any kits.
132. Measure use of prefab workshops separately from the legacy construction counter.
133. Route builders to a point outside the front of a future building, keeping them out of the planned footprint.
134. Mark the actual rejected plot for another attempt instead of rejecting a walkway coordinate.
135. Give an active plot approach its own bounded travel time.
136. Reset direct-travel stall tracking when the task changes or surrounding geometry is revised.
137. Avoid starting direct-route recovery while a committed path is still active.
138. Discard a facility approach made for a replaced body and guard a partially initialized navigation target.
139. Record a full chest before returning from a refused deposit and defer repeat deposit attempts for 450 ticks.
140. Use a longer observation window for a known full chest without blocking withdrawals.

## Finding animals and checking a world

*FirstLight, FieldBook, VillageBook, CreatorBoardUI, InterfacePolicy, launch_unified*

141. Add a Pastures panel under Councils with a separate live roster for each village.
142. Show the keeper, species, current activity and name of each registered animal.
143. Show nearby distances in Play and ride totals in Observe.
144. Show eating delays, bond progress and fleece regrowth times.
145. Allow an observer to view an individual animal without moving the animal.
146. Provide separate horse and goat controls for players in the pasture panel.
147. Refresh an open roster automatically and discard replies for a previously selected pasture.
148. Show available horses, goats and hounds in the field book with directional tracking.
149. Prefer the player’s own animal over a closer wild one and skip animals currently bonding with someone else.
150. Show the appropriate food, controls and care instructions for the selected species.
151. Identify a resident’s mount or pasture visit in the people view.
152. Distinguish the village workshop from an ordinary covered workbench in the field book.
153. Show workshop use, spare stock and the current commission with the local workshop.
154. Separate the High Council from ordinary village letters in the board heading.
155. Show the commission, follow-up and spoken exchange together, keeping technical evidence behind a control.
156. Add a Details switch to Minutes for speaker identities, prior words, timing and original references.
157. Identify when a verified receipt belongs to an earlier dispatch and clear old verification on a new meeting.
158. Disable premature requests to reconsider a plan while the council is busy or a trial is open.
159. Expose rider names, kit production, successful pasture visits and safety stops in diagnostics.
160. Add a double-click world selector while preserving fresh startup by default.
161. Sort the selector by database modification time, label missing databases and accept a short number such as #1.
162. Keep numbered selections distinct from literal numeric world names and validate the chosen slot before opening.
163. Add a double-click release checker that verifies the installation without launching a world.

## Further refinements after the HK312 reports

*ResidentMind, Conclave, CreatorBoard, Township, Stewardship, Beasts, FieldBook, FirstLight and model_bridge*

164. Preserve a local decision’s beneficiary and completion condition in the agenda sent to the chair.
165. Limit model turn choices to projects the speaker’s settlement register supports, excluding housing when no adult needs it.
166. Restrict the model chair’s priority to the actual ballot result.
167. Fall back to a disclosed resident turn if a model response conflicts with the available jobs or the result.
168. Give model-written replies the same minimum reading interval as local voices.
169. Let a delegate return to a named earlier speaker’s idea after an intervening objection.
170. Ground offers of timber, stone and berry seed in the speaker’s actual pack.
171. Name the one resident still needing a home when their identity and familiar name are known.
172. Refuse credit for a different resident’s house when the goal identifies a specific builder and occupant.
173. Clarify in the housing follow-up that the house plan already provided a bed and chest.
174. Allow council reviews to finish when an older job lacks its completion sentence, place label or next instruction.
175. Show the priority vote and the chair’s source alongside the selected job in Minutes.
176. Clear the previous signature, vote and project when the new floor opens.
177. Show whether a village has a working bench, a missing bench or no usable workshop in its settlement report.
178. Give a missing workshop bench its own funded installation task at the original workshop, separate from domestic furniture.
179. Ease the remaining positional gap between horse and rider during mounting and reject boarding from a high ledge.
180. Keep a player’s animal through a long absence and preserve the original pasture for an animal that loses its NPC keeper.
181. Avoid counting a restored ride as a new journey.
182. Put the animal currently being fed first in the field book and show how long the feeding window remains open.
183. Cancel a failed approach on uneven ground, keep the horse waiting and show the rider how to retry.
