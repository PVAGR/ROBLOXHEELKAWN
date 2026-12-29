# HeelKawn Creator Playtest Report

## Current release

- Git revision: `b7cc705`
- Development revision: `HK364`
- Repository: permanent `ROBLOXHEELKAWN`
- Working tree: clean at report creation
- Previous startup recovery checkpoint: `2eb6819`

## Native session executed

The permanent launcher generated a private Studio place and the current release was tested in one native Studio session.

Observed:

- Private place opened.
- Play initialized.
- `Kernel.init done` appeared.
- First Light/world menu completed.
- Observe World path entered.
- Terrain generation completed all `3677` calls.
- Environment grid initialized.
- Founding biomes/resources initialized.
- World Tree existed.
- `OrganicRootGarden` existed with 40 root parts in the current deployed place.
- `HeelKawnDreamland` exposed `RealmCanonicalName=Amarith`.
- Known external asset warning persisted: `rbxassetid://203785492` type mismatch.

## Directly observed current limitations

The bounded fresh-world check reported:

```text
components=0
people=1
 tree=true
roots=40
realm=Amarith
```

Therefore this session did **not** demonstrate:

- a newly completed autonomous resident building;
- a physically used autonomous home/workshop;
- a complete collective physical undertaking;
- a High Council report → deliberation → decision → consequence cycle;
- a complete angel/god flight observation → return to Amarith → report cycle;
- a post-change visual screenshot proving the World Tree root/platform correction;
- post-change screenshots proving vegetation/building intersection correction.

These are not claimed complete.

## Existing implemented systems retained

The repository currently contains the following implemented foundations:

- persistent personal ambitions and architecture metadata;
- staged personal undertakings;
- physical outcome evidence for multiple action classes;
- voluntary undertaking participant invitation/response/contribution APIs;
- authored reports with authorship, audience, evidence, uncertainty, delivery and acknowledgement state;
- bounded council agenda projection from authored reports;
- layered decision provenance stored in WorldMemory decision units;
- conservative construction progress validation and completion-time architectural revalidation;
- physical pitched roof family definitions and architectural clearance checks;
- bounded vegetation mesh retry/backoff and successful replacement hiding of legacy foliage;
- unified Dreamland/Amarith realm identity and aliases;
- terrain-aware Amarith civic foundations;
- terrain-sampled, asymmetric World Tree root generation;
- bounded local environmental consequences for regrowth, disease and social bonds;
- native startup/First Light/Observe gate history.

## Visual evidence

The native session captured the First Light/world menu showing the current celestial/mountain presentation and the Observe World entry. It did not capture an accepted post-change architectural or World Tree correction screenshot, so no screenshot is presented as proof of those visual acceptance criteria.

## Required next work before personal evaluation

1. Use a controlled disposable native scenario to produce and verify a newly completed resident building.
2. Demonstrate physical access/usage and no clipping/overlap.
3. Wire and demonstrate a collective physical project with real contributions.
4. Demonstrate High Council proceedings with follow-up consequences.
5. Demonstrate a complete celestial keeper journey and grounded report delivery.
6. Capture before/after World Tree and vegetation screenshots.
7. Verify ambition/provenance/report persistence across a managed save/restore round trip.
8. Continue corrections without treating startup or manifest integrity as gameplay acceptance.


## HK364 Slice 01 correction session — native evidence

- Corrected the World Tree sanctuary rollback caused by four `Vector3`/`CFrame` placement mismatches.
- Rebuilt and promoted through the normal pipeline; candidate verification passed 897 files and runtime integrity passed 896 files.
- Native fresh launcher world reached `Kernel.init done`, completed terrain `3677/3677`, and produced the World Tree without the previous CFrame error.
- Direct runtime inspection confirmed `WorldTree`, 120 organic root segments, `Root Sanctuary - Level I`, eight public facilities, paths, courtyard, landscaping, lanterns and Level II threshold.
- Direct runtime values: `VegetationPresentationClearRadius=230`, 11 suppressed resource nodes. Client inspection confirmed every legacy `Foliage*` part under those nodes was fully transparent, while the resource nodes remained present.
- The final UI-hidden client capture shows the living world and residents, but the camera controller reclaimed the camera before a dependable World Tree close-up. That screenshot is not presented as proof of a tree-framing composition.
- Remaining known warning: `rbxassetid://203785492` asset type mismatch; not found as a current source reference and not changed.

### Creator evaluation focus

Please evaluate the actual Level I silhouette, root presentation, facility proportions, terrain integration, remaining distant vegetation composition and the concept-image correspondence. This correction does not claim the whole five-level World Tree or the broader civilization acceptance criteria complete.


## HK364 Slice 02 creator playtest note

The approved Community Assembly blockout is now physically generated in the World Tree as a provisional Level II. The native release contains:

- an arrival landing and bridge from ascent segment 15;
- Grand Assembly Hall with 12 seats;
- Treaty Gallery;
- Mediation Gallery;
- Accord Archive;
- three gallery bridges;
- fitted support branches;
- closed Level III reservation.

Native inspection confirmed 129 descendants, 66 colliders, aligned floors at Y≈217.38, zero Level II parts below Y=200, and 12 seats. The level is explicitly geometry-only: no permissions, leadership, treaty, trade, mediation or war gameplay is claimed complete.

The native route tool could not reach the World Tree from the current remote player spawn, so walkability from Level I remains to be tested in a dedicated arrival scenario. The camera controller also reclaimed the camera before a reliable Level II composition screenshot.


## HK364 World Tree presentation and Screenshot Mode correction

