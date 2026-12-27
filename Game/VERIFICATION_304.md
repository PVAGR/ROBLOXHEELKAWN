# HK304 · Verification record

## What happened in the simulation

The portable observer test used the world scripts with simulated Studio services. It requested a High Council after construction. It did not supply any dialogue, NPC choices or model answers. Its other assemblies ran on the regular schedule. By tick 2003 the world had 10 surface NPCs, 9 Varkesh, 6 signed dispatches, 7 planned buildings and 66 construction components. All 19 residents had measured activity. The counts were 60 surface results and 84 Varkesh results. Qwen was offline by design.

At tick 684 the High Council chair signed after four contributions. Two speakers backed Fields and two backed Homes. The chair supported Fields. The follow-up recorded one qualifying step in the next 300 ticks against a goal of four. The goal was missed. This count does not imply a completed farm.

The latest saved record in each forum was checked against its roll, speaker identity, sequence, literal quotation and vote. The count below includes the chair's final report.

| Forum | Signed at tick | Resident records checked |
| --- | ---: | ---: |
| The Fork | 1146 | 5 |
| Emberfell | 1389 | 4 |
| Lapis Ford | 1638 | 4 |
| Hall of Salt | 1974 | 7 |
| High Council | 684 | 5 |

A separate process opened a copy of generation 6 at tick 446 and restored one worn path. Another process opened generation 24 at tick 2003 and restored 12 worn paths. Comparisons covered surface learning records, player inventory, needs, skills, position, heritage, Varkesh state, stockpile, district plans, construction and creator board. The initial long run exposed a call to Footpaths.paint before definition. The painter now initializes before world restoration. The two restart results above are after that change. Neither restart implies persistence across a new launcher session.

## Controlled tests

- TEST_MINDS_304 verified five physical routes and a follow-up request. It simulated a missing tutor, a response without explicit completion, a malformed response, model-only turns, an interrupted mixed meeting and a stalled reply. It checked chairs at their desks, return trips, distinct local records, quotation rejection, unconfirmed external evidence, personal memory isolation, result deduplication and recovery after failed attempts.
- TEST_CONCLAVE_301 exercised seat and board loss, interruptions, resumed journeys, a controlled four-speaker model discussion, signing, round-trip proof in Minutes and rejection of an altered request.
- TEST_RECOVERY_304 reproduced an incomplete model response and model-free launcher startup. TEST_FRESH_304 exercised old folders and an unfinished marker. TEST_LAUNCH_304 used local HTTP and both WebSockets with controlled model identity and Studio opening. TEST_RECEIPTS_301 checked the model ledger, action starts and evidence rejection.
- TEST_DIRECT_304 exercised the unconfigured place, observation, roster tabs and council controls. TEST_LIFE_301 covered paid work, damaged halls, recovery and restart. TEST_KIN_301 used controlled model calls for a separate 29-resident fixture and exercised isolated ward growth to 39 residents by tick 12000.
- REBUILD_304 compared 64 script bodies with the only place, checked terrain pages and refreshed the launch manifest. Portable.log records the Lua 5.4 parse after source adaptation. Results_304 contains run logs. Startup.log covers the final launcher checks. Temporary databases and keys are excluded from the ZIP.

## Limits

No native Windows Roblox Studio session, live 9B inference, GPU stability run or unbounded simulation was available here. The portable harness uses a Lua adapter and substitutes for engine physics, rendering and services. Native checks are in NATIVE_CHECKS_304.md. The decision policy uses explicit game rules and learned preferences. It has no copied Qwen weights and no benchmark showing general model parity. An external receipt links a request and response. A resident check verifies internal consistency. Neither proves comprehension.
