# HK357 — Living-world integration and proof-of-concept audit

## Source authority

- Exact baseline: `HEELKAWN_PERMANENT_HK356.zip`, current Roblox Luau branch, not the historical HK147 runtime or older Godot project.
- Both creator-supplied notes retained unmodified in `docs/Creator_Notes/`. They contain prior AI conversations, old diagnostic JSON, creative doctrine and future possibilities. Prior AI statements are not current implementation evidence. The modern Roblox implementation and explicitly approved creator direction govern this pass.
- Creator direction: stop feature expansion. Make existing capabilities interact, show actual history and inhabitants' choices, maintain the persistent world, allow genuine failures and different outcomes. Art approval remains a separate process; do not redesign the World Tree, Suryael, Chandrael, Amarith, Dreamland, Varkesh or any unapproved race anatomy in this engineering pass.

## Historical evidence versus current architecture

| Domain | Historical HK147 observations supplied | Current HK356/HK357 architecture / remaining proof |
|---|---|---|
| World continuity | Tick 3306/6104 reports show DataStore unavailable | Private launcher, SQLite checkpoints, WorldSave and WorldMemory export/import; HK356 repairs retained. Offline socket tests pass; native save/stop/relaunch required. |
| Personal identity and agency | Resident records, projects, needs, memories | Person, GenesisBrain, ResidentMind, WorldPersistence and existing task scheduler. Observed decision journal connected; autonomy is not equivalent to unrestricted invention or consciousness. |
| Homes / daily life | 0 adequate homes at 3306, 3 at 6104; 0 then 3 entries; 66 door crossings by 6104 | Existing Construction, ConstructionMind, Survival route and shelter checks. Historical problems cannot be assumed current. Require actual occupancy, use, repair and resource accounting in fresh and restored worlds. No changes to construction this pass. |
| Production / ecology | Early crafting, berries, planting; workshop expeditions often failed | Current Township, VillageLife, WorkshopMemory, agriculture, survival, wildlife, nature and trade code present. Native proof of functioning ecology, crafting and exchange remains separate from code presence. |
| Learning and invention | 3 discoveries and experiments at 6104; few lessons | Existing witnessed practice and study intent, contact, consent, teaching and replication. Prior HK347 report at 15000: 2 completed lessons/15 attempts, 12 teacher_not_perceived; reported, not rerun here. HK357 prevents retrying an exhausted unchanged witness; no guaranteed transfer. |
| Social communication | Earlier sparse conversation counts | Existing physical contact, invitations, reciprocal response, topic selection from actual inventory/practice, evidence exchange. Ordinary conversation still uses bounded templates representing real topics, not unrestricted generated dialogue. No fake spontaneous reasoning added. |
| Meetings / governance | User wants clickable meeting start, actual transcript, conclusion | Existing Conclave and CreatorBoard produce real accepted minutes; missing connection to WorldMemory fixed. RiverCouncil and existing board outcomes preserved, not independently natively verified. A report is not proof that a directive was physically executed. |
| Historical record | User wants ordinary and significant events with clickable location | Existing raw 500 lines, factual memory 5000 units, accomplishment archive 768. HK357 adds separate 240 recorded decisions, retained meeting lifecycle and explicit location/participant/related-event controls. History is bounded; indefinite archive is NOT achieved. |
| Family, economy, conflict, exploration | Long-term goals across creator's notes | Existing Person, VillageKin, Inheritance, LocalMaterialExchange, MaterialWorkOrder, Beasts, Frontier, EntityCombat, geography modules. Presence is not proof of integrated native behavior; do not change these blindly. |
| World/art | World Tree, sacred trees, distinct geography, art library | Preserve HK356 terrain pages, World Tree placement, artwork and existing named regions. All original Art files byte-identical. Native visual placement still unverified. |
| Ouroboros of Knowledge | Creator learns from inhabitants; human players experiment and contribute back | Current bounded physical simulation, personal discoveries and records. Scientific prediction, arbitrary engineering, real-world medicine and unrestricted invention remain future research, not current capabilities. |

## Actual corrections

1. `WorldMemory.flushLogs(recipients)` is fail-closed and publishes only to observer-authorized players supplied by the existing server loop. Legacy `HeelKawnMode` remote created if absent; existing one retained. Structured pages retain existing server-side authorization and rate limits. Import clears pending raw logs.
2. Actual `Conclave.emit` now calls the existing `WorldMemory` ledger at start, accepted turn, accepted report and end. Attendees, stable identities, recorded position, accepted turn text and source, report and recorded ballot are projected. Interrupted meetings are not marked successful. Related events use the same meeting identifier. No forced meetings or synthetic transcripts. Reports remain distinct from completed public works.
3. `HKDiag.decision` now persists the already selected action and recorded reason in a separate bounded 240-item observer journal. It does not modify the chosen task, weights, personal knowledge or world facts. Old saves without journal fields import empty. No invented introspection, private model reasoning or claims of consciousness.
4. Chronicle clicks focus the historical location by default; explicit controls request current actor or other participant by stable identity. Responses for superseded selections are ignored; missing/deceased actors are reported honestly. Full bounded meeting contribution text and related-event search exposed. Observer exit clears selection, pending focus authority and cached raw lines.
5. `Survival.studyDesires` and `studyStep` defer exhausted unchanged witness positions until fresh contact/new evidence. A matching witness only is marked exhausted. Existing lesson consent, physical approach, knowledge transfer and retry rules remain; no teleport, no automatic learning.

## Native proof-of-concept gate (not performed here)

- Open one launcher and one Studio instance, select a disposable world or a copied existing world. Verify HK357 runtime label. At tick 5, 250, 1500, 5000 and 15000 capture health and progress; do not manufacture events for counters.
- In Observe [F] open Journal/Chronicle. Check ordinary event location and current actor; use Records -> People -> Decisions. Search actual meeting ID / Related events; inspect attendance, real contributions, report and interruption. Verify a report is not mistaken for completed construction.
- Exercise two clients (observer and ordinary player). Check unauthorized raw logs and history requests are not delivered. Confirm no duplicate compatibility remote and no stale-focus movement after observer exit.
- Test resident learning with actual witnessed technique, absent teacher, fresh contact, independent consent, physical lesson and later application. Compare completed lessons, actual attempts and new deferred-no-contact metric; record legitimate refusals.
- Confirm an adequate home has usable access, shelter and genuine entry/rest; craft consumes actual materials, food eaten affects needs, weather/soil affect cultivation, exchanges conserve resources, death/identity and restore are continuous.
- Save, stop, relaunch and restore; compare world generation, tick, identity, inventory, knowledge and journal. Verify the World Tree landmark in fresh and restored worlds. Measure frame/tick speed, not just requested multiplier.
- Do not expand features or redesign assets until these existing connected paths are proven. Prioritize native defects with evidence. No publishing or canonical user save modifications.