The new native release includes a bounded visual correction and a Screenshot Mode control. The visual correction hides only noncolliding tree/root mesh parts that overlap the Level I/II civic bounds; it preserves the invisible collidable trunk, all 120 root segments, resource nodes and civic collision. Native inspection reported 116 suppressed presentation parts.

The Screenshot Mode button leaves itself visible while disabling 19 other ScreenGuis. Clicking it again restored the previous UI state exactly and cleared `HUDHidden`.


## HK365 controlled World Tree rebuild

The oversized 84x Greatwood mesh presentation was replaced with a controlled organic tree built from bounded tapered trunk/bough segments and small canopy clusters. The approved template remains preserved for ordinary Greatwood use. The tree now grounds at the sampled World Tree base, retains 120 organic root parts, and retains the separate collidable trunk core.

This update does not claim the whole World Tree is destructible. The supported mutation systems remain terrain excavation/backfill, renewable vegetation removal/regrowth, Construction damage/removal/salvage, and Stewardship repair/strike. A dedicated World Tree structural ledger remains future work.

Please evaluate the controlled silhouette, trunk/bough continuity, root contact, civic clearance and correspondence to the Root Sanctuary reference.

## HK366 native managed-world restore verification

The protected recovery path archived the unresolved Qwen turn after proving the prior owner/model epoch ended; no response was replayed and no save was deleted. The permanent launcher then resumed `World-20261229-053341-0a83` at generation 4 / tick 201. The First Light menu showed `Session snapshot 4 · Tick 201`; `Continue & Observe` entered the saved world.

Native evidence from this continuation:

- `Kernel.init done, tick=0`; terrain completed `3677/3677` calls and `97,864,128` voxels.
- `HeelKawnStartupError` was empty; Qwen reported `ready` with no connection error.
- Server inspection found 10 Humanoid resident models.
- `WorldTree`, `AncientWorldTree`, `OrganicRootGarden` with 120 root parts, collidable `TrunkCore`, Root Sanctuary Level I and Community Assembly Level II were present.

This confirms the HK366 restore fix in the managed native path. It does not claim final World Tree beauty, structural destruction/repair, or a long-run civilization acceptance run.

## HK370 final ordinary foliage replacement-arrival guard

The final ordinary-tree presentation race was fixed in both directions: legacy foliage hides if an authored sibling already exists, and authored mesh arrival hides all legacy `Foliage*` siblings. This preserves resource trunks/wood/harvest behavior while preventing duplicate canopies in late-streamed views.

Native source compilation and release verification passed; rollback backup `.release_backup/20261229-095532`. The corrected World Tree remains at 131 connected rods, 17 canopy clusters, zero decorative wires and zero old continuous rails.

## HK369 final ordinary foliage lifecycle race fix

The final client lifecycle audit found a late-stream timing edge case in which one ordinary tree could receive its legacy `Foliage1` after the authored replacement and after the initial scan. The presentation system now watches `HKLegacyFoliageHidden` and immediately hides any legacy `Foliage*` child whose parent already has an authored `HKMeshVisual` replacement.

This preserves the gameplay trunk/resource anchor and harvest behavior. Native source compile, candidate verification and promoted runtime integrity passed; rollback backup `.release_backup/20261229-094445`.

## HK368 screenshot defect correction

The creator screenshots showed repeated leaf rings, stretched bark slabs, disconnected branch spikes, long sky wires and duplicate ordinary-tree foliage. Those defects were traced to the active emitters and corrected rather than treated as camera problems.

Native evidence from the managed world:

- Restored generation 78 / tick 5841 with 10 residents and no startup error.
- World Tree presentation: 131 connected rods, 17 bounded canopy clusters and 120 connected roots.
- Decorative sky-wire count: `BranchSupport=0`, `CrownBranchBrace=0`; old continuous ascent rails: `0`; landing guards: `56`; collidable ascent parts: `177`; `TrunkCore.CanCollide=true`.
- Ordinary resource trees: 35, with 70 authored replacement meshes. Late-stream legacy foliage restore was fixed at the centralized presentation `check()` path; client spot checks showed hidden legacy foliage where replacements were present.
- Release integrity: `Verified 896 runtime files`; rollback backup `.release_backup/20261229-093833`.

The correction preserves saved-world state, residents, resource anchors, harvest behavior, ascent collision, civic floors, bridges, persistence and autonomy. It does not claim final creator-approved beauty, a dependable automated composition screenshot, structural World Tree damage/repair or measured startup optimization. The final observer panel did not populate the World Tree focus row, so the native geometry/hierarchy metrics are the accepted evidence for this pass rather than a close-up screenshot.

## HK367 approved Greatwood World Tree presentation integration

The rejected generated tree asset was not used. The World Tree now reuses the preserved textured Greatwood components (`trunk_geom`, `branches_geom`, `leaves_geom`) as overlapping sections along the existing deterministic trunk, bough, canopy and root curves. No asset was uploaded or replaced.

Final native evidence from the managed world:

- Restored `World-20261229-053341-0a83` at generation 35 / tick 2672 with 10 residents, 1,487 memory units and no startup error.
- Terrain completed normally; the release remained `Verified 896 runtime files`.
- World Tree presentation contained 162 approved MeshParts and 120 stable component attributes: 30 trunk sections, 90 bough sections and 120 root segments.
- Greatwood local-Y axes followed the trunk/root curves. All 120 roots measured exactly `ground + 0.60`; no root was buried in the terrain audit.
- 19 civic-overlapping presentation pieces were suppressed and 0 remained unsuppressed. `TrunkCore.CanCollide=true` and 10 residents remained present.

This is a verified provisional mesh integration. It does not claim final creator-approved silhouette/beauty, a reliable World Tree composition screenshot, structural World Tree damage/repair, or measured startup optimization. The existing approved reference remains the artistic target for creator review.
