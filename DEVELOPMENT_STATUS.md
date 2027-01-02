# HeelKawn development status

## HeelKawn Build 0.46

Guide H now offers Next action beside the tutorial and free play. New arrivals get one optional tip driven by current food, capacity, weather, overhead cover, energy, materials and progress. Corrected B instructions for individual pieces and furnishings. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.45

The pack wallet shows counter stock, prices, meal alternatives, pack limits, auction offers and a refresh button. Reconcile up to twenty receipts against the wallet with a discrepancy warning. This is not a long-run world audit. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.44

Residents may return within 128 studs to a recently seen berry or meal counter, rechecking sight, stock and need before a transaction. Minds > Food shows kitchen status, berry sales, cooking, purchases, subsequent eating and interrupted visits. Session events are not item provenance. Release integrity only. Gameplay review remains with Richard.

## Planning handoff at Build 0.43

[The Art of Living](docs/ART_OF_LIVING.md) organizes five priorities into 50 player outcomes and ten village milestones. Start with CIV01 / E08. Continue SUR01 while awaiting gameplay evidence. See the latest handoff log for changes. Planning only, no runtime or save changes.

## HeelKawn Build 0.43

Select a resident in Minds and choose Watch in world. A small live card tracks that identity across roster pages. A client-side highlight and a non-interactive preview show the resident and their intended placement while that action is active. Exit with X or return to Roster. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.42

Qwen receives bounded recent activity for decisions and council turns. Duplicate contributions trigger the existing retry path. Local fallback records priorities, counts, proposed work and a completion check without scripted dialogue. Minds records votes and decisions. Council Minutes includes the chair report and its source. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.41

Minds opens a selectable roster with recent choices, alternatives, measured outcomes, supply needs and building coordinates. A temporary work goal favors feasible steps toward missing materials, planting and storage. Heard requests can influence independently eligible work for 180 ticks. Direct controls, payment and reach checks remain in force. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.40

Founding residents favor gathering timber, delivering supplies and completing an eight-wood shed without waiting for twelve stored goods. Planting favors nearby plots, food shortages and replacement trees. Exhausted ordinary berry bushes fall and are removed. Rare varieties keep regrowing until propagation is available. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.39

Residents seeing a staffed berry counter can prioritize foraging and sell surplus while keeping two berries and pledged supplies. Headless TEST_E08 passed two harvests, sales, staffed cooking, purchases, carried meal consumption and renewed demand with balanced Taur. Fixture arrivals bypass navigation and scheduling. Autonomous live acceptance remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.38

Players and residents reserve the final timber and all three randomized yields together. If ground drops fail and the pack cannot hold everything, the last chop waits. Players see whether to collect piles, clear space or find the drops in their pack. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.37

Aligned completed roof bays share sloped shingles, gable boards and a ridge. Removed the unrelated creator-wide facade overlay. Residents give more weight to floors, a first door, enclosing walls and finishing paid work. Existing support and payment checks remain. Native building review is open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.36

B in direct play shows 24 pieces across Shelter, Details, Hall and Furnish. Z rotates and X exits. Aiming previews cost, support and plot checks. Placement consumes a prepared kit first or pays the normal material cost from inventory. Matching tile edges prefer horizontal extensions. Village plans remain available. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.35

When surface stone runs out residents consider visible cliff faces and existing open cuts. They travel to a supported stand, recheck reach and clear terrain, and change tools for exposed material. Observed stone below soil influences future digging. Inspector shows recovered layers and player previews name the material. Open cuts remain limited to safe reach, without autonomous shaft descent. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.34

Reviewed the five recorded Studio Edit suites and kept the outstanding world checks open. Aligned the release metadata, README and build number. All source scripts compiled offline. No active world was changed. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.33

Natively verified five offline Luau suites in Roblox Studio Edit DataModel (AssistantCommand execution), correcting three test defects discovered by real execution:
- `Game/TEST_E08.py` (E08): 30->60 cook-plan iterations (kitchen throughput is one batch per 4 ticks); full production cycle passed natively.
- `Game/TEST_E10.py` (E10): corrected Bob's receipt expectation to 10 (sell-only account); coin audit passed natively.
- `Game/TEST_O03.py` (O03): restructured to browse tick 5 before the 5000-unit ring buffer turns over, and fixed row field `kind` (not `type`); chronicle browsing at ticks 5 and 15000 passed natively.
- `Game/TEST_O05.py` (O05): dialogue generation/refusal passed natively.
- `Game/TEST_O06.py` (O06): world fact vs personal belief separation passed natively.

These tests document existing system behavior faithfully; no gameplay source changes were required. Release integrity: 905 runtime files.

## HeelKawn Build 0.32

Added offline observer/memory/dialogue tests for increment 03:
- `Game/TEST_O03.py`: Chronicle browsing at tick 5 and tick 15000 — verifies chroniclePage() pagination, meeting filter (!meeting), exact search (=ID), bounded retention (MEMORY_UNIT_MAX=5000), historical location position data, and honest missing-actor reporting.
- `Game/TEST_O05.py`: Dialogue grounding — verifies HeelKawnDialogue.generate() produces non-nil strings for work/social/idle/need contexts, handles critical hunger, and degrades gracefully for empty context.
- `Game/TEST_O06.py`: Fact/belief separation — verifies WorldMemory stores world facts (category="world_fact") separately from personal beliefs (category="personal_belief"), queries by actor isolate individual beliefs, rumors trace to carriers, and tick-range queries model forgetting.
Lua runtime unavailable on this machine (liblua5.4.so.0 not installed), so O03/O05/O06 tests have not been executed; they follow the TEST_CHRONICLE_RETENTION.py pattern and are ready to run when Lua is available.

## HeelKawn Build 0.31

Chronicle access was gated by Observer Mode. The staircase changes were subsequently reverted.

## HeelKawn Build 0.30

Added non-intrusive hover tooltips across the core UI menus so every button, tab, and mode explains its purpose on hover without altering underlying simulation complexity:
- `FirstLight.luau`: Added hover tooltip card for `Village plans` (home sizes, roof styles, workshops, fixtures) and `Minds / Qwen / Health` audit tabs + `Verify save`.
- `Chronicle.luau`: Added hover tooltips for `Raw log`, `Latest`, `Older`, `Search`, `Records`, filter tabs (`All events`, `Meetings`, `Speech`, `Decisions`, `People`), and focus/minutes actions (`Recorded place`, `Current actor`, `Other participant`, `Related events`).
- `HeelKawnPlayerUI.luau`: Added hover tooltips for `World overview` toggle and all six `WORLD OVERVIEW` tabs (`World`, `Settlements`, `Groups`, `People`, `History`, `Wildlife`).
- `HeelKawnInterface.luau`: Added hover tooltips for top-bar controls (`Play / Observe [F]`, `Field book [N]`, `Origins`, `Menu / Observer tools`, `Settings`) and all drawer items.

Offline verification: `REBUILD_CURRENT.py` -> `PROMOTE_CANDIDATE.py` -> `launch_unified.py --check` and offline Python suites. Native Studio Playtesting remains unverified.

## HeelKawn Build 0.29

Fixed `UPDATE_AND_START_HEELKAWN.bat` so `HEELKAWN_LIVE.bat` on the Desktop always stays connected, updates cleanly, and launches for testing:
- Replaced `git rev-parse --verify refs/stash | findstr /x "%HK_STASH_REF%"` (which failed on LF-only piped output when untracked files such as `Book of HeelKawn.html` were stashed and restored) with a `for /f` hash comparison, and changed `:stash_drop_failed` to warn and continue to `release_check` after local work is restored rather than blocking launch.
- Verified `HEELKAWN_LIVE.bat` -> `C:\Users\Richard\Documents\ROBLOXHEELKAWN\UPDATE_AND_START_HEELKAWN.bat` -> `launch_unified.py --check` (`905` runtime files) and noted the permanent launcher readiness requirement in `README.md`.

## HeelKawn Build 0.28

Enhanced client atmospheric and lighting realism in `HeelKawnDreamVeil.luau` while preserving Amarith's DreamVeil, Suryael/Chandrael, sea fog, and night readability:
- Added dynamic `Clouds` on `Workspace.Terrain` (`HeelKawnClouds`) blending cover, density, and color across `clear`, `rain`, `storm`, `fog`, `day`, `moonFill`, and `dreamBlend`.
- Added golden-hour scattering (`golden` curve) driving `Atmosphere.Offset`, `Atmosphere.Decay`, `Atmosphere.Haze`, `Atmosphere.Glare`, and `Lighting.ColorShift_Top`.
- Added restrained physical post-processing: `HeelKawnSunRays` (`SunRaysEffect`), `HeelKawnNaturalBloom` (`BloomEffect` with high threshold `1.35`), and `HeelKawnNaturalDOF` (`DepthOfFieldEffect` softening distant silhouettes, reduced in Observer mode).

Offline verification: `REBUILD_CURRENT.py` -> `PROMOTE_CANDIDATE.py` -> `launch_unified.py --check` and offline Python suites. Native Studio Playtesting remains unverified.

## HeelKawn Build 0.27

Extended the autonomous resident closed learning and play loop in `HeelKawnWorld.luau`:
- `Survival.adultExperimentStep` now records an explicit observable hypothesis (`predicted`, `hypothesis`) before running `Survival.experiment`, compares `predicted` against the real trial outcome (`matchedPrediction`), archives both in `spark.experiments` and `sparkOutcome`, and increments `reflectiveExperimentPredictionMatched` / `reflectiveExperimentPredictionMismatched`.
- `Survival.workEvidenceAction` now includes `benchCraft`, `knowledgeLearn`, `sparkExperiment`, and `cookMeal`, and `Survival.recordWorkOutcome` is wired to experiment results, `benchAttempt` (`paid_output` / `attempt_failed` / `interrupted`), `studyTransfer` / `studyPause`, and `cookMeal` outcomes in `productionEnd`, feeding back into `Survival.applyWorkEvidence(person, desires)`.

Offline verification: `REBUILD_CURRENT.py` -> `PROMOTE_CANDIDATE.py` -> `launch_unified.py --check` and offline Python suites. Native Studio Playtesting remains unverified.

## HeelKawn Build 0.26

Natural wood and surface stone stop refilling. Planted trees add timber as they mature. Final chops remove the tree and roll 1 to 4 each of log, stick and seedling pickups using wood, fiber and tree seed inventory types. At the pile limit or without valid ground, drops go directly to available pack space. Foresters remember replacement demand. Spent rock disappears but keeps its save identity. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.25

Observer tools group eight labeled actions. Councils, Plans and Audit move into that menu during observation. Events start on the right with two visible rows. The side button moves the dock and minus or plus adjusts between collapsed and six rows. Layout choices last for this session. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.24

Opening a meeting from the feed shows attendees, time-ordered contributions and replies, plus the recorded closing result when available. Full minutes returns to the transcript after selecting a contribution. Long meetings stay paginated. Native notification review remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.23

Garden beds now grow stems, leaves and ripening fruit in six size stages. Dry soil changes leaf color and angle. Farmers give visible ripe plants and recent dry observations more weight, with existing access, yield and capacity checks. Full seasonal review remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.22

Sight range now changes with daylight and weather. Wolves pursue a last seen position for up to 14 seconds. Deer can revisit productive grazing and avoid recent danger. Young, exhausted or thirsty animals have shorter strides, as do animals crossing ice or moving in storms. Short-term wildlife memories reset on reload. These are game balance choices. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.21

The inspector separates a site assignment from observed entries, departures, covered occupancy, completed bed rests, cooking and storage transfers. Home counts follow the current site. Body replacement, reload and large position jumps establish a fresh observation. These are site boundary observations, not proof of door traversal. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.20

Residents with active aims can choose to buy missing ingredients at a visible stall. Hungry residents retain two Taur for food. On arrival the server checks the same aim, need, funds, auction reserves and pack space. Purchases appear in the production history and trigger a fresh review. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.19

A saved production aim keeps up to six steps for 480 ticks. Supplies prompt an earlier review. Recent unproductive methods lose weight, and feasible alternatives still compete against other plans. Inspect the production aim for changes of direction and outputs. A full rest and recovery playthrough remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.18

The resident inspector displays the last observed net change in carried supplies. Events and Decisions open exact identity history, including recorded conversation partners. Existing activity, relationships, interrupted plans and possessions are shown alongside it. Net changes do not infer a cause. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.17

Station visits leave personal observations. Conversations can transmit them twice with source, carrier identities, trust weighting and observation time. The inspector flags different accounts. Reports stop influencing station choice at 160 ticks, never grant access and cannot reveal unknown sites. Broader rumor work remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.16

Nearby deer and wolves lower their heads for grazing and drinking, scan while idle and change posture in a chase. Local poses use scaled rest offsets and screen visibility. The broader art and character work remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.15

Residents can discuss their own recent exchanges and bench outcomes. Recent lines are suppressed per listener, ambient repetition has a cooldown and an invitation with no fresh topic gives no bond or practice credit. Refusal review is open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.14

Autonomous cooks and bench experimenters wait for a turn after physical arrival. They recheck sight, footing, reach and station identity. Multi-portion cooks rotate after one portion. Abandoned tickets expire and remembered congestion temporarily favors other stations. The observer sees wait times. Queues for physical access are rebuilt on arrival after reload. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.13

The authorized inspector now includes the last ordinary elective, up to two competing priorities, needs and evidence at the decision, uncertainty, abandoned projects, expired work, bench outcomes and latest resident exchange. Reviews stay in the current session and never become speech. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.12

Deer remember danger for five seconds and can react to a nearby witness. Juveniles favor nearby visible adults. Trailing wolves can flank a visible hunt. Solid walls block sightings and pack meal sharing. Added spacing and separate sprint gaits. Physical action review remains open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.11

