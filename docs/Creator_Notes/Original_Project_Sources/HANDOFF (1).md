# HeelKawn F4.2.2-R3 Collision Navigation Preview

## Purpose

This is a separate Studio playtest candidate built from the authoritative F4.2.2-R2 place. It exposes the existing collision-aware NPC navigation path for direct observation. It is a preview, not a claim that collision navigation is stable or ready to replace the R2 fallback.

## Baseline and output

- Baseline: `HeelKawn_F4.2.2_R2_Experiential_Grounding.rbxl`
- Baseline SHA-256: `903bdee56d923b0561d33ec336b3af385fc6c93317ce93d89b83bf1cf2a62def`
- Output: `HeelKawn_F4.2.2_R3_Collision_Navigation_Preview.rbxl`
- Output SHA-256: `039296b3c0505e9dd67f36283dbd945e38379d582021e8cbcee82461ba192e39`
- Internal build identifier: `F4.2.2-R3-collision-navigation-preview`

## Changes

Only two script Source properties changed:

1. `ModuleScript/Config`: sets `Config.NPC_CONSTRUCTION_COLLISION = true` for this preview. This makes completed construction physically collide with NPCs and selects the existing `Survival.navigationTarget` / `Construction.navigationRoute` movement branch. Set the option to `false` in a local Studio copy to return to the R2 free-movement path.
2. `Script/HeelKawnWorld`: changes the Studio/F10 report build identifier to the R3 preview identifier.

No navigation algorithm, world geometry, player control, save data, component identity, or unrelated script was modified. The F4.2.2-R2 baseline remains included and untouched.

## Package verification

- Parsed the source properties from the binary place and confirmed all 27 source bodies match the R2 handoff manifest.
- Repacked and reparsed the preview: 27 scripts and 2,061 chunks remain present.
- Confirmed only the Config and HeelKawnWorld source bodies differ from R2.
- Builder: `build_r3.py`; it checks the baseline SHA-256 and verifies the output after packaging.
- No Luau compiler or Roblox Studio is available in this environment. Native startup, physics, navigation, performance, saving, and play behavior have not been verified here.
- The 16 isolated logic tests listed in the R2 handoff are prior reported tests; they were not rerun for this preview and do not exercise Roblox physics.

## Studio playtest

Open the R3 preview as a separate place and press **Play**. Check Output and the startup error field first. Then observe ordinary gathering and travel, and test:

1. A person moving over clear ground.
2. Completed ordinary and Grand walls blocking NPC movement.
3. A completed door opening and being physically crossed; a blocked or closed entrance must not count as arrival.
4. A route with no valid path stopping/retrying in a bounded way rather than teleporting, crossing a wall, or reporting success.
5. Refuge entry and exit, bed access, gathering, farming, construction, storage, and interrupted work.

Use the F10 Creator report and note its build ID, tick, seed, startup state, `habitationFunnel.collisionNavigation`, navigation search/failure metrics, verified door crossings, possible wall crossings, refuge funnel, work resumption, and tick timing. If the preview regresses, close it and continue from the original R2 place. Please return the complete F10 report and the specific observed behavior; the next revision should address the clearest reproduced blocker.

## Limits of this candidate

The existing route solver is a bounded, planar construction sweep, not a 3D terrain navmesh. Stairs, multiple floors, caves, underground routes, bridges over elevation changes, and terrain pathfinding are explicitly outside this preview. This iteration tests reliable ground-plane traversal and real access while preserving interfaces that can later be extended.
