# HeelKawn • The Art of Living

[Resume work](#resume-work) · [First playable village](#first-playable-village) · [Survival](#1-the-art-of-survival) · [Minds](#2-the-living-mind) · [Civilization](#3-the-rise-of-civilization) · [Memory](#4-a-world-that-remembers) · [Discovery](#5-the-age-of-discovery)

**Make one village worth coming back to.** A player can survive a week, earn a living and recognize people whose choices change the settlement. In Observe, the same world can sustain itself without gifts or orders from the creator.

## Resume work

<!-- progress -->
**0 of 50 outcomes verified** · 0 of 10 village milestones complete

SUR 0/10 · MIN 0/10 · CIV 0/10 · MEM 0/10 · DIS 0/10

Milestone 1 still needs CIV01, CIV02
<!-- /progress -->

**Starting point** — Build 0.43, commit `a792ff1`. The [technical roadmap](ROADMAP.md) tracks 66 engineering deliverables. This plan groups player experiences across systems. The codes in parentheses link to that roadmap. The totals overlap and must never be added. Existing features can satisfy part of a row. Check the whole outcome before closing it.

**First handoff** — CIV01 / E08. Build 0.39 passed a headless check using simulated arrivals. Real travel, job selection, repeat purchases and recovery remain unconfirmed. Start with `Game/TEST_E08.py`, `SanctuaryTrade.luau` and `HeelKawnWorld.luau`. Follow an identified grower and buyer through forage, sale, staffed cooking, payment, eating and renewed demand. Expose the first stalled step and its actual reason in Minds if it is invisible. Preserve receipts and inventory changes. Richard handles live testing. While awaiting that evidence, continue with SUR01.

1. Fetch main, inspect local changes, read [the current status](../DEVELOPMENT_STATUS.md), the last handoff below and the linked roadmap row. Keep newer work and unrelated files intact.
2. Choose one ready row from the earliest unfinished milestone. Record the ID and first concrete change below. If interrupted, record the last safe commit, unfinished files and the exact next action. Never mark an interrupted task complete.
3. Extend existing systems in `Game/Complete_Embedded_Source`. Keep saves compatible. Use the repository rebuild, promotion and integrity checks for runtime changes. Leave gameplay to Richard. Document a short observation he can make in Play or Observe.
4. Check a row only with evidence of the stated outcome. For partial work leave it open and record **implemented**, **awaiting play**, or **blocked** in the log. Update linked technical rows only when their own criteria are met.
5. Run `python Game/check_living_plan.py --update` and `python Game/check_roadmap.py` from the repository root. Update build and status for runtime changes. Commit and push each finished increment separately, compare main with GitHub, then continue. Keep private saves, transcripts and secrets out of Git.

### Handoff log

Append new entries here. The newest entry overrides the starting note. Use one line per increment.

| Item | State and build | Evidence or changed files | Next action or blocker |
| --- | --- | --- | --- |
| CIV01 | Awaiting play • 0.43 baseline | Build 0.39 test covered transactions with simulated arrivals | Trace a natural second purchase. Work on SUR01 while waiting. |
| CIV01 | Awaiting play - 0.44 | Remember observed counters and show the sanctuary food supply in Minds | Observe > Minds > Food. Look for repeat purchases and eating by the same buyer. Next CIV02. |
| CIV02 | Awaiting play - 0.45 | Show market prices, meal availability and recent Taur balances | In Inventory open Taur / Log. Sell two goods, buy a meal and compare receipts. Next SUR01. |
| SUR01 | Awaiting play - 0.46 | Offer one situational next action and correct direct building guidance | Press H > Next action. Check hunger and roof changes, dismiss then resume. Next SUR02. |

## First playable village

Follow these milestones across all five chapters. Each row names the work that proves it. The checkboxes below are the single record of progress. These milestones guide development and never dictate what residents must do.

| Order | What Richard should be able to observe | Required rows |
| --- | --- | --- |
| 1 | Food reaches a buyer twice and an ordinary player earns and spends Taur | CIV01 CIV02 |
| 2 | A newcomer understands the next action and can read a resident's plans | SUR01 SUR02 MIN01 |
| 3 | A player survives seven days without creator help | SUR03 SUR04 SUR05 SUR06 SUR07 SUR08 |
| 4 | An unaided community establishes storage and renews food and timber | CIV03 CIV04 |
| 5 | Two residents finish one usable structure together | CIV05 MIN02 |
| 6 | A shortage changes a plan and residents recover without a forced assignment | MIN03 MIN04 MIN05 |
| 7 | Two people form a lasting relationship or decline one another | MIN06 MEM01 |
| 8 | A real problem reaches a council, then a decision changes work | MIN07 CIV06 |
| 9 | The player establishes a livelihood and teaches a skill | CIV07 DIS01 |
| 10 | Save, return, recognize a change, resume the same life | MEM02 MEM03 MEM04 |

After the village milestones, finish remaining open rows in chapter order. Use the effort shares as planning guidance. Move sooner on a broken save, duplication, stuck resident or inaccessible control. Record first-session confusion, voluntary return goals and repeat visits from play reports. Do not infer retention from simulation ticks.

## 1. The Art of Survival

**25% • First evening through the first week.** Start in HeelKawnInterface, HeelKawnPlayerUI, FirstLight and the existing journey hooks in HeelKawnWorld.

- [ ] SUR01 Show one optional next action based on actual hunger, weather and possessions. A new player can find food and shelter, dismiss guidance and resume it later. (M01 O09)
- [ ] SUR02 Consolidate ordinary navigation into Self, Craft, Build, World, People and History. Put diagnostics behind developer tools. Keep Minds one step from Observe and verify keyboard, touch, controller and small screens. (O07 O09)
- [ ] SUR03 Make harvesting readable through contact, animation, sound, depletion and pickup feedback. A full pack or blocked reach never destroys resources. (M03 M07 A08)
- [ ] SUR04 Give inventory recognizable icons, stack splitting, drag and tap transfers, quick slots and full-pack feedback. A chest transfer survives reload without duplication. (O09 S01)
- [ ] SUR05 Let a player craft a basic tool, improve it, wear it out and repair it. Show cost, missing ingredients and practical advantage before spending. (M09)
- [ ] SUR06 Build a dry starter home from paid snapping pieces. Preview rotation, support and cost. Walk through the door, sleep, store goods and extend or repair it using a saved optional design. (M03 M04 M05)
- [ ] SUR07 Harvest, replant, cook and preserve a meal. Show water, fuel and spoilage limits. Eating changes the actual carried stack and bodily needs. (M07 E08)
- [ ] SUR08 Survive seven days including bad weather using ordinary tools. Confirm darkness, rest, warmth and shelter have legible effects and a recoverable failure path. (B05 T01 T02)
- [ ] SUR09 Add fishing and hunting alternatives with visible tracks or habitat clues. Account for depletion, carcasses and recovery so one technique cannot supply infinite meals. (M07 A01)
- [ ] SUR10 Make illness, plant identification, remedy preparation and care understandable. Demonstrate recovery for one patient without curing a whole settlement. (M08 A03)

## 2. The Living Mind

**35% • Independent people with reasons to change their minds.** Start in ResidentMind, GenesisBrain, DeepRoad, FirstLight and model_bridge.py. Let local simulation own physical consequences. Qwen may propose work or generate language from bounded evidence. Never treat narrative as proof.

- [ ] MIN01 Select and pin a resident. Show their current goal, actual alternatives, active placement preview, obstruction and last result in plain language. Verify switching, leaving Observe and screenshot mode. (O04 O07 O08)
- [ ] MIN02 Make a builder inspect footing, reach and existing geometry, reject a blocked placement and try a different viable site. Show what changed in Minds. (M03 M05)
- [ ] MIN03 Carry an ambition through sleep, hunger and an interruption. The resident resumes, revises or abandons it for an observable reason. (M02)
- [ ] MIN04 Let someone discover a shortage locally, compare feasible collection, substitution, trade and help options, and change method after failure. An unseen stockpile grants no knowledge. (M01 M02)
- [ ] MIN05 Compare an expected result with the real outcome. A repeated miss changes the next choice and the resident retries when evidence changes. Keep failed experiments. (M09 M10)
- [ ] MIN06 Give preferences, trust and past promises consequences. Demonstrate a request, voluntary acceptance or refusal and a later reunion without repeating the same greeting. (M11 O05)
- [ ] MIN07 Let delegates speak from personal evidence, challenge a previous claim and record dissent. Label local ballots when Qwen is unavailable. The player can open the meeting from its notification. (O01 O05 M12)
- [ ] MIN08 Track testimony separately from witnessed facts. A false location report can be corrected by inspection, attributed to its carrier and forgotten. (O06)
- [ ] MIN09 Preserve distinctive long-term interests across saves. Two residents with different histories can choose different careers or reject the same opportunity. (M02 S01 S08)
- [ ] MIN10 Demonstrate a new feasible job through the same perception, cost, decision and outcome interfaces. A stale, late or offline model cannot freeze work, spend twice or bypass access. (M12 T09)

## 3. The Rise of Civilization

**20% • Sustainable settlements and a livelihood for the player.** Start in SanctuaryTrade, Township, Construction, ConstructionMind, CreatorBoard and Conclave. Village growth follows local geography, choices and supply.

- [ ] CIV01 Observe two complete autonomous food cycles from bushes through delivery, cooking, paid purchase and consumption to renewed demand. Record the actors, stock, time and Taur changes. (E08)
- [ ] CIV02 Let the player sell surplus, compare prices, buy a meal and reconcile the wallet with receipts. Show why an empty stall or insufficient balance prevents purchase. (E01 E07 E10)
- [ ] CIV03 Observe willing founders collect eight wood, choose a clear site, finish shared storage, deposit and retrieve real goods without creator orders. (S05 M05)
- [ ] CIV04 Follow nearby berry plots and woodland through harvest, seed recovery and regrowth. Compare travel distance before and after cultivation and recover from a poor harvest. (M07 S05)
- [ ] CIV05 Two residents voluntarily share construction. Track paid components, contribution, interruption and actual use. Verify no duplicate charges or forced whole-house templates. (M05 M06)
- [ ] CIV06 Trace a petition through debate, vote, sponsor, real work, progress and review. A failed decision can be challenged and revised. (S06 O01 O02)
- [ ] CIV07 Let a player or resident own a small business, quote a contract, pay a wage and deliver a product. Verify ownership, refusal and a missed delivery. (S08 E10)
- [ ] CIV08 Let local surplus and scarcity change prices. Compare a caravan delivery, a lost shipment and a shortage over a long run with balanced Taur and stock. (E10 S05)
- [ ] CIV09 Compare settlements near different resources. Observe distinct trades, used roads, wells, workshops and public buildings. Allow migration, decline or merging beyond the original founders. (S04 S05 A06)
- [ ] CIV10 Compare two governance and service arrangements from the same starting state. Record who benefits, who pays, dissent and the result of negotiation between towns. (S06 S07 T03)

## 4. A World That Remembers

**12% • Relationships, continuity and legacy.** Start in WorldSave, Person, WorldMemory, Chronicle and FirstLight.

- [ ] MEM01 Track a named pair through shared work, disagreement and reunion. Show a relationship change linked to what actually happened and preserve it after reload. (M11 S01)
- [ ] MEM02 Save and reopen the same world. Check resident identities, inventory, Taur, property, relationships, active projects and time. Reject commands from the previous body. (S01 T10)
- [ ] MEM03 Show a short return summary derived from events since the last visit. Open the affected person, place or meeting. Handle no elapsed events, absent people and destroyed buildings. (O02 O03)
- [ ] MEM04 Continue a chosen life after a mode change, disconnect or rejoin. Restore a private backup safely and document the recovery path before changing save schemas. (O07 S01 T10)
- [ ] MEM05 Demonstrate optional friendship, partnership, household formation, caregiving and childhood learning without assigning compulsory family outcomes. (S02)
- [ ] MEM06 Follow two generations through aging, death, grief and inheritance. Reconcile property, debts and tools and show what happens when no heir accepts. (S02 S03)
- [ ] MEM07 Preserve a named heirloom, repaired home, abandoned building and memorial. Inspect their makers, owners and alterations in the world. (A07 O03)
- [ ] MEM08 Let an apprentice inherit, improve or lose a technique. Recover knowledge from a signed book or surviving teacher and show attribution. (S03 T06)
- [ ] MEM09 Browse early and late history by person, settlement, date and event. Revisit a historical location after 15,000 ticks and a reload. (B06 O03)
- [ ] MEM10 Offer opt-in time advancement with a preview, private branch and rollback. Reconcile elapsed time, outcomes and limits before considering offline progression. (T01 T07 T08)

## 5. The Age of Discovery

**8% • Give a mature world more to investigate.** Start in LandWorks inside HeelKawnWorld, WorldGeo, the field book and approved art sources.

- [ ] DIS01 Practice a craft, teach a willing learner and observe independent use or improvement. Record the method, materials, author and result. (M09 T06)
- [ ] DIS02 Exhaust surface stone, survey exposed cliffs, dig through soil, support a safe route into a quarry and haul stone back. Players and residents must be able to exit. (M03 A01)
- [ ] DIS03 Compare climate, grasslands, forests, snow, deserts, caves and regional resources across seeds and older saves. Preserve recognizable landmarks and habitat. (A01 T03)
- [ ] DIS04 Track seasonal plant growth, damage, regrowth, animal movement and selective breeding across a generation. Keep the art library linked to approved source versions. (A03 A04 A05)
- [ ] DIS05 Sail to a previously unknown shore, establish a route, meet a community or discover ruins and bring a mapped observation home. (A01 S04 T06)
- [ ] DIS06 Create an experiment journal with a hypothesis, equipment, measured conditions and repeat trials. Distinguish observations, theories and speculative physics. (T04 T05)
- [ ] DIS07 Let a library preserve rival interpretations, designs and discoveries. A later reader can reproduce a trial, dispute it or publish a revision. (T06 M10)
- [ ] DIS08 Revisit the World Tree sanctuary, five internal stops and summit over a lifetime. Give each a distinct reason to return while preserving the internal ascent and independent settlements. (B02 B03 A02)
- [ ] DIS09 Review the World, Sun and Moon Trees, Veil, Amarith, Dreamland, Asha, Druj, Aether, Zamin and Doors against Richard's canon before expanding spiritual play. Keep beliefs distinguishable from observed effects. (A02 A09)
- [ ] DIS10 Review distant silhouettes, weather, ambient sound, readable materials and regional architecture on lower-end devices. Measure frame time, memory and save growth as population expands. (A04 A06 A08 T02 T09)

## What to record after play

| Question | Useful evidence |
| --- | --- |
| Did the first evening make sense? | Time to first meal, shelter and rest, plus where help was needed |
| Did someone surprise the player? | Resident, decision, credible alternative and consequence |
| Did the settlement recover? | Shortage, response, remaining stock, losses and travel time |
| Why come back? | The player's own next goal, what persisted and what changed on return |
| What got in the way? | Build, mode, device, last successful action and first visible failure |

Use real reports. A player declining a task or a village failing for understandable reasons can be valid evidence of agency. A broken route, disappearing payment or lost save needs its own fix.