Added persistent opening balances, expected flows, actual custody, discrepancies and last fault. The hub exposes totals every 20 ticks. Keeper roles are distinct from resident accounts. Long-run review is still open. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.10

Woodworking P reserves 3 wood or collects the finished tool. L refunds a pending ticket to storage. The Taur log shows queue position. Cookhouse batches reserve two berries outside auction stock and hand completed meals to the merchant. Both queues pause without a keeper and persist between saves. Release integrity only. Gameplay review remains with Richard.

## HeelKawn Build 0.9

Adults may choose a visible stall within 64 studs, deliver surplus wood, stone, berries or fiber to low stock, and spend 2 Taur on a meal when hungry. Each resident uses a separate identity ledger. At the counter, the server checks reach, sight, supplies, funds and capacity. A saved transaction tick prevents repeat payment. Release integrity verified for 905 runtime files. Richard handles gameplay testing, including E08.

## HeelKawn Build 0.8

TEST_CHRONICLE_RETENTION.py verified a 15,000-event fixture, exact meeting IDs, chronological paging, outcomes, participants, and legacy reload. Up to 256 older meeting entries survive outside the 5,000 recent facts and stay out of resident decision indexes. The clickable feed selects the recorded place. Native meeting notification acceptance is still open.

## HeelKawn Build 0.7

Managed Studio test TaurCheck06 passed on Build 0.7. The player sold one wood at tick 31 and stored another at 44. Continue & Play restored both receipts, 1 Taur and one stored wood. The player bought one wood at 67 and withdrew one at 79, leaving 0 Taur and an empty locker. The test moved the avatar between stalls and used the actual P and L prompts.

Rebuilt the mismatched observer scripts and fixed feed callback scope. The desktop BAT now calls UPDATE_AND_START_HEELKAWN.bat. Verified Git fetch, exit 0 on --check, 905 runtime files, one private Studio instance and local Qwen loading. An unavailable remote falls back to the integrity-checked local release. Diverged branches still stop safely.

## HeelKawn Build 0.6

Personal Inventory now shows a private Taur balance and 20 recent receipts with tick, counter, inventory changes and ending balance. TEST_SANCTUARY.py passed capacity, isolation, rejection and history limit checks. The Studio handler test used a simulated customer. Native controls are tracked by E05.

## HeelKawn Build 0.5

Taur replaces the old currency label. TEST_SANCTUARY.py spends and restores a legacy balance of 17 without changing the locker. Isolated Studio sale, cooldown, JSON reload and buyback passed. 24 regressions and 905 launcher files verified. Managed player reload remains E05.

## HeelKawn Build 0.4

The public Root Sanctuary returns beneath the spiral. Original heartstone court, stream bridges, galleries and shrine fit within the grove. Eight full-size buildings and four counters have rule-based service bots. These helpers are separate from the autonomous resident population and do not count as citizens. No village gets a free blueprint.

In Play, approach an attendant. Hold P for the first action and L for the second when offered. Deliver wood, stone, berries or fiber to stock the market and earn one mark per unit. The kitchen converts pairs of delivered berries into meals. The merchant sells them for two marks. Surplus lots of two drop from four marks to two. The lodge uses firewood for rest, the healer uses berries and fiber, the smith repairs a worn field tool with its normal materials, the joiner offers wooden pickaxe crafting, and the storekeeper holds personal wood deposits. Stock, per-user accounts and the open lot travel in the checkpoint. There is no autonomous supply caravan. Observer mode has fountain, market and workshop camera views.

Studio Play verified the open hub in SanctuaryTest04, the running simulation, 12 attendants and the unobstructed spiral. The final Edit build and launcher include stock displays and the revised auction floor. The initial Play session received the P and L remap live. The server handler passed an isolated Studio check with a simulated customer, covering range, cooldown, sale, display, JSON round trip and buyback. A real player purchase and a full checkpoint reload with trades remain unverified. Offline transaction tests, 24 regression tests, Luau compilation and launcher integrity passed for 905 runtime files.

## HeelKawn Build 0.3

The climb starts among the root trees and makes twelve turns inside the trunk. Server ramps, guards and six decks support traversal. The client draws nearby treads, framing, lighting and resting bays and hides the opaque exterior mesh while inside. In Observer mode use World overview to visit the first steps, five intermediate floors and summit. The approved exterior mesh itself is unchanged.

Profile 371 gains grass and leafy grass on lowland snow, sand and sandstone before terrain edits replay. Beach level and peaks retain their materials. The survival climate simulation is unchanged. The root market, workshops, palace, solid core, graded basin and exterior road have been retired. The three founding populations and survey regions remain. New settlements choose local camp positions near resources for the two river branches and save their positions. New worlds keep a grove seed for resource spacing. The first hall course now waits for local demand, readiness and supplies. Paid stages and the existing civic hall design remain.

Observer Chronicle supports direct meeting, speech, decision and people views, exact related-event IDs and @tick upper bounds on retained events. Replies favor a topic both participants have evidence for. This does not provide unlimited history or generative dialogue.

Verification included 24 offline tests, six Chronicle pagination/filter checks, the Luau compiler, 904 candidate files, 903 runtime files and Studio Play in the existing private session. TEST_HEARTWOOD_STUDIO.luau checks 1,728 staircase points, 192 threshold points and six unobstructed entrances. All passed on the new world and after reload. All 12 sampled resource positions and 3 council markers matched on restore. The lower stair footprint uses bare soil to keep grass off the treads. Floor visibility was checked by camera. Full avatar ascent and long-term civic development remain unverified.

## HK378 - World Tree and village assemblies

HeelKawn Live uses the Documents checkout. The World Tree changes from the separate desktop HK377 host are integrated here, retaining the GitHub PBR sets, First Light and verified terrain cache. The desktop terrain generator changes are outside this release. The desktop checkout remains intact.

- Choose Observe world, then World overview and World. The crown, market, smithy and ascent rows frame different parts of the landmark. Village rows follow the actual stages of The Fork, Emberfell and Lapis Ford.
- The v02 crown uses seven canopy meshes. The main tree requires the two Roblox mesh assets and retains a Greatwood fallback. Built-over sites can move the landmark. The root sanctuary includes eight public halls, four market stalls, an eight-bay lantern arcade, two pools with bridges, an orchard and a paved approach. Public scenery does not grant free production, resources or resident housing.
- Resident work still pays for construction. Corrected the assembly chord joints and added braces, friezes and clerestories to existing labor stages in the three villages. The extra trim has no collision.
- Native Studio Play with an isolated, fresh profile 371 world reached Running, base near (0,46,0), summit near (0,2228,0), seven canopy meshes and zero flagged unsuppressed civic overlaps. [Route probe](docs/EVIDENCE/HK378Walk.luau) checked eight doorways and found eight no-jump paths. All 641 approach samples hit solid paving with maximum step under 0.49 studs. The observer response returned three named districts. The release passed 24 offline tests and verified 901 files. Existing saves, all fallback sites, complete ascent traversal and long-term settlement behavior remain unverified.
- Studio views include the [crown](docs/EVIDENCE/HK378-Vista.jpg), [market](docs/EVIDENCE/HK378-Arcade.jpg) and [smithy](docs/EVIDENCE/HK378-Smithy.jpg). At The Fork the simulation advanced from [frame](docs/EVIDENCE/HK378-Frame.jpg) to [roofed assembly](docs/EVIDENCE/HK378-Hall.jpg) during testing. Captures used temporary observer cameras and streaming focus in a disposable world.

## HK376 - HeelKawn PBR materials (2027-01-01)

Launch START_HEELKAWN.bat and press Play in the place it opens. Inspect tree trunks, timber, stone, hearths, metal fittings and cloth. The client selects matching variants for visible parts at startup and on streaming. It preserves authored variants, textured meshes, decals and global terrain defaults. The game needs access to Roblox image assets.

Game/material_maps.json links the nine Art/Materials sets to 32 distinct image IDs across 36 map slots. MaterialService holds 11 variants because ash and granite each support two base materials. The rebuild includes these definitions. No gameplay or save changes in this material pass.

Studio Play on the rebuilt candidate rendered all nine materials on temporary test parts and skipped a decal-bearing part. No sample geometry shipped. Native verification was limited to material checks. Full-world performance and saved-world appearance remain unverified. Candidate verification covered 902 files, promoted launcher verification 901. Offline tests passed 22/22 across HK376 materials, HK375 menu, HK373 World Tree, site bias and sacred profile 371.

## HeelKawn Build 0.1 — Work-adjacent voluntary conversation (offline verified, promoted; native relaunch pending)

- Active versioning is now `HeelKawn Build 0.1` in `BUILD_VERSION.txt`, incrementing with every verified promoted update. Legacy HK### headings below are historical provenance, not the current build number; internal compatibility correspondence remains 347.
- Merged release combining origin/main's nine PBR sets and Fresh371 terrain preload with the local colossal under-root World Tree hub and co-presence social integration: `REBUILD_CURRENT` 83 scripts / 902 candidate files, promotion backup `.release_backup/20270101-052024`, promoted **901 runtime files** verified by `launch_unified.py --check`. Local WorldGeo/TerrainStrips performance variants were deferred so the pinned Fresh371 preload cache stays exact; regenerating that cache requires a dedicated Studio edit session per `docs/FRESH_TERRAIN.md`. Native relaunch of the merged Build 0.1 release is still pending.
- Combined the separate `C:\Users\Richard\Documents\ChatGPT\Heelkawn\ROBLOXHEELKAWN` HK378 branch (`41afa91`) into Build 0.1: refined colossal root sanctuary/arcade/roadbed, Township and HeelKawnPlayerUI changes, observer overview additions, expanded `TEST_HK373_WORLD_TREE.py` and five HK378 evidence screenshots/walk script, plus the co-presence social fix reapplied on top. Rebuild/promote backup `.release_backup/20270101-052811`; 83 scripts, 902 candidate, **901 promoted runtime files**; focused suites 15/15 plus HK376/HK375 silent passes. Nothing deleted; both histories retained in the merge commit.

- Root cause from live tick-5,000 milestone and server position probe: 11 residents cluster in 3 tight camps (3–4 people within ~100 studs), yet `socialOpportunityReviews=2093` produced only `socialInitiationOptions=74` (3.5%), `socialNoAvailablePeer=1605`, `socialPeerUnavailableCandidates=2759`, and `gatheringArrivals=1`. `Survival.socialPeerAvailable(b)` excluded every resident with an active local work task even when two residents stood side by side.
- Change in `HeelKawnWorld.luau`: added `SOCIAL_COPRESENT_TASKS` (`gardenTend`, `roam`, `sparkLeisure`, `gatheringVisit`) and optional initiator argument to `socialPeerAvailable(b,a)`. A co-located `gardenTend` peer is now a candidate only when `Survival.socialContact(a,b)` already proves physical co-presence (<=5 studs, same ground level, clear raycast, both `socialReady`); no perception radius was widened, no reply is forced, and idle/leisure/gathering rules, readiness, 150-tick cooldown and pending-offer guards are unchanged. Updated both `socialOption` call sites and the `socialInvite` recheck; offer expiry `24->40` ticks so a nearby worker can reach a natural step boundary. `socialRespond` now calls `finishTaskTransition` + `routeStop` and counts `socialCoPresentConversation` if it interrupts a `gardenTend` task.
- Offline verification (not native gameplay): native Luau `loadstring` compile OK on the exact 6-replacement diff; 10/10 focused assertions passed against the exact new function body in Studio Edit (idle, gardener without/with contact, crafter and travel-roam always rejected, unready/cooldown/pending-offer rejected). Rebuild candidate 899 verified, promotion backup `.release_backup/20270101-050859`, promoted 898 verified, `launch_unified.py --check` 898.
- Not verified: the running Play session is the pre-HK378 world; actual rise in `socialConversations`, `gatheringConversations` or `practiceExchangeAccepted` requires a safe native relaunch of the promoted release. Existing HK377 colossal under-root hub remains offline-verified/promoted with native relaunch also pending.

## HK377 — Colossal Under-Root World Tree Hub (2026-12-31, offline verified, promoted; native relaunch pending)

- Follow-up to HK376 native playtest (which confirmed `NewWorldTree_v02` loaded cleanly at `(0,45,0)` with `HeelKawnStartupError=""`, `177` ascent colliders, `56` landing guards, `0` unsuppressed civic overlaps, `5` moved nodes, and identified hills `Y=80–120` at `r=200–400`, 3D grass blades poking through `HeartstonePlaza`, and insufficient height/width inside the 1× root hollow).
- Scaled `NewWorldTree_v02` up to **`sx=2.34, sy=1.68, sz=2.34`** (`1838.2 × 2012.9 × 2031.7` studs, strictly under Roblox's `2048`-stud per-axis `MeshPart` cap) delivering **5.48× more under-root floor area** and a **`107`-stud-tall** central cathedral vault (`TrunkCore` lifted to `center.Y + 120` so the entire vault is freely walkable), paired with **6 overlapping shoulder canopy wings** (~`2,800`-stud crown).
- Gentle sanctuary basin leveling (`Terrain:FillCylinder`/`FillBlock`, only when `not Construction.hasComponentsNearXZ(center.X, center.Z, 360)`) clears blocking hills, floors the outer ring with `LeafyGrass`, and uses `Ground` under the plaza so zero 3D grass blades poke through stonework.
- All **8 upgraded Level I Sanctuary Halls** (`Smithy`, `Woodworking`, `Cookhouse`, `Sleeping Lodge`, `Merchant Stall`, `Auction House`, `Storage Shelter`, `Healing Sanctuary`) now sit **underneath the colossal roots** (`r=178–188`; `Merchant Stall` at `r=160` for `26.3`-stud ceiling clearance verified by live Studio raycasts: **8/8 halls clear**, zero low hits!). Upgraded halls feature deep stone foundations, plaster/timber walls, glowing mullioned windows, pitched teal-slate roofs with gold ridges, and porch lanterns.
- Added **192-stud raised cobblestone `HeartstonePlaza`** with inlaid gold compass rays, **tiered golden crystal fountain** (`PointLight` + gentle mist), **2 flanking crystalline reflection pools with mossy stone waterfalls and arched footbridges**, **Grand Root Shrine archway** with glowing tree crest and purple/gold banners, **4 open-air market stalls** with colorful fabric awnings, **12 hanging vault lanterns** warming the mossy root ceiling, **16 hanging emerald vines**, and a **26-stud-wide lantern-and-banner Grand Approach Causeway**.
- Scaled the trunk-hugging `The Great Ascent` (`r=560 → 365 → 980 → 98`, `20`-stud decking + `CorbelBrace` struts), `Community Assembly - Level II` (outward, no trunk clip), and `Imperial Crown Palace` (`top ≈ center.Y + 2182`) with `8` vertical `CrownPier` columns anchored `220` studs into the upper trunk.
- Pushed overlapping resource nodes out to `r=620` (`d < 260`) and set presentation-only `clearRadius = 890`.
- Offline validation: `TEST_HK373_WORLD_TREE.py` **5/5**, `TEST_HK373_SITE_BIAS.py` **3/3**, `TEST_SACRED_PROFILE_371.py` **7/7** (15/15 total); `116/200` locals in World Tree `pcall`, 0 duplicates. Native relaunch/screenshot verification of HK377 remains pending.

## Art - HeelKawn Materials 01 (2027-01-01)

[Art/Materials](Art/Materials/README.md) includes nine original tileable PBR materials, a Blender asset catalog, previews and rebuild scripts. Blender 5.3.1 reopened the isolated library and verified thumbnails, shader connections and 36 packed 1K maps against their PNGs. No Studio playtest or gameplay changes.

## HK375 - First Light and saved games (2026-12-31)

Based on GitHub main 54e3c88 (HK374 timing instrumentation). This revision belongs to the GitHub checkout. It does not incorporate the separate desktop checkout's unpushed World Tree revisions.

- Launch with START_HEELKAWN.bat. The menu's private place includes the pristine profile 371 terrain grid for seed 4401. The verified asset is 18,801,433 bytes, expanding to 114,022,037 grid bytes. The private place is about 173 MB. Opening Studio may take longer. See docs/FRESH_TERRAIN.md for the bake and validation process. Existing save profiles retain their generation and replay paths.
- First Light supports checkboxes and Select all across pages. One confirmation moves explicit selections to .Removed in batches of 40. Protected slots stay in place. Windows closes an invalid SQLite handle on failed load before subsequent archival.
- Starting baseline in Studio reported 248,944 ms to Observe with 234,586 ms in terrain. On the final build, wall time from requesting Studio Play to confirming Observe was 49.782 s including a menu deletion test, and 7.594 s from clicking New Game. Both include the final verification delay. Server selection was at 8,731 ms, terrain at 9,065-9,067 ms, actions ready at 13,409 ms and Observe ready at 13,868 ms. The client reported Avatar ready, the server was running without a startup error, and the disposable checkpoint committed. Timings exclude launching Studio from the desktop. Test setup used the local checkpoint socket with temporary saves and Qwen disabled.
- A trial PasteRegion timed out. An early grid also retained an old ridge. Rebuilt from verified empty terrain, then ran SacredAlignmentAudit in the final Studio playtest with 45/45 checks passing. Cancel preserved 43 disposable slots and Select all archived them across two pages in the first menu test. Confirmed 3/3 archived in the final build. No creator saves were selected or deleted.
- Candidate verified 900 files and promoted release verified 899 files. Targeted Python tests passed 24/24 across TEST_HK375_MENU, TEST_HK341.Sessions, TEST_SACRED_PROFILE_371, TEST_HK373_WORLD_TREE and TEST_HK373_SITE_BIAS. Eight additional isolated Python WorldSlots cases passed. The full older TEST_HK356 suite requires a missing Lua shared library and its symlink case requires a Windows privilege unavailable here.

## HK373 — World Tree Greatwood composition, temperate site bias, and Blender master proposal (2026-12-31, native verified)

- Task 1 (commit `642c8be`): `HKWorldTreePresentation` rebuilt as presentation-only from approved `GreatwoodTreeTemplate` meshes only (`trunk_geom`, `branches_geom`, `leaves_geom`): 3 continuous full-height overlapping braided trunk spans with baked bark/root flare and taper (no stacked collar repeats), 2 `branches_geom` whorls carrying 8 named primary-bough sectors/anchor points across varied heights/angles, 8 named `CanopyAnchor_*` points each parented to 2 overlapping `leaves_geom` clusters (16 total, varied scale/rotation/tint, zero floating), and 10 major + 20 secondary ground ridges (70 `trunk_geom` root sections, bottoms shifted to terrain `ground+0.60`). `OrganicRootGarden` is `ModelStreamingMode.Persistent` so all 70 roots replicate to client at distance.
- Native Task 1 acceptance (fresh disposable `HK373-WTC`, then final `HK373-WTD`): World Tree built with no startup error; `TrunkCore.CanCollide=true`, 177 ascent colliders, 56 landing guards, 120 ascent segments, 6 council seats, council/integration flags unchanged, 2 civic presentation visuals suppressed and **0 unsuppressed civic overlaps**, summit preserved. Composition attributes: trunk sections 3, boughs 8, whorls 2, canopy anchors 8, canopy meshes 16, primary roots 10, secondary roots 20, root sections 70; crown width 986.38 studs, ratio 0.792; visual top below preserved summit datum. Approved Greatwood template, resource nodes, Level I/II geometry and existing saves were not edited.
- Task 2 (commit `06cc04f`): fresh-world-only deterministic ranking of the existing 52-site World Tree candidate list using `WorldGeo.climateAt` plus Terrain Grass/LeafyGrass samples (temperate/jungle favored, winter/desert demoted) before the unchanged safety/refusal checks. Existing saves retain the exact legacy candidate order; the `scenicOnly` refusal path and assertion are unchanged; no `WorldGeo` or terrain-material-policy edits, no save migration. Native fresh `HK373-WTD` selected temperate site `(0,-840)` with **14/17 Grass/LeafyGrass base samples**. The exact HK372 fixed 50-ray sacred terrain identity check returned **50 samples, hash `1995289611` (expected `1995289611`)**; native anchors matched HK372: Sun `Limestone@402.00`, Moon `Limestone@402.00`, Amarith high `Limestone@308.77`; five Amarith landmarks matched recorded surface/material values; 8/8 keepers on dry land. Fresh terrain pass: 17,331/17,331 slices, 765,673,360 voxels, maxHostMs 161.10.
- Task 3 (commit `af17f71`): authored reproducible Blender 4.5.3 bpy master proposal at `Art/WorldTree/Master/v01/` (script, `.blend`, LOD0/LOD1/collision FBX+GLB, 5 PNG review/scale views, metadata JSON). LOD0 **37,432 tris / 18,906 verts**, LOD1 **4,768 tris**, collision proxies **1,100 tris**; named materials `WT_Trunk_Bark`, `WT_Root_Bark`, `WT_Bough_Bark`, `WT_Collision_Proxy` with packed albedo/height maps and UV layers `UV_TrunkBark`, `UV_RootBark`, `UV_BoughBark`, `UV_CollisionProxy`. Authored geometry bounds 92.38 x 76.29 x 127.87 m including buried root margin; visible trunk/spire height 124.6 m; scale reference shows a 1.8 m human and 10 m ruler bands. Recorded in `Art/REVIEW.md` as **proposal v01 PENDING Richard Torres**; **no upload, no Roblox import, no production presentation replacement**.
- Release and evidence: each code task ran `REBUILD_CURRENT.py` -> candidate verify **899 files** -> `PROMOTE_CANDIDATE.py` -> `launch_unified.py --check` **898 runtime files**; rollback backups `.release_backup/20261231-025642` and `.release_backup/20261231-031514`. Screenshot acceptance captures (far silhouette, mid approach, base walk-level, crown) are under `docs/EVIDENCE/HK373/`; structured evidence is `docs/EVIDENCE/HK373_worldtree_art.json`. Task 4 committed code/evidence/captures/docs and pushed `main` as directed.
- Offline validation: `TEST_HK373_WORLD_TREE.py` **3/3**, `TEST_HK373_SITE_BIAS.py` **3/3**, `TEST_SACRED_PROFILE_371.py` **7/7** passed (13/13). `TEST_HK356.py` remains unavailable on this Windows host because `liblua5.4.so.0` is absent (known environment limitation).
- Honest caveats: screenshot captures used client-local clear daytime presentation lighting plus client-side UI/precipitation/flow suppression after the live simulation clock reached night; no server simulation, terrain, attribution or save was changed by capture setup. The world-tree site sits on a green/lowland strip with wider rocky/snowy terrain visible at distance; crown ratio 0.792 is at the upper edge of 0.6-0.8; the full `SacredAlignmentAudit` 45-check script was not rerun end-to-end on WTD, but the exact 50-ray hash and native anchor/landmark/keeper values matched HK372; the Blender master includes trunk/root flare/primary boughs without a leaf canopy and remains **pending Richard Torres review before any upload/import**.

## HK372 — Profile-371 sacred geography restoration, native verified (2026-12-31)

- Implemented mechanism (b): profile-371 sacred terrain is deterministic from fixed `SACRED_GENERATION_SEED=4401` (`WorldGeo.getSacredSeed()`, policy `Profile371FixedSubseed`), independent of the mutable mainland seed. Fresh profile-371 generation skips baked chart pages, generates all owned remote regions and the expanded mainland in disjoint passes with a non-overlap assertion, and preserves `totalMs`/`maxMs` in generation evidence. Legacy 315/321/325 paths and saved layouts remain unchanged; no save migration occurred.
- Reconnected sacred consumers to `WorldGeo` getters: Amarith keeper bases use `getDreamRegion().z`; Township terrain clearings share the scaled site source; GreatRange outcrops derive island/Amarith centers; `maritimeHazard` uses the chart-space half; `amarithChartContains` and lane checks use `sacredWorldScale()`.
- Amarith seams: profile-371 Dream/Amarith surface selection routes through `amarithSurface()` (Sand shores, Grass/LeafyGrass living base, Limestone ivory heights, Rock/Limestone steep). Global terrain material colors remain untouched (`SetMaterialColor` is not used for regional identity). Native foliage evidence reports 4 tint families, 15-blossom palette, 15 emitted blossom colors, 1,446 tinted mesh sprays and 0 tinted wedges. The existing `HeelKawnDreamVeil` lighting authority blends a turquoise/periwinkle/violet client grade using `HeelKawnDreamVeilR` derived from `getDreamRegion()`.
- Native validation: fresh launcher-managed `HK372-FinalA` passed `SacredAlignmentAudit` **45/45** (including eight keepers over dry land, five Amarith landmarks on land, 10/10 lowland rays grounded with Grass/LeafyGrass 9/10 and Ground 0/10, and 3/3 highland cliff rays Rock/Snow). `HK372-FinalB` matched all **50/50** fixed sacred terrain rays (signature hash `1995289611`). Both fresh worlds generated 17,331/17,331 slices and 765,673,360 voxels (A maxHostMs 157.51, B maxHostMs 154.77).
- Evidence and release: screenshot captures are saved under `docs/EVIDENCE/HK372/` and structured evidence in `docs/EVIDENCE/HK372_sacred_geography.json`. Candidate verified 899 files, promotion verified 898 runtime files, launcher check passed 898 runtime files; promotion backup `.release_backup/20261230-192612`. Screenshot E/F captures used a client-local clear-noon presentation preset during a server storm/dusk; no server state or save was altered. Art review against Tidebell/Foldshore/Saltworker remains pending; no assets were uploaded or imported.

## Mainland expansion preflight — offline only (2026-12-30)

- `Game/TEST_MAINLAND_EXPANSION_PREFLIGHT.py` passed four offline checks, verifies all baked chart page hashes and measures 12,041,344 square studs of connected dry central land; its 3× raster model measures 36,127,536 square studs. This model is not implemented terrain and excludes runtime changes. Straight-line source-coordinate distances are approximately 2,546 studs from The Fork to Emberfell, 2,365 to Lapis Ford, and 2,780 between Emberfell and Lapis Ford; actual road lengths and travel times remain unmeasured.
- The current southern outer streamer begins at Z=2400, overlapping the model's approximately Z=4156 extent. Resolve terrain ownership before enabling expansion so streaming cannot overwrite the mainland or saved edits.
- The release builder was repaired with an explicit allowlist for the two committed shared modules, preserving non-script XML, source hashes, terrain page hashes and unique referents. Both modules are now embedded in the canonical place. Candidate verification passed 899 files; promotion passed 898 immutable runtime files; launcher `--check` passed `Verified 898 runtime files` with rollback backup `.release_backup/20261230-112415`.
- The new-world-only large mainland profile is implemented as range profile 371 with a 4,200-stud mainland half-extent, procedural terrain generation, shifted outer-belt ownership, scaled new-world civic sites/resources/routes, and expanded construction/wildlife bounds. Existing saved profiles remain unchanged. No native Studio place was available, so terrain generation, save restoration and travel remain unverified in Play.

## Updater repair — local development checkout remains playable (2026-12-30)

- `UPDATE_AND_START_HEELKAWN.bat` now fetches `origin/main`, allows an equal/ahead checkout to continue to the release check, safely stashes/restores work only when GitHub is strictly ahead, and refuses divergent histories without reset, merge, push, publish or overwrite.
- Current branch state is `main` two commits ahead of `origin/main`; this local development release is therefore the newest checkout and is the one the updater will verify and launch. No remote push was performed.
- `Game/launch_unified.py --check` passed `Verified 898 runtime files` after the updater change. Native Studio remains unavailable in this session.

## First Light startup crash and large-world load optimization (2026-12-30)

- Native screenshot evidence identified the startup abort: `WorldGeo.luau` attempted to write `Terrain.Decoration` from a thread without `PluginOrOpenCloud` capability. Optional `Terrain.Decoration` and `Terrain.GrassLength` writes are now wrapped so missing presentation capabilities cannot abort terrain generation.
- New-world profile 371 no longer blocks First Light on the entire 4,200-stud mainland. Startup loads four essential regions first: the central hub, founding settlement approach, Emberfell, and Lapis Ford. Remaining terrain is generated in bounded background slices and marks `HKLargeMainlandBackgroundReady` when complete.
- Candidate verification passed 899 files; promotion passed 898 runtime files; launcher check passed `Verified 898 runtime files`; rollback backup `.release_backup/20261230-121659`.
- The one-minute target is not yet natively measured because Roblox Studio MCP is disconnected. The screenshot's startup failure is fixed in source and the promoted release, but Play timing and background-terrain behavior still require native verification.

## Celestial observatory startup fix (2026-12-30)

- Native Server output identified the next startup abort at `Celestial.luau:1033`: an optional Lumathis observatory tower had no dry entrance and raised `No dry tower entrance`.
- Replaced the hard assertion with a scenic-only elevated platform fallback marked `TowerEntranceStatus=ScenicOnlyNoDryApproach`; towers with valid routes retain `TowerEntranceStatus=Walkable`. The rest of Amarith/Celestial now continues instead of aborting the whole world.
- Candidate verification passed 899 files; promotion passed 898 runtime files; launcher check passed `Verified 898 runtime files`; rollback backup `.release_backup/20261230-122217`.
- A native retest was attempted after stopping Studio Play, but the launcher refused to start because `Another HeelKawn launcher is using this world collection`. No launcher or save was force-killed or modified; native post-fix confirmation remains pending a safe launcher stop.

## Continuous mainland terrain seam fix (2026-12-30)

- Native live probes showed `HKLargeMainlandBackgroundReady=true`, but terrain rays at ±1,600–4,000 studs returned nil. The asynchronous background path then reported `HKLargeMainlandBackgroundFailures=121`.
- The background-slice approach has been removed for profile 371. Profile 371 now performs one complete serialized deterministic mainland generation before First Light, prioritizing a continuous world over partial fast chunks; old profiles remain unchanged.
- Candidate verification passed 899 files; promotion passed 898 runtime files; launcher check passed `Verified 898 runtime files`; rollback backup `.release_backup/20261230-140837`.

## Sacred geography alignment and Amarith terrain coverage (2026-12-30)

- Profile 371 now uses a profile-aware sacred coordinate transform for celestial mountains, Dream/Amarith region getters, dream queries, veil and maritime lane calculations; legacy profiles retain their doubled chart coordinates.
- Profile 371 terrain generation now runs the deterministic WorldGeo generator for every owned region, including remote celestial and Amarith regions, instead of only the mainland plus flat Rock/Water fallback strips. This removes the exact unowned east/west/northern gap bands and restores physical terrain under sacred assets.
- Luau compile checks passed for `WorldGeo`, `TerrainStrips`, and `Celestial`. Candidate verification passed 899 files; promotion passed 898 runtime files; launcher check passed. Native sacred-tree/Amarith material and grounding validation remains required.
- Current source audit (2026-12-31): fresh profile-371 generation procedurally generates every owned region through `WorldGeo`; `TerrainStrips.luau:276/302` skips the fixed baked chart pages when the world is fresh. Mainland lowland surfaces use `Grass`/`LeafyGrass`, while `WorldGeo.amarithSurface()` returns only `Sand`/`Limestone`/`Rock`/`LeafyGrass`/`Grass`; no purple/teal Amarith terrain palette is implemented. The earlier claim below about fixed-chart preservation and the purple/teal surface policy was inaccurate; the final alignment line was corrected and fresh/native sacred validation remains outstanding.
- Prior status line retained as historical context only: fresh profile-371 generation previously claimed to preserve the fixed sacred chart/Amarith terrain while overlaying only the expanded mainland, and claimed retained keeper save compatibility. Native fresh validation was not completed. Current source behavior is described in the audit note above.
- Final rollback backup for this alignment/palette pass: `.release_backup/20261230-161445`.

## HK356 — save management and World Tree reliability

- Compared both newly supplied HK354 archives byte-for-byte (identical SHA-256), and retained the newer HK355 consolidated baseline, including all artwork, terrain, mesh canopies, lighting and simulation systems. The older archives did not contain additional unique files. The prior HK355 observer nil guards remain intact.
- World removal no longer requires a valid SQLite database or local key. Broken or incomplete worlds are listed with their available diagnostic status; after two explicit clicks the inactive world is atomically moved into the existing `.Removed` archive. Active worlds, linked paths, unresolved Qwen markers and unauthenticated/retired sessions remain protected. No permanent erasure is performed. Recovery is attempted through the existing proof-based procedure even at the unselected title menu. No inference replay. A retired bridge cannot reactivate.
- A private Studio session with an unavailable checkpoint service now stops with an explicit launcher error instead of silently substituting a temporary world. The initial connection probe is bounded at eight seconds. A direct, non-launcher Studio play is still intentionally temporary. Runtime compatibility remains HK347, but `HeelKawnRevision` and the manifest now identify HK356; the launcher prints the revision.
- The World Tree was already present in HK355 source; its original placement search could reject every site and its enlarged spiral entrance was still tested at the old 225-stud radius. HK356 searches 52 deterministic sites (original 12 plus five additional eight-direction rings) and tests eight entrance directions at the actual 675-stud radius. It checks ground, entrance resources, construction and low ascent clearance. The existing 3x tree, ascent, terraces and palace design are preserved. Only the tree's low-part-count visual model is made persistent; physical architecture streams normally. If there is safe ground for the visual tree but no safe full ascent, the noncolliding tree is retained as a clearly marked scenic-only landmark rather than destroying a settlement or generating an unsafe ramp. If no safe center exists, generation is refused and the status is shown. Site placement is recomputed on each start, not a new persistent landmark record.
- In Observer Mode > World overview > World, a View World Tree row focuses the actual generated landmark and reports its current status. This is observer camera movement only, not player teleportation or progress.
- Offline: 24 menu/World Tree/legacy regressions plus four existing recovery tests passed. Site tests execute the actual extracted selection function under Lua 5.4 with synthetic terrain and construction fixtures; they do not emulate Roblox physics. WebSocket tests use disposable saves and read back exact checkpoint bytes. Rebuilt via REBUILD_CURRENT and PROMOTE_CANDIDATE; 896 runtime hashes verified using the actual launcher. Native Windows Studio, actual terrain site availability and actual user save restoration remain unverified. See `docs/HK356_VERIFICATION.md` and `docs/HK356_TEST_RESULTS.txt`.
- Continue the permanent local folder workflow; do not repeat migration or create routine ZIPs. No user save was modified. Stop any existing Studio Play and launcher before replacing the project files or starting HK356.


## HK355 — permanent-folder consolidation and observer guard (2026-12-27)

- Reconstructed the full HK355 release from the verified HK354 archive and creator-uploaded HK355 canonical place and manifest. Before changes, all 895 release file hashes and all 80 embedded source hashes matched the supplied HK355 manifest. The only source changes relative to HK354 were HeelKawnWorld (World Tree placement), GreatRange (10 terrain tiles per pass), and HeelKawnPlayerUI (arrival/parked streaming refresh).
- Corrected the two nil-unsafe `streamPos` expressions in HeelKawnPlayerUI, in both embedded and editable source. No other gameplay script changed from the supplied HK355 place. Updated the affected manifest hashes. This fix has not been tested natively in Roblox Studio.
- Use this permanent project root and `START_HEELKAWN.bat`. Internal compatibility correspondence stays 347 and the canonical place filename remains `HeelKawn_315_BeyondTheVeil.rbxlx`; these are not the development revision. See `BUILD_VERSION.txt`. Do not change legacy identifiers wholesale.
- Permanent local workflow supersedes all older automatic ZIP requirements below: update this same repository, rebuild/promote/verify through the existing pipeline, commit verified changes locally, use ZIP exports only on explicit request. Keep world saves in their existing launcher-managed directory. No world data was imported, modified, or deleted here.
- Native acceptance still outstanding: observer streaming after entering Observer Mode, World Tree placement in an existing developed save without destructive overlap, terrain streaming performance, multi-client authorization, and save/restore on an isolated test copy. Never claim these passed from offline verification.


## HK341
Imported the saved HK340 Edit scripts, NaturePlacement and GreatwoodTreeTemplate from D:/HeelKawn_PRIVATE.rbxlx over the verified HK332 package. The normal launcher now uses a separate Play identifier for save operations, releases the previous slot on a new Play after ongoing inference ends, and handles info, rename, backup and recoverable removal. Permanent saves use the launcher. Direct Studio sessions remain temporary.

Qwen3.5:9b loads through the installed Ollama service with 12 GPU layers requested. The bridge checks identity and reconnects while idle. No automatic model replacement or uncertain request replay. A fresh Play chooses its own world with the same launcher open. A live world cannot be replaced mid-tick.

The canonical game file is Game/HeelKawn_315_BeyondTheVeil.rbxlx. Start with START_HEELKAWN.bat. The private Studio copy is generated for that session only. The source mirror lives in Game/Complete_Embedded_Source. Do not publish private launcher copies.

## HK342
Greatwood now uses its recovered three-part geometry, one accessible harvest target and terrain-only ground checks. Jungle planting follows the existing age and timber rules. Residents consider light preparation before dusk after repeated dark work. A learner may revisit a newer position witnessed for the same teacher.

Native checks in isolated worlds included launcher selection, backup and return to an older slot. At tick 92 the restored world imported ten people, 135 chronicle lines and 129 memory units. All 21 old components were present at tick 133 with three more. Direct Studio observation, player control and a three-unit Greatwood harvest worked. Physical access for the test used temporary character positioning.

## HK343
After a fresh, exact resource proposal loses eligibility, a resident may consider the underlying resource once within 90 ticks. The expired offer remains rejected. Current capacity, needs, a unique feasible local option, recent losses, identity and control all constrain the new decision. The Health panel separates those reviews, dispatcher entries and observed results from exact proposals. Keeper reports now compare two same-place and same-run samples, including negative changes. Inventory acceptance precedes removal of harvested wood. The world picker serializes management clicks.

## HK344
The tutor prefers distinct long-term projects when alternatives exist. Short-lived offers remain available when the resident has few options. An exact response must still pass all fresh checks. Longer testing is needed to measure the acceptance rate. HK343 reached one dispatcher entry and one reported outcome in six proposals.

Five Amarith districts now use their own canopy, understory and flowers. Native inspection found 210 trunks, 420 patches and 15 blossom colors. The test world restored at ticks 133 and 585 with ten names and 30 of 30 wood, stone and fiber counts matching before simulation. At 585 the import reported 500 chronicle lines and 540 memory units. The next checkpoint at 621 retained all three completed mainland assembly halls. Only isolated saves were used.

Continue with longitudinal tests of generations, keeper orders, expedition routes, council follow-through and late-game supernatural progression. The provided development package does not demonstrate indefinite balance.

## HK345
Well and mill workers can change sides after a physical route failure. A finished construction step records the successful approach. Exhaustion, changed orders, missing materials and missing ground grant no completion. Three isolated scenarios ran in Luau and Studio with simulated workers and real vector math. Live council selection and long-range routing still need observation.

## HK348 stabilization pass | observer delivery and native smoke verification

- Verified the opened Studio place through Roblox Studio MCP: `HeelKawn_HK347_PRIVATE.rbxlx`, Edit mode before play, HK347 runtime after play.
- Compared the opened Studio source against `Game/Complete_Embedded_Source` using normalized source fingerprints: all 80 release scripts matched before this pass. The private launcher intentionally substitutes five private-session scripts (`Config`, `WorldSave`, `GenesisBrain`, `VillageLife`, and `WorldMemory` after this pass); they were not overwritten.
- Fixed `ServerStorage/HeelKawn/WorldMemory.luau` raw Chronicle delivery: `flushLogs()` now sends batched raw logs only to authorized observer/creator clients instead of `FireAllClients`. Structured Chronicle requests remain server-authorized and rate-limited.
- Mirrored the exact WorldMemory fix into the opened Studio Edit place. Local and Studio fingerprints match for the edited source (`34344:2219996579`).
- Native Studio smoke verification: fresh world booted, terrain generated (`3677` calls / `97,864,128` voxels), 24 decorative Greatwoods plus biome resources initialized, Qwen connection reached `ready`, simulation reached tick 250, Observer Mode entered, Chronicle returned 30 factual rows, and clicking a Chronicle row produced factual event detail. No `HeelKawnStartupError` or script runtime error occurred.
- Studio Output still reports three copies of `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`. MCP inspection found no reference to `203785492` in place asset properties, attributes, or source outside the diagnostic text; no asset was deleted or replaced. Treat this as an external/stale content warning pending catalog/plugin provenance.
- Remaining native gates: long 15,000-tick run, native save/restore round trip, and multi-client authorization test. The current smoke run is not a release claim.

## HK349 proof-of-concept integration checkpoint

- Live HK347 health snapshot reached tick 7,875 in the isolated Studio world: 180 construction components, 500 retained Chronicle rows, Qwen ready, 0 startup/close-step errors, 403 models, 19,645 parts, 5 council/CreatorBoard records, 3 social conversations, 10 personal discoveries, 1 completed lesson, 36 cooked meals, 98 verified craft outputs, 445 verified door crossings, 173 components in the construction ledger, and a 5,000-tick milestone/save checkpoint already emitted.
- The observed lesson counters (`14` executor attempts, `12` historical `teacher_not_perceived`) were not reproduced as a current startup defect; current knowledge evidence continued through observation, teaching, discoveries and verified craft outputs. No lesson heuristic was changed.
- Identified a valid Chronicle integration seam (stable actor identity exists, but rows only focused recorded locations). A current-participant resolution patch was prototyped in Studio, but **not retained** because it was not rebuilt into the release manifest. The editable source mirror and canonical package were restored to manifest-matching release bytes.
- Identified the actual launch failure during this pass: unmanifested source edits caused `launch_unified.py --check` to reject the package, leaving the Studio world menu at `Choose your world` and dropping `HeelKawnPlayerAction` requests. Restored exact canonical embedded scripts from `HeelKawn_315_BeyondTheVeil.rbxlx`; `py -3 -B launch_unified.py --check` now passes: `Verified 892 runtime files`.
- An uncertain Qwen response also placed the prior launcher in its documented recovery hold (`Chat response lacks explicit terminal completion`). Ollama was stopped and the stale launcher/model processes were cleared; no uncertain turn was replayed and no save marker was deleted. A clean launcher restart should be performed before the next native run.
- Current release remains unchanged and unpublished. No feature integration was accepted from the prototype until it is rebuilt, manifested, and re-verified.

## HK354a release packaging — every update now ships a ZIP

- **Standing rule (creator directive):** every completed update produces a downloadable ZIP of the new version. `Game/PACKAGE_RELEASE.py` is now part of the release pipeline (manifest-hashed): `py -3 -B PACKAGE_RELEASE.py [name]` → verifies release integrity first, zips the whole package excluding developer working artifacts (`.release_backup`, logs, `__pycache__`, candidate files, `.xkcode`), then re-reads the archive and checks every manifest-hashed file is byte-identical inside it. Exits non-zero on any mismatch.
- First package: **`C:\Users\Richard\Downloads\HEELKAWN_HK354_COMPLETE.zip`** (58.7 MB, 2,377 files) — contains all HK354 art changes + the pipeline tools. Proof of self-sufficiency: extracted to a scratch folder and ran `launch_unified.py --check` from inside it → **`Verified 895 runtime files`**; `START_HEELKAWN.bat` present at package root. Scratch extract removed.
- Pipeline order for every future update: edit source → native compile in Studio Edit → `REBUILD_CURRENT` → `PROMOTE_CANDIDATE` → `launch_unified --check` → **`PACKAGE_RELEASE`** → report the ZIP path. Manifest now 895 files (added `PACKAGE_RELEASE.py`). Backups `.release_backup/20261227-000452/`, `-000650/`.

## HK354 art pass — World Tree 3x, natural materials, mesh canopies, Amarith de-village

Three-agent swarm (splotch / tree-Amarith / poly audits) located every defect in the creator's screenshots. All changes built through the pipeline and natively verified in Studio.

- **World Tree is now the tallest thing in the world — 3× (418 → ~1,250 studs).** `HeelKawnWorld.luau:26198` `scale 28→84`, `radius 225→675`; trunk collision diameter and branch-support anchor scale by `scale/28`; the Great Ascent spiral ramp, terraces and Crown Palace all derive from `radius` so they scale coherently (verified live on a fresh candidate world: 621 landmark instances, 363 ramp parts, highest leaf Y=1321, summit Y=1324.7). Site clearance was **decoupled** (`baseClear=225`) so a taller tree doesn't demand a 3× flat plain. **On a restored/developed world the site finder correctly refuses to bulldoze** — console: `[HK346 World Tree] No clear central World Tree site; existing world preserved`. The 3× tree appears on **new** worlds; existing worlds keep their current tree. The Crown Palace on the summit is still fixed-size (follow-up).
- **Homeland trees: real mesh canopies.** `makeTree` now clones the project's existing uploaded Oak/Pine canopy MeshParts (`ServerStorage.HeelKawn.Assets.Vegetation`) as direct `Foliage*` children of the trunk Part, so the Wood-value / harvest-node / depletion-tint contract is untouched. Verified live: **241 mesh-canopy trees, 0 ball-stack trees.**
- **Amarith: flat shard-fans → real leaf meshes.** Root cause of the polygon look: every Amarith leaf was a 3.5%-thick `WedgePart`. `Celestial.prepareMesh`'s `AssetService` bake was **proven Edit-context-only** (server `AddVertex` returns id 0 → `AddTriangle` fails; `CreateMeshPartAsync` content is session-local, `MeshId` empty after save — the `HearthBakeLeaves` flag was a dead end and was removed). Fix: when no baked/imported spray exists, `Nature.template` is set to the project's existing uploaded `GreatwoodTreeTemplate.leaves.leaves_geom` (`rbxassetid://85159643296123`, zero uploads). `Nature.spray` then emits **one tinted mesh** per spray instead of 17 wedges. Verified live: `FoliageMode=GreatwoodLeafMesh`, **1,544 `WoodlandLeafMesh` + 126 `EternalLeafBladeMesh`** across 330 Silverwoods + 9 hero trees; **zero** `WoodlandLeaf`/`EternalLeafBlade` wedges remain. Remaining wedges are legitimate groundcover (MeadowGrass 896, FernFrond/Tip 530 each, BlossomPetal 530, FlowerLeaf 318).
- **Neon splotches → natural materials (decorative only; every PointLight kept so lamps still light).** `DeepRoad.luau` Crystal + Crystal seam → `Glass`, Spore cap → `SmoothPlastic`, House seal → `Metal`; `Underworks.luau` Quartz + Resonator → `Glass`; `Kharadum.luau` Facet → `Glass`; `Celestial.luau:692` DreamGroveCanopy `Neon` → `LeafyGrass`. Gameplay Neon untouched (Frontier ripe indicator, Tyarohan blue vein, campfire/shrine flames, lantern glass that toggles by hour).
- **Amarith de-village / majesty:** `Celestial.luau` `K.city` pavilions `4→2`, radius `11→18`, ring `206→420` stud (grand, not hamlet); main paths `13→9`, pavilion paths `8→6`. The "small village" was **not** a Township leak — the veil physically ejects non-bestowed NPCs; it was Celestial's own intentional `K.city`/`K.hall`/`K.harbor` kit. **Snow caps on Amarith peaks:** `TerrainStrips.luau:351` repaint skipped them because their occupancy rarely matches within `.035`; Snow is never a player edit inside the realm, so Snow cells now repaint with a `.12` tolerance — every other material keeps the strict guard so edits are never painted over.
- **Pipeline:** all 6 edited scripts `loadstring`-compiled natively in Studio Edit; `REBUILD_CURRENT` → candidate 895 → `PROMOTE_CANDIDATE` → **`Verified 894 runtime files`**; all 9 change markers confirmed embedded in the promoted place. Backup `.release_backup/20261226-175346/`. Launched via the real launcher; Qwen loaded locally at start (12 GPU layers); world `World-20261226-143720-6a9b` restored at tick 21,603 with no errors.
- **Canon preserved:** celestial trees remain the sky; sacred color stays rare; no asset uploads; no published changes; creator approval still required for new art (gold-roof pavilion variant, PBR MaterialVariants, uploaded Amarith leaf spray).

## HK353 three-agent swarm: Qwen readiness, realism, load/smoothness

- **Qwen hold — cleared through the supported path, nothing bypassed.** Root cause (agent-verified): the hold was inherited, not the current world's. `World-20261226-101427-6720/Resident_Minds/HK276_inference_uncertain.json` (pid 70032, 13:07:06) was never archived because `recovery_325.model_epoch_ended()` compares against *running* Ollama births, and the live Ollama was born 12:52:09 (before `stamp+2`). `recovery_325.py:58` prescribes the fix verbatim: "Exit Ollama once; HeelKawn reconnects automatically." Did exactly that (stopped `ollama.exe` pid 76596); the launcher auto-restarted Ollama (new epoch 14:42:30), archived the marker as `HK325_uncertain_f2704ea85…​.archived` (evidence retained), and `refresh()` flipped `external_hold` off. Verified live: bridge `/health` `ready=True state=ready hold=False modelReady=True`; in-game `HKQwenConnectionState=ready`, `HKQwenConnectionError=nil`, `ModelWork=Ready`. Note: `refresh()` runs `recover()` across **all** named worlds, so one stale marker in any old world holds every new one — expected behavior, resolved the same way each time.
- **Graphics realism — 4 lighting edits, all canon-safe, zero GPU cost** (Technology already Future; no script writes it). Decisive audit finding: `HeelKawnDreamVeil.luau` rewrites every Lighting property every RenderStep tick, so place-file lighting edits are futile — edits must land in that script. Applied: `ShadowSoftness 0.22→0.55` (L121, soft photographic penumbra — biggest realism gain); day `OutdoorAmbient (128,142,160)→(134,130,120)` (L192, removes the blue cast in shadows per earth/terracotta canon); `ExposureCompensation 0.02−0.06·day → 0.02+0.03·day` (L209, stops muting Future's GI); clear-day `Atmosphere.Haze 0.95→1.25` (L201, real aerial perspective on the far belt). Deliberately NOT changed: Bloom (live `Celestial` value 0.12/1.85 already correct), FogColor, Saturation (would cheapen rare sacred gold/silver), DoF (kept off — would smear distant celestial trees), Sun/Moon trees' `Persistent` (they are the sky). Remaining realism ceiling is **materials**: 1,888 parts are flat Plastic, zero `MaterialVariant`/`SurfaceAppearance` — PBR maps for wood/stone/thatch is the next real step but needs authored textures (creator approval).
- **Load & smoothness — 4 fixes, none change simulation output:** (1) `WorldGeo.luau` charting forced `task.wait()` after **every** terrain slice (3,677 yields → charting was frame-bound, ~60–120 s). Replaced with the same 16 ms budget yield `TerrainStrips` already uses (`yieldIfNeeded()`); heights are final before any write so output is byte-identical. (2) `generateDecorations` 41×41 pass had zero yields — added a periodic yield on the outer loop. (3) `Township.luau:706` `Animals` container → `ModelStreamingMode.Nonatomic` (it has no PrimaryPart, so under any behavior it could never stream out; its 9 children are independent `Atomic` animals). (4) `HeelKawnDreamVeil` cascade `refreshFlow` rescanned `realm:GetDescendants()` (~15k parts) every 2 s forever if the waterfall wasn't contiguous — capped at 10 attempts.
- **Pipeline:** all 4 scripts natively `loadstring`-compiled in Studio Edit (WorldGeo and DreamVeil are CRLF — used single-line anchors / exact `\r\n` replace). `REBUILD_CURRENT` → candidate 895 → `PROMOTE_CANDIDATE` → **`Verified 894 runtime files`**. Verified all 7 markers embedded in the promoted place; source mirror == manifest; place sha == manifest. Backups: `.release_backup/20261226-150222/`. Takes effect on next Play.
- **Honest notes:** GPU p50 was 17.0 ms (at the 60 FPS cap, not idle) before the lighting pass — these changes cost ~0 GPU so that stays. Charting time after the yield fix is not yet measured in a fresh boot (needs a new world). Far-part residency after `Improved` + `Nonatomic` needs re-measurement after the camera travels. Dreamland `Persistent` left as-is (load-bearing for the vista anchor; visual change requires approval).

## HK352 performance pass — measured, one root-cause fix

- **Baseline (native, LibMP MicroProfiler, observer free-fly at tick 32,450, 77,902 instances):** client CPU p50 **15.6 ms / p95 19.7 ms / 1 spike >20 ms in 6 frames**; engine `Sleep` ≈ 237 ms per ~253 ms wall (94% idle); GPU ~16.5 ms. The frame budget was **not** the problem — 16.7 ms is the 60 FPS vsync cap. Server: sim tick ~1.4–5.5 ms, `TS::ArbiterStep` terrain sync ~4 ms at 2x effective speed.
- **Hypotheses tested and rejected (no change made — none were real costs):** 384 enabled BillboardGuis already carry correct `MaxDistance` (26–80); the diagnostic `SetAttribute` block at `HeelKawnWorld.luau:27985–28006` is already 1s-throttled — measured **6 attribute changes in 3 s**; both client `RenderStepped` loops in `HeelKawnPlayerUI` already early-out in observer/modal and throttle the `mouse.Target` raycast to 80 ms. The 9.4 KB `HeelKawnMilestone15000` replicated string is one-time, not per-frame.
- **Root cause found:** client held **42,061 parts while only 4,791 were inside the 768-stud `StreamingTargetRadius`**; 21,808 were >4,000 studs away. Per-container: `HeelKawnDreamland` 15,374 (Persistent, all far), `HeelKawnCelestial` 6,050 (Folder), `HeelKawnDreamVeilLocal` 384 (client Folder), `HeelKawnWorld` 18,063 (Folder, 4,718 far), `Animals` 217 (Default model, **no PrimaryPart**, all far — provably never evicted). `StreamOutBehavior` was already `Opportunistic`, so that was not it.
- **Mechanism (per Roblox docs):** `StreamingTargetRadius` is a stream-*in* cap; the engine "may retain previously loaded instances beyond the target radius." Under `Workspace.ModelStreamingBehavior = Default/Legacy`, Models replicate at join and "are never streamed out unless an ancestor is streamed out" — so pivotless/`Default` containers (`Animals`) and Folders' parts stay resident forever. This property is **non-scriptable, Studio-only**, set in place XML (`<token name="ModelStreamingBehavior">`).
- **Fix applied via pipeline:** `ModelStreamingBehavior` **0 (Default→Legacy) → 2 (Improved)** in the canonical place (`HeelKawn_315_BeyondTheVeil.rbxlx`, Workspace properties). Under `Improved`, `Nonatomic`/`Default` Models stream per-descendant and the container streams out with its last part; Models are not pre-sent at join. Verified safe: the client never reads `HeelKawnWorld` directly (all data via remotes); Dreamland readers only touch model *attributes* (`AmarithObservatoryCenter`) and the server's `vistaAnchor` replication focus brings the island in when a player nears it; `Animals` is 9 independent `Atomic` sub-models. Pipeline run: candidate 895 → promote → **`Verified 894 runtime files`**. Previous place retained at `.release_backup/place_before_streaming_fix.rbxlx` and `.release_backup/20261226-142614/`.
- **Takes effect on the next Play** (place property). Verification to do on next launch: client far-part count should drop well below 42k and `Animals` should evict at range; re-run the LibMP free-fly sample for p50/p95. If any Model is unexpectedly missing at join, the single revert is `ModelStreamingBehavior` → `0`.
- Not changed (deliberately): Dreamland `Persistent` flag (its readers and the vista anchor make it load-bearing; `Improved` addresses the container behavior instead), sim tick cost (legitimate), terrain sync (inherent to the streamed chart).

## HK351 release pipeline and first pipeline-built source change

- **Root cause of every prior "unmanifested edit" failure:** all build/check scripts were pinned to superseded releases (`STATIC_315.py` asserts correspondence==315/77 sources; `REBUILD_315.py`/`REBUILD_326.py`/`REBUILD_332.py` assert 77/79 sources and write `MANIFEST_UNIFIED.json` in place). No script in the package could reproduce the 347 manifest, and `lxml` was not installed under `py -3` (Python 3.15), so no rebuild had ever been runnable on this machine. `liblua5.4` is also absent, so the offline `lua_test_harness` compile path is not runnable here; the earlier "adapted Luau compile" claims were never executable locally.
- **Permanent workflow (all non-destructive until the explicit promote step):**
  1. edit `Game/Complete_Embedded_Source/**.luau`
  2. native compile check: write the identical edit into Studio Edit via `multi_edit`/Source replace (HeelKawnWorld is CRLF — use single-line anchors) and `loadstring` it. This is the only authoritative compiler available locally.
  3. `py -3 -B REBUILD_CURRENT.py` → builds `HeelKawn_315_BeyondTheVeil_CANDIDATE.rbxlx` + `MANIFEST_CANDIDATE.json` from the canonical place; asserts non-source XML C14N equality, source hash equality, `set(place scripts)==set(source_sha256)`, terrain page digests, launcher substitution counts. Never touches canonical place or `MANIFEST_UNIFIED.json`.
  4. `py -3 -B PROMOTE_CANDIDATE.py` → verifies candidate manifest (895 files), backs up current manifest+place to `.release_backup/<stamp>/`, swaps candidate→canonical and manifest→unified, re-hashes canonical place, drops candidate key, runs `verify()`; on failure rolls back manifest+place (source edits remain on disk).
  5. `py -3 -B launch_unified.py --check` must print `Verified 894 runtime files`.
  - `verify_release.verify(root, manifest='MANIFEST_UNIFIED.json')` now takes a manifest argument (default unchanged, so existing callers are unaffected).
  - New release files: `REBUILD_CURRENT.py`, `PROMOTE_CANDIDATE.py` (both manifest-hashed).
- **First pipeline-built change — Chronicle participant focus** (accepted into release, correspondence 347, sources 80, files 894):
  - Server (`HeelKawnWorld.luau`, before `chroniclePage`): new observer/creator-authorized `chronicleFocus` action, 0.5s throttle, validates `identity` ≤160 chars and integer `requestId`, resolves `people` then `playerPeople` by `identityKey` for a living resident with a model, returns `{type="chronicleFocus",requestId,available,name,position}`.
  - Client (`Chronicle.luau`): `focusRequestId` upvalue; row click first asks the server for the actor's current position and fires `HeelKawnChronicleFocus` with `place="Current participant: <name>"` (existing PlayerUI branch shows that title); falls back to the original recorded-location behaviour when unavailable, unauthenticated, no identity, or on 2s timeout. Stale responses are ignored via `wanted~=focusRequestId`.
  - Native Studio compile: both scripts `loadstring` clean; marker counts server 3 `chronicleFocus`, client 2 `chronicleFocus`/4 `focusRecorded`, identical in source mirror and promoted canonical place.
  - Behavioural verification in a live Play session is **not yet done** (creator observes; not run here).
- **Knowledge transmission audit (no code change):** the Session-50 witness re-arm fix is present (`HeelKawnWorld.luau` 5084–5085). The 12 `teacher_not_perceived` outcomes are historical and flat from tick 5000→15000 (one attempt in that window, completed). Perception 24 studs ≥ witness 12 studs, learner closes to 5 — no radius mismatch. `studyRememberAttempt` (4893) persists attempts so abandoned intents stop being reconsidered. The real signal is throughput (≈1 attempt/10k ticks), upstream of perception — a candidate for a later bounded investigation, not a defect.
- Backups retained: `.release_backup/20261226-132832`, `-133151`, `-133236`. Canonical world never overwritten outside the promote step; no saves touched; nothing published.

## HK350 current-truth and 15,000-tick verification

- Restored release integrity before native work: `py -3 -B launch_unified.py --check` passed with `Verified 892 runtime files`. No source/manifest bypass was used.
- Validated all 10 local world slots directly through `named_worlds.validate`; all were physically valid. The launcher’s initial “World directory missing or linked” error was caused by selecting through a stale/held launcher session, not corrupt databases. Existing launcher lock was preserved; no lock file or world was deleted.
- Native MCP resumed `World-20261226-101427-6720` at generation 111 / tick 11125. Restore log confirmed 10 people and 3,332 memory units. The world advanced to the built-in 15,000-tick milestone in Studio.
- 15,000-tick milestone evidence: 11 living residents, 188 construction components, 4,163 structured memory units, raw Chronicle retained at 500 rows, stockpile 240 wood / 44 stone / 61 food, 10 reciprocal social conversations, 30 gathering arrivals / 26 finished visits, 10 personal discoveries, 2 completed lessons, 15 lesson attempts, 12 `teacher_not_perceived` outcomes, 2 technique observations, 2 technique teaching events, 153 verified craft outputs, 63 meals cooked, 2 completed projects, 43 Qwen/model-backed decisions, 4,563 Genesis decisions, 111 fresh-response reviews, 10 successful experiments, 1,678 verified door crossings, 52 verified home entries, 376 wood and 107 stone deliveries.
- The run stayed healthy: `HeelKawnStartupError` empty, runtime stage `Running`, repeated saves advanced to generation 130 / last save tick 14927, and terrain reports continued with zero terrain write failures. Qwen was in the existing documented `hold` state after an uncertain prior response; it was not forced or replayed. The simulation continued autonomously.
- Chronicle retention result: the 500-row raw Chronicle is a presentation buffer, not the only history store. At tick 15,000 the restored world retained 4,163 structured memory units while the raw buffer remained 500. `WorldMemory.exportState()` persists `chronicle`, `memoryUnits`, and `historicalArchive` separately; the restore log imported 3,332 memory units. Historical archive capacity is 768. This means older factual events are not necessarily lost when they leave the 500-row raw view; structured/archive retention still has bounded capacities and must be paged through the structured endpoints.
- No gameplay source was changed in this verification pass. The established pipeline remains: edit `Complete_Embedded_Source` → run `REBUILD_315.py` on a disposable candidate → run `STATIC_315.py` and `launch_unified.py --check` → launch private candidate → native Studio verification. Never launch an unmanifested source edit.
- Remaining blockers: Qwen uncertain-response recovery must be resolved through the launcher’s protected recovery workflow before claiming fresh Qwen influence; native save/restore reopening after this exact 15,000 milestone remains to be performed; Chronicle actor-to-current-person focus is still a candidate integration, not accepted code.

## HK346 to HK347 | 3D world and art

HK347 includes the public World Tree, varied Greatwoods and grove work from the HK346 launcher copy. Retain the portable launcher settings from HK345. No session credentials belong in a template.

Use START_HEELKAWN.bat. In Observe, open World Overview and choose the northern or southern islands from World. Camera travel gives no items, claims or simulation achievements. The original 17,800 × 13,964 study area now has matching north and south belts, including water. Total footprint is 745,677,600 square studs. There are 56 island sectors per new belt. Mainland terrain pages and save coordinates remain in place.

WorldGeo and GreatRange share the height function. Nearby players and authorized observer cameras request 128-stud tiles in order of distance. Empty ocean uses two aligned fills. Visited terrain stays resident on the server to avoid overwriting edits. Decorative Greatwood clones retire outside viewing range. They have no yield. These are geographic additions. Outer economies, fully populated biomes, extended construction persistence, NPC voyages and a multi-hour memory profile are still open.

In Studio the temporary playtest reached tick 275. The observer buttons visited both belts. Terrain rays hit basalt, grass, snow, slate and outer water. At two viewpoints, 100-frame samples each showed median 60 FPS and 18 ms p95. One terrain tile took up to 6.82 ms in this sample. This excludes the rest of the frame and makes no performance guarantee. Verify sustained exploration, low-memory hardware and fast-travel pop-in next.

Read 00_READ_FIRST.md before changing artwork. Art/REVIEW.md and Art/validation.json cover three review studies. All approval decisions belong to Richard. These studies are not live assets.

## HK357 — integration focus
Four scripts changed: WorldMemory, HeelKawnWorld, Conclave, Chronicle. Actual accepted council events and bounded observed decisions now appear in existing Chronicle. Raw log authorization and stale lesson retry corrected. See docs/HK357_CANON_AND_IMPLEMENTATION_AUDIT.md and docs/HK357_VERIFICATION.md. Native acceptance outstanding; preserve HK356 saves and all art.


## HK358 — Learning continuity (offline candidate)
See docs/HK358_VERIFICATION.md and Game/CHANGES_358.patch. 51 focused and prior regression cases passed; two historical harness failures reproduced on HK357. Do not mark native acceptance complete. Next: verify the complete learning chain in native isolated world and fix actual remaining bottlenecks; investigate Qwen and runtime performance without sacrificing autonomy.

## HK359 — grounded social exchange and shared instruction boundaries (offline candidate)
One live script changed: HeelKawnWorld. Existing reciprocal social exchange can select the person's actual recent project status/difficulty or current bodily need alongside practiced techniques, named artifacts and ordinary conversation. Both participants retain the other person's actual statement and evidence in bounded personal memory; the factual Chronicle persists the same transcript. No new projects, resources, knowledge or promises are created by the conversation. A trust change closes an invalidated offer without recording a successful conversation. Direct incarnation instruction requests respect existing remembered refusal/retry cooldowns. Corrected two missing dependencies in the historical TEST_EVOLUTION_306 fixtures; all 11 cases now pass. See docs/HK359_VERIFICATION.md and Game/CHANGES_359.patch. Native social frequency, reciprocal dialogue depth, save/restore and teaching rates remain unverified. Next: connect actual conversations to independently evaluated assistance and cooperation without making a report itself an agreement; check performance and persistence in Studio when available.

## HK360 - Conversation-informed assistance (offline candidate)
One live script changed: HeelKawnWorld. A listener's actual recent hunger report can enter the existing weighted help decision, including an early free-task boundary and full decision menu. Revalidate local physical contact, living stable identities, body/control epochs, trust, current need and donor surplus before issuance and independent acceptance. No remote pursuit, automatic promise, new authority or free food. The existing hunger dispatch now responds to this particular offer before the ordinary eating threshold, and the existing meal-consumption path debits one real ration only after acceptance. Outcomes link to the originating conversation, block repeat attempts on the same retained report, and retain the existing bounded memory limits. New 11/11 source-connected tests, prior 69/69, 896 runtime hashes, 80 embedded scripts and unchanged artwork/terrain/geometry. See docs/HK360_VERIFICATION.md, docs/HK360_TEST_RESULTS.txt and Game/CHANGES_360.patch. Native simulation, frequency of actual help, checkpoint continuity and all remaining broader acceptance checks are outstanding. Next: observe conversation-to-action outcomes in native Studio, then integrate blocked-project reports with existing voluntary material exchange/construction assistance; preserve the player's and residents' freedom to decline.

## HK361 - Shelter-report material exchange (offline candidate)
Quantified personally reported wood/stone shortage from a live shelter plan can enter the existing local barter menu using the listener's remembered conversation. Bound identity, current project/need, reciprocal interest, capacity, reserves, trust and direct contact revalidated before the existing transaction commits. No automatic gifts or construction success. Outcome linked to Chronicle; stale/ended reports cannot replay while retained. New 10/10 source-connected tests and prior 80/80 passed. Actual pipeline verified 896 runtime hashes, 80 embedded scripts, unchanged terrain and artwork. Full native behavior and construction follow-through remain unverified; see docs/HK361_VERIFICATION.md and docs/HK361_TEST_RESULTS.txt. Next investigate whether real acquired materials lead to resumed physical construction, and whether other existing high-priority decisions starve social/learning options.

## HK362 - Active village housing integration (offline candidate)
The HK361 shortage report was gated on a legacy shelterSite that active Township housing does not require. A selected housing-supply desire now records a live minimum 16-wood house project; mere enumeration does not. Existing village projects can report their actual outstanding minimum without a legacy site. Legacy modular report branch remains. A completed targeted barter records scalar receipt evidence for the recipient; the current planStep only links to that receipt when the same project subsequently obtains a homeSite and nonempty installed rows from Township.build. No automatic construction, forced cooperation, invented material provenance or proof of occupancy. Eight new and 90 previous tests passed after rebuild (98 total); two targeted HK361 failures reproduced. Township geometry/payment boundary controlled in fixtures; native Studio and real simulation rates unverified. See docs/HK362_VERIFICATION.md and Game/CHANGES_362.patch. Next investigate early scheduler starvation and the gap between active village templates and the older modular construction capabilities.

## Permanent repository consolidation (HK362 gameplay unchanged)
One Git-ready root, original creator documents retained, historical Studio copy moved into Studio/Archive, byte-preserving Git attributes, local-only setup script, and export exclusions for .git and private local files. No gameplay changes, native test, GitHub push, or save edits. See docs/REPOSITORY_SETUP.md.

## HK363 - Autonomous architectural integration (offline candidate)
Restored local modular housing planning, payment and physical labor; repaired preferred-but-unaffordable alternative selection, removed automatic whole-lodge furnishing, preserved old-world home assignments and removed founder profession quota. Civic tasks compete with personal intentions. The legacy workshop blueprint and explicit player commissions remain. See docs/HK363_VERIFICATION.md.


## HK364 - Startup regression corrected and native release gate passed
Roblox Studio logs identified the actual startup regression: `ServerStorage.HeelKawn.Construction:257: Expected <eof>, got 'end'`, surfaced through `ServerScriptService.HeelKawnWorld:73` while loading the `ConstructionMind -> Construction -> Config` dependency chain. Removed the extra `end`, rebuilt and promoted through the permanent pipeline, and passed native release gate: launcher-generated private place opened, Play initialized, First Light completed, Observe mode entered, `Kernel.init done`, terrain generation completed, biome/environment systems initialized, fresh world started, autosave service active, and native inspection found 10 residents with no startup error. The repeated `rbxassetid://203785492` type-mismatch remains an external cosmetic warning. This correction is now the playable baseline for the next bounded integration pass.

## HK364 - Physical architectural component contract
Added backward-compatible physical architectural component definitions (`wooden_window`, paired pitched roof halves and ridge) with explicit architectural roles, costs, support types and connection metadata. Construction now exposes architectural clearance validation and rejects architectural components that clip existing authoritative geometry before payment/mutation. Native Edit compilation passed for Config, Construction, ConstructionMind, Person and HeelKawnWorld; release integrity passed 896 runtime files. Full physical opening semantics, suspended ambition resume, focused tests and newly built native verification remain outstanding.

## HK364 - Composable resident architecture metadata
Added persistent shelter architecture metadata to each resident project: purpose, deterministic seed, roof/wall/window/foundation preferences and revision. `ConstructionMind.chooseArchitecture` now derives composable architectural possibilities from resident identity/project and local context and returns the selected descriptor with planning traces; it does not impose a whole-house sequence. Native Edit compilation passed for Person, ConstructionMind and HeelKawnWorld; release integrity passed 896 runtime files. Physical roof/window/door components, suspended-ambition interruption/resume and newly constructed native visual acceptance remain outstanding and are not claimed.

## HK364 - Genuine pitched facade recovery and bounded visual retry
A second architectural pass replaces the preliminary rectangular-only skin with a native pitched facade emitted from the resident construction completion hook. Newly completed structures now receive visibly sloped roof halves, ridge beam, gable framing, separate window frames/panes/mullions, door jambs and a foundation course, all anchored non-collidable/non-queryable facade geometry outside authoritative ConstructionComponents. The facade is rebuilt from completed records and does not alter payment, support, navigation or overlap authority. `HeelKawnVisuals` now tracks bounded retry count, backoff deadline, reason and terminal failure state for missing visual assets instead of allowing unbounded or ineffective retries. Native Edit compilation passed for HeelKawnWorld; release integrity passed 896 runtime files. Newly constructed visual acceptance and ConstructionMind style-choice/ambition-resume coverage remain outstanding and are explicitly not claimed.

## HK364 - Permanent modular architecture recovery
Recorded the permanent requirement that autonomous resident construction must recover original village beauty through reusable modular roofs, beams, walls, windows, foundations, doors and decoration, while preserving free resident design and rejecting clipping, overlap, floating, burial or blocked entrances. Audit found the regression seam: autonomous ConstructionMind plans never invoke the original `Township.dress`/`VillageArt.house` detail emitters and therefore render valid but boxy primitive structures. Reused the authoritative `Construction.buildVisual` path and added non-colliding, non-queryable architectural skins for roofs, walls and floors (eaves, ridge beams/caps, corner posts, window surround/mullion and foundation trim); these details are presentation-only and do not bypass placement, support, payment or navigation validation. Added focused ConstructionTest coverage for modular detail presence and nearby placement evaluation. Native Studio Edit compilation and a launcher-managed smoke run passed; the resumed place retained 10 residents and 270 authoritative construction components. Architectural detail count was 0 in the existing resumed save because no newly completed post-change components were observed; full facade recovery on a newly completed autonomous structure remains outstanding. Existing saved buildings and authored structures were not regenerated.

## HK364 - Native managed-world verification and retry-safe integration
The launcher-managed disposable world was restored natively through the permanent launcher and continued from checkpoint tick 1127 to tick 1835. The run restored 10 residents, 981 memory units and 500 Chronicle rows; construction and resident activity continued. Qwen recovery archived the prior uncertain turn through `--restore-qwen` without replay, and the resumed managed world later reported a received Qwen response with 3 choices applied. Observe mode exposed storm presentation darkness, while terrain, World Tree, foliage and construction remained present. A focused integration correction now prevents `HeelKawnVisuals` from permanently tagging construction/vegetation nodes before mesh validation; failed or unavailable assets remain retryable and source primitives stay visible. `ResidentMind.reconsider` now clears an interest when current needs, inventory or free capacity make it ineligible, preventing stale interests from surviving changing conditions. Offline autonomy tests were unavailable because the machine lacks `liblua5.4.so.0`; the release pipeline itself passed: candidate 897 files, promoted release integrity 896 files, `launch_unified.py --check` passed. Native post-change smoke was not rerun after promotion; no saved world was intentionally modified.


## HK364 Slice 01 native visual correction — Root Sanctuary and foliage clearance (2026-12-27)

- Fixed a native startup/build defect in the new World Tree sanctuary: four sanctuary `part(...)` calls passed `Vector3` to a helper requiring `CFrame`, causing `[HK346 World Tree] Unable to assign property CFrame. CoordinateFrame expected, got Vector3` and rolling the entire landmark back. Corrected Lantern, NoticeBoard, ThresholdPost and ThresholdLintel placement calls to `CF(...)`.
- Added a bounded presentation-only clearance marker for the public Root Sanctuary arrival ring (`VegetationPresentationClearRadius=230`). It preserves resource nodes, positions and harvest values; clients suppress only vegetation presentation inside the marked public footprint.
- Fixed the client presentation regression where legacy `Foliage*` parts were restored after `HKCanopyMesh` replacement. Suppressed nodes and nodes with live canopy/trunk replacements now keep legacy foliage hidden.
- Pipeline: native Studio Edit loadstring compile passed for `HeelKawnWorld` and `HeelKawnPresentation`; `REBUILD_CURRENT.py` produced 897 candidate files; candidate verifier passed 897; promotion backup retained at `.release_backup/20261227-170602`; `launch_unified.py --check` passed `Verified 896 runtime files`.
- Native launcher-managed fresh place verification: one launcher and one Studio; `Kernel.init done`; terrain `3677/3677`; environment grid and biome resources initialized; no World Tree CFrame exception; `WorldTree`, `OrganicRootGarden`, `AncientWorldTree`, `The Great Ascent`, four terraces, palace and `Root Sanctuary - Level I` present. Runtime attributes: `clearRadius=230`, `suppressedNodes=11`, `roots=120`. Client check: every legacy `Foliage*` child under the 11 suppressed nodes had `Transparency=1`.
- Visual evidence: clean native world capture was obtained with UI hidden, but the client camera controller reclaimed the camera before a reliable tree-framing screenshot; the hierarchy and client transparency checks are the accepted evidence for this pass. The known external `rbxassetid://203785492` type-mismatch warning remains cosmetic and unresolved.


## HK364 Slice 02 native integration — Community Assembly provisional geometry (2026-12-28)

- Creator-approved Slice 02 blockout integrated as provisional runtime geometry after fitting to the actual World Tree ascent. The concept file's literal 18-unit datum was not used. The level is anchored to ascent segment 15 at runtime.
- Added `Community Assembly - Level II` inside the existing WorldTree generation block with: arrival landing and collidable bridge, admission gateway geometry, Grand Assembly Hall, 12 equal community seats, Treaty Gallery, Mediation Gallery, Accord Archive, three gallery bridges, two noncolliding support branches fitted to the upper deck branch, and a non-open Level III reserved marker.
- Level II runtime attributes deliberately remain explicit: `GeometryOnly=true`, `AdmissionImplemented=false`, `DiplomacyImplemented=false`, `LevelIIIClosed=true`, `CommunityCapacity=6`. No fake treaty, war, leader, delegate, inventory escrow or Chronicle success was added. Existing governance/Chronicle systems were audited and retained for a future authority slice.
- Corrected the first native prototype's local-frame defect: branch-tangent/radial offsets were being applied as world Y offsets. Floors, roofs, seats, gallery bridges and archive placement now use a fitted local Level II frame. Corrected the archive bridge endpoint and support branch origin after native inspection.
- Native Edit compile passed for `HeelKawnWorld.luau`. Candidate rebuild/verify passed 897 files. Promotion backup retained at `.release_backup/20261228-113739`. Promoted runtime integrity passed 896 files.
- Native promoted Play evidence: `Kernel.init done`; terrain `3677/3677`; `Community Assembly - Level II` present; 129 descendants; 66 colliders; all four floors collidable and aligned at Y≈217.38; Level II parts ranged Y≈217.38–226.48 with zero parts below Y=200; 12 seats; 3 gallery bridges plus arrival bridge; Level III closed.
- Route limitation: `character_navigation` could not find a route from the player's actual spawn at `(400,58,1308)` to the World Tree/Level II coordinates. This is not claimed as a Level II route pass; a dedicated native approach scenario from Level I/arrival remains required.
- Visual limitation: the client camera controller reclaimed the camera before a reliable Level II composition screenshot. The hierarchy, collider, alignment and native runtime checks are valid; no screenshot is claimed as final artistic acceptance.
- Known external asset warning remains: `rbxassetid://203785492` type mismatch.


## HK364 World Tree presentation and Screenshot Mode correction (2026-12-28)

- Corrected the civic presentation overlap without deleting roots, moving resources or changing the gameplay trunk: only noncolliding `HKOrganicRoot`, `HKCanopyMesh` and `HKTrunkMesh` presentation parts whose bounds intersect Level I/II civic bounds are marked `HKCivicPresentationSuppressed`, made transparent and removed from shadowing. Native runtime reported `CivicVisualsSuppressed=116`, while `TrunkCore.CanCollide=true` and all 120 organic root segments remained.
- Tightened the World Tree observer overview camera in `HeelKawnPlayerUI.luau` from the distant 1100-stud compressed view to a closer civic-focused shot.
- Added a persistent high-priority `HeelKawnScreenshotMode` ScreenGui and `ScreenshotModeToggle` button in `HeelKawnInterface.luau`. It snapshots every other PlayerGui ScreenGui Enabled state, hides them while leaving the button visible, sets `HUDHidden=true`, and restores the exact prior states on exit.
- Native verification: Screenshot Mode click disabled 19 other ScreenGuis, changed button text to `Exit Screenshot Mode`, and set `HUDHidden=true`; second click restored the prior states, returned button text to `Screenshot Mode`, and set `HUDHidden=false`.
- Candidate verification passed 897 files; promoted runtime integrity passed 896 files; rollback backup retained at `.release_backup/20261228-134221`.
- The known external `rbxassetid://203785492` warning remains unresolved and unchanged.


## HK365 controlled World Tree presentation rebuild (2026-12-28)

- Replaced the oversized `GreatwoodTreeTemplate:ScaleTo(84)` landmark presentation with a deterministic controlled organic tree: tapered trunk segments, eight primary bough curves, bounded canopy clusters, terrain-grounded root garden, and no monolithic leaf/slab presentation. The approved Greatwood template remains preserved for ordinary nature use.
- Removed the old second model pivot drift and grounded the controlled tree to sampled World Tree terrain: native runtime `treeBottom=75.85` against `Base.Y=74.85` with a 1-stud contact offset.
- Corrected cylindrical bough orientation to align Roblox cylinder length with segment direction. Native controlled candidate reports: tree bounds approximately `826.57 x 1106.52 x 654.89`, 86 presentation parts, maximum individual part axis `82.5`, `OrganicRootGarden=120` root parts, and `TrunkCore.CanCollide=true`.
- Candidate verification passed 897 files; promoted runtime integrity passed 896 files. Rollback backup retained at `.release_backup/20261228-173611`.
- This release deliberately does **not** claim full World Tree structural destruction. Existing authoritative terrain excavation/backfill, vegetation depletion/removal/regrowth, Construction damage/removal/salvage, and Stewardship repair/strike systems remain the supported mutation paths. No fake World Tree damage API was added.
- Full native close-up artistic acceptance remains open because the managed camera was repeatedly reclaimed by the player controller during automated captures. The controlled rebuild removes the verified oversized template mechanism and giant slab-like presentation, but creator review of the close silhouette, civic fit and first-layer beauty is still required.
- No measured startup optimization was applied. Existing terrain generation/yields were preserved; stage timing is still required before selecting a safe performance change.

## HK365 World Tree canopy placement correction (2026-12-29)

- Native dump caught a real regression in the fuller organic-tree pass: canopy/crown leaf meshes were spawning at sanctuary altitude (Y ~99-275) at 135-200 stud scale, producing the pale blades/ground blobs at the Level I/II pavilions. Root cause was the whole-model `PivotTo` grounding shift double-translating parts already authored in world space, plus unbounded leaf-cluster scale.
- Fix: removed the procedural-tree pivot shift entirely (parts are authored from `center`/`groundPos` and terrain-follow via groundPos/buttress/root sampling), and clamped every canopy cluster to a 5.5x mesh scale (~82 studs max). Cylinder bough orientation kept on the proven `Angles(0,pi/2,0)` X-axis convention matching the existing `cylinder()` helper.
- Clean single-session native verification after stale-process reset: `canopy low=0 high=42 maxAxis=82.5`, `TrunkCore.CanCollide=true`, `roots=120`, no World Tree/startup script errors; terrain 3677/3677 and autosave/session gates normal.
- Candidate 897 verified; promoted with rollback backup `.release_backup/20261229-051442`; `launch_unified.py --check` = 896 runtime files.
- Still open and honest: overall tree art direction (silhouette beauty, crown massing, summit/pavilion integration) is not final; primitive procedural cylinders have hit their limit and the permanent quality path remains an authored/imported tree asset at controlled scale. Full World Tree structural destruction/repair ledger is also still a separate slice; existing LandWorks/Trench/vegetation/Construction/Stewardship/WorldSave paths remain the supported mutation systems.

## HK366 Person spark restore compatibility (2026-12-29)

- Launcher playtest hit the save guard: deserializeWorld pcall failed with `ServerStorage.HeelKawn.Person:499: attempt to index nil with spark`, so the world correctly refused to half-restore.
- Root cause: Person:sparkState assumed a live colon self and a table spark; a detached/dot-style call or legacy/partial person record could pass nil self or a non-table spark during restore.
- Fix: sparkState now returns an empty table for non-table self and lazily (re)initializes spark plus its sub-tables (ambitions/places/events/projects/experiments/outcomes). Spark is regenerable experience state; inventory, identity, construction, continuity and the save-protection guard are unchanged.
- Qwen HK276 uncertain-response marker in World-20261229-053341-0a83 handled via the documented supported recovery: Ollama exited once so launcher recovery archives the marker on next start; no marker, bridge file or save was manually deleted and no response was replayed.
- Candidate 897 verified; promoted with rollback backup .release_backup/20261229-055551; launch integrity 896 runtime files.
- Native continuation through `HEELKAWN_LIVE.bat` and the managed launcher resumed `World-20261229-053341-0a83` at generation 4 / tick 201. The saved world menu displayed `Session snapshot 4 · Tick 201`; `Continue & Observe` entered the restored world without the prior `Person:499` error. Server inspection found `HeelKawnWorld`, 10 Humanoid resident models, `WorldTree`, `AncientWorldTree`, `OrganicRootGarden` (120 root parts), `TrunkCore` (`CanCollide=true`), Root Sanctuary Level I and Community Assembly Level II. `HeelKawnStartupError` was empty; Qwen reached `ready` with no connection error; terrain completed `3677/3677` writes (`97,864,128` voxels). This is native restore/startup evidence, not final tree-art or long-run civilization acceptance.

## HK370 screenshot defect correction — replacement-arrival foliage guard (2026-12-29)

- The final client audit isolated the last ordinary-tree edge case: a legacy `Foliage1` could arrive before the authored replacement, then remain visible when `HKCanopyMesh` arrived because the one-time scan had already passed.
- `HeelKawnPresentation.check()` now hides legacy `Foliage*` both when they arrive under an existing authored replacement and when the authored replacement itself arrives. The marker/restore watcher remains in place for fallback and replication timing.
- Native Edit compilation passed for `HeelKawnWorld`, `HeelKawnVisuals` and `HeelKawnPresentation`; candidate verification passed 897 files; promoted runtime integrity passed 896 files; final rollback backup `.release_backup/20261229-095532`.
- World Tree metrics remain: 131 connected rods, 17 canopy clusters, 0 decorative wires, 0 old continuous rails, 56 landing guards, 177 ascent colliders, 120 roots, 10 residents and no startup error.

## HK369 screenshot defect correction — final ordinary foliage race guard (2026-12-29)

- Final native client inspection found one late-streamed ordinary tree could still show legacy `Foliage1` after authored `HKCanopyMesh` replacement because the marker replicated after the one-time presentation scan.
- Fixed the central `HeelKawnPresentation.check()` lifecycle with a parent-replacement test and an `HKLegacyFoliageHidden` attribute watcher. Late-arriving legacy foliage now hides as soon as the replacement/marker is present; gameplay trunk/resource anchors remain untouched.
- Native source mirrors compile cleanly; candidate verification passed 897 files; promoted runtime integrity passed 896 files; final rollback backup `.release_backup/20261229-094445`.
- Existing HK368 geometry evidence remains: 131 connected rods, 17 canopy clusters, 0 decorative wires, 0 old continuous rails, 56 landing guards, 177 ascent colliders, 35 ordinary trees with authored replacements, 10 residents and no startup error.

## HK368 screenshot defect correction — connected World Tree silhouette, bounded ascent visuals and ordinary foliage lifecycle (2026-12-29)

- Replaced the HK367 repeated full Greatwood mesh sections with connected tapered rods and joint knots for the trunk and primary boughs; removed stretched bark/branch slabs and repeated leaf rings. The corrected builder now emits 131 connected structural rods, 17 bounded canopy clusters and 120 connected roots.
- Replaced radial crown repetition with five asymmetric crown clusters and attached twig/canopy pairs. Root segments remain terrain-grounded; ascent presentation now has zero `BranchSupport`/`CrownBranchBrace` sky wires and zero old continuous `OuterRail`/`InnerRail` lines while retaining 56 landing guards and 177 collidable ascent parts.
- Ordinary Oak/Pine foliage now preserves each authored canopy child local offset; the client replacement lifecycle hides legacy `Foliage*` after authored meshes attach, including late-streamed children and fallback restores. Gameplay trunks, Wood values, harvest and collision anchors remain unchanged.
- Native Play restored managed world `World-20261229-053341-0a83` at generation 78 / tick 5841 with 10 residents, 2,842 memory units and no startup error. Metrics: rods=131, canopy=17, wires=0, oldRails=0, guards=56, ascentColliders=177, ordinaryTrees=35, authoredMeshes=70. Client spot checks showed streamed legacy foliage hidden (`Transparency=1`) where replacement meshes were present; the last late-stream race was fixed at the centralized `check()` path.
- Candidate verification passed 897 files; promoted runtime integrity passed 896 files; final rollback backup `.release_backup/20261229-093833`.
- Explicitly not claimed: final creator-approved art beauty, a reliable automated World Tree composition screenshot, World Tree structural damage/repair ledger, or measured startup optimization. Existing saved-world identity, resident autonomy, resources, collision authority and persistence remain preserved.
- The managed observer panel did not populate the World Tree focus row during the final visual check, so no close-up composition screenshot is claimed. The defects were verified and corrected through source, hierarchy, collision and native metric evidence instead.

## HK367 approved Greatwood World Tree presentation integration (2026-12-29)

- Replaced the HK365 presentation’s primitive trunk/bough/root cylinders with overlapping sections cloned from the preserved, textured `GreatwoodTreeTemplate` components (`trunk_geom` and `branches_geom`); existing leaf mesh canopy clusters remain from the same approved template. No new upload, asset replacement or save mutation was performed.
- Corrected the authored mesh axis after native inspection: Greatwood trunk/branch/root meshes are long on local Y, so presentation sections now align local Y to each deterministic limb/root segment. Root sections compute all eight world-space corners and offset to sampled terrain at `ground + 0.60`, rather than assuming a primitive-cylinder half-height.
- Extended civic presentation suppression to include `HKWorldTreePresentation` mesh pieces. The invisible gameplay `TrunkCore`, ascent, civic colliders, resource nodes and save systems remain authoritative and unchanged.
- Native Edit loadstring compiled `HeelKawnWorld` after each final source mirror. Candidate verifier passed 897 files; promoted runtime integrity passed 896 files; final rollback backup `.release_backup/20261229-071510`.
- Final managed-world native audit resumed `World-20261229-053341-0a83` at generation 35 / tick 2672, restored 10 residents and 1,487 memory units, and had no `HeelKawnStartupError`. The World Tree contained 162 approved MeshParts / 120 stable component attributes (`30` trunk, `90` branches, `120` roots), maximum part axis `146.13`, `TrunkCore.CanCollide=true`, 19 civic-overlapping presentation pieces all suppressed (`0` unsuppressed), and all 120 roots at `ground + 0.60` (`rootDelta=0.60..0.60`). Trunk and root local Y vectors followed their segment curves.
- Explicitly not claimed: final creator-approved beauty/silhouette, reliable automated World Tree composition screenshot, World Tree structural damage/repair ledger, or startup optimization. Existing LandWorks/Trench/vegetation/Construction/Stewardship/WorldSave mutation paths remain authoritative.

## HK375 — World Tree at the continent centre

- Recovered the HK374 tree art that existed only in the temporary Studio place.
- Range-371 worlds: tree at (0,0), same spot on every load; built-over centres fall back to the previous search.
- Resource nodes within 80 studs move to 92 studs, with their visuals. Quantities unchanged.
- Verified: offline suites 14/14, Studio compile. Not verified: native playtest, ascent walk, appearance.

## HK379 — Internal World Tree Spiral (2027-01-01, offline build and promotion verified; native playtest pending)

- Replaced the exterior helical deck with a carved interior spiral (`The Inner Spiral`) at `interiorRadius=220 → 118`, 120 segments / 2 turns, alternating treads/stringers, radial brackets, gold railings and warm lanterns.
- Added 8 interior stations/floors (Root Door through Summit) with 110×110 floors, perimeter railings, benches, signs, and greenery (meadow patches, grass tufts, planters with shrubs/blooms) from station 2 onward; 3 interior trees per station form a living grove.
- Removed the old exterior ground approach for the new tree; it uses an inside root door/root approach. The fallback Greatwood path keeps a legacy outside approach. `TrunkCore` was narrowed so the interior is walkable. L2 is fitted inside station 1; the crown bridge now terminates at the palace floor, not outside the tree.
- Offline verification: Luau parser OK; `TEST_HK373_WORLD_TREE` 6/6; candidate 903 verified; promoted 902 verified; `launch_unified.py --check` 902. Rollback backup `.release_backup/20270101-081627`.
- Not verified: native Play ascent walk/collision/visual occlusion. The approved trunk mesh is opaque; if Studio shows the interior hidden inside the bark, a Studio art pass is required to open/line the trunk. Global grass/snow/desert rebalance is not included because it requires regenerating the Fresh371 terrain cache in Studio (`docs/FRESH_TERRAIN.md`); this release adds local station greenery only.

## Build 0.47 - visual realism pass

- LightingStyle Realistic / Technology Future; sharper shadows, lower daytime ambient, deeper haze.
- Less saturated grade and vegetation; clearer, calmer water; duplicate sun rays and bloom muted.
- Offline verified only. Native Studio look and performance are untested.

## Build 0.47 bundle integration - Props Batch 01 GLB prototypes (2027-01-02, offline/local verification only; native playtest not performed)

- Local main fast-forwarded 87f8097 -> 8a523c9 (Build 0.47). The four bundle attachments are now present in the working tree and on origin/main: files.zip -> 662191b (original resident/item part models + preview); files2.zip -> 66c6597 (four residents + eight item models, preview_more); files3.zip -> 05100bf (Props Batch 01 rebuilt as Roblox part models, HeelKawn_Props_01.rbxmx); files4.zip -> c9c2966 (20 item prototypes rebuilt as Roblox part models, HeelKawn_Items_20.rbxmx). Bundles verified via `git bundle verify` (prerequisite cc2bb31 now present); all bundle heads are ancestors of current main, so no bundle re-application was needed. Build 0.47 stays the active build number; no gameplay promotion.
- Added the Props Batch 01 GLB prototypes (trade crate, oak barrel, travel chest, amber lantern) to Art/Props_01_GLB/ (5 GLBs + manifest + verification log + generator + review README) as pending-review material. Explicitly NOT wired into gameplay.
- Pending Richard Torres visual review of all three art sets (Assets_HK047, Props_01, Items_20, GLB prototypes). No native Blender/Studio import or gameplay integration was performed. Not verified: scale vs. current avatar, collision, native placement, gameplay effect.

## Build 0.47 - item implementation (2027-01-02, offline verified; native playtest not performed)

- Assets Batch 01 / Props_01 / Items_20 rbxmx models converted into in-game models (`ItemModels.luau`, generated by `Art/build_item_models.py`) and registered as game items.
- 38 new inventory items live in Person.luau stackLimits and the HeelKawnPlayerUI.luau inventory table (hk_* ids). Maker/trade systems unchanged.
- Offline verification passed: 38/38 entries, balanced braces, part counts match rbxmx (1143 parts, 38 items, 7 resident models).
- NOT verified: native Studio appearance, avatar scale, collision, world placement. Item models are available in ServerStorage/HeelKawn/ItemModels.luau for world integration; world placement remains pending Richard Torres direction.
