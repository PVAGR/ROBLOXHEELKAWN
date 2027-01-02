# HeelKawn | First Blender review

All three are proposals, version 01. Approval and creator comments are pending. No permanent identifiers, imports or asset uploads have been made. These static studies ship separately from the live scenery. The new islands use the existing Greatwood where ground permits.

Open a .blend in Blender 4.5 or later. The camera shows an orthographic three-quarter view. Use Material Preview for color. In the Outliner, LOD0 starts visible. Disable it and enable LOD1 or Collision to inspect the other collections. If an object is hidden locally, select its collection and unhide objects with Alt+H. The visible and simplified meshes share origins. Each level has a separate FBX and GLB.

| Proposal | Bounds in Blender meters, width × depth × height | Triangles, full / low | Physical reference |
| --- | --- | --- | --- |
| [Tidebell](v01/01_Tidebell.blend) | 10.35 × 9.56 × 9.78 | 19,950 / 5,264 | Two trunk proxies |
| [Foldshore](v01/02_Foldshore.blend) | 7.73 × 3.04 × 5.02 | 7,764 / 1,442 | Two piers and one span |
| [Saltworker](v01/03_Saltworker.blend) | 2.54 × 1.65 × 2.75 | 15,544 / 5,854 | Bust envelope only |

The dimensions describe authored geometry. Final Roblox sizes and collision settings await inspection. Scale the portrait to a reference body before rigging. Blender uses Z up, the interchange files use Y up. Each origin is on the central placement axis at the ground or bust base. Roots and footing stones extend slightly below it.

## Tidebell · canopy study

[Render](v01/01_Tidebell.png) · [geometry and materials](v01/01_Tidebell.json)

A proposal for the moist margins of Amarith. A leaning bole carries staggered fans of folded green leaves. Periwinkle calyces hang below the reach of each fan. The copper-colored ridges trace tension from the roots. Keep the bole for trunk contact, the pods for optional seasonal display and the leaves for wind. Harvest, seedling, stump and storm damage require future simulation states. No current yield.

## Foldshore · coastal landmark

[Render](v01/02_Foldshore.png) · [geometry and materials](v01/02_Foldshore.json)

A wave-cut opening through tilted slate and clay seams, capped by calcite. The opening could serve small craft once the physical clearance is tested. Rubble, mineral ribs and lichen occupy separate layers. Future fracture variants should respond to measured erosion. The low mesh removes the colonies. Keep the opening clear when building collision.

## Saltworker · Varkesh individual study

[Render](v01/03_Saltworker.png) · [geometry and materials](v01/03_Saltworker.json)

A proposed Hall of Salt resident wearing layered cloth, leather, copper fittings and a salt crystal. Hair, facial planes, eyes, ears, beads and garment components can change independently. No universal biological trait or hereditary profession is implied. This is an unrigged bust. A playable body, facial animation, age and wear variants require separate work. Use the game’s character collider for future playable integration.

## Production notes

Each material uses a reusable 256 × 256 procedural color texture, packed into the master with standalone PNGs. GrainUV repeats between parts. These are tiling maps, unsuitable for baking unique wear without a second UV set. Normal and roughness maps are future work. The low meshes reduce geometric cost. Profile material count, texture allocation and tree visibility on the actual target device before mass placement.

The Blender 4.5.3 generator uses Python 3.11, bpy and NumPy. Run build_studies.py in a fresh working copy, in a dedicated process. It resets the current Blender scene. Keep the prior v01 folder unchanged. verify_studies.py reopens each master and imports the 18 interchange files to count triangles, material slots and UV layers. See validation.json. This verifies Blender round trips only.

## Review ledger

| Version | Creator comments | Approval | Next action |
| --- | --- | --- | --- |
| 01 | Awaiting Richard Torres | Pending | Record feedback and save a new version before any redesign |



## 2026-12-29 World Tree generated-art experiment — rejected

A provisional segmented tree generation was attempted from the creator-approved `Art/WorldTree/Slice01/world-tree-root-sanctuary-slice01-concept.png` reference. The generator produced external asset `81457338027138` (tag `Assistant-e94fe488-7330-4c10-a2c0-541d59002574`). It was inspected only in the private Studio Edit place and then removed; it was never inserted into the live World Tree, canonical place, source mirror or release manifest.

Inspection found six unanchored, untextured `Plastic` MeshParts with actual bounds approximately `760 x 486 x 756` studs, an arbitrary ocean placement and insufficient vertical silhouette. It is rejected as an unapproved experiment and does not replace `GreatwoodTreeTemplate` or the HK365 controlled presentation. No creator approval or production use is implied; a future authored tree must arrive as a reviewed Blender master/import with verified scale, materials, collision, LOD and terrain contact.

## 2026-12-29 HK370 final ordinary foliage replacement-arrival guard

The final duplicate-canopy race was corrected in both stream orders: authored replacement arrival now hides legacy `Foliage*` siblings, while late legacy arrival hides when an authored sibling is already present. This is a presentation-only correction; gameplay resource anchors remain unchanged. Release rollback: `.release_backup/20261229-095532`.

## 2026-12-29 HK369 final ordinary foliage lifecycle race fix

The final client audit found a late-stream race where one legacy `Foliage1` could reappear after authored Oak/Pine mesh replacement. The presentation `check()` path now watches `HKLegacyFoliageHidden` and hides legacy foliage whenever the parent already contains an authored visual replacement. Gameplay resource anchors remain unchanged. Candidate/promoted integrity passed; final rollback `.release_backup/20261229-094445`.

## 2026-12-29 HK368 screenshot defect correction — provisional native pass

The creator screenshots exposed repeated leaf rings, stretched trunk/branch slabs, disconnected spikes, long sky wires and duplicate ordinary foliage. The active emitters were corrected: World Tree structural presentation now uses connected tapered rods/joint knots with sparse attached canopy; decorative support/braces and continuous sky rails were removed while walkable ascent collision was retained; ordinary Oak/Pine local offsets and late-stream legacy-foliage hiding were corrected.

Native metrics: 131 connected rods, 17 canopy clusters, 120 roots, zero decorative branch/crown wires, zero old continuous rails, 56 landing guards, 177 ascent colliders and 35 ordinary resource trees with 70 authored replacement meshes. This remains provisional art pending Richard Torres's final beauty/silhouette approval; no new asset upload occurred.

## 2026-12-29 approved Greatwood component integration — provisional native pass

The rejected generated asset was not used. The World Tree presentation now reuses the preserved, textured `GreatwoodTreeTemplate` components (`trunk_geom`, `branches_geom`, `leaves_geom`) as overlapping mesh sections along the deterministic World Tree trunk, primary bough, canopy and root curves. No asset upload or replacement of the approved template occurred.

The mesh integration is a verified structural/presentation pass, not final creator art approval. Native validation passed for scale/orientation/contact and release integrity. The automated camera and managed observer panel did not produce a dependable Root Sanctuary composition capture in the final session, so native hierarchy/geometry metrics are the accepted evidence. Final silhouette, materials-in-context and civic integration remain subject to Richard Torres review.

## 2026-12-31 World Tree authored Blender master v01 — PENDING Richard Torres

**Proposal status: PENDING Richard Torres.** This is a reproducible Blender review master only. No asset was uploaded, no asset ID was created, nothing was imported into Roblox Studio, and the live World Tree presentation was not touched or replaced.

- [Master .blend](WorldTree/Master/v01/WorldTree_Master_v01.blend) · [metadata](WorldTree/Master/v01/WorldTree_Master_v01_metadata.json) · [generator script](WorldTree/Master/v01/build_worldtree_master.py)
- Previews: [front](WorldTree/Master/v01/WorldTree_Master_v01_turn_front.png) · [side](WorldTree/Master/v01/WorldTree_Master_v01_turn_side.png) · [top](WorldTree/Master/v01/WorldTree_Master_v01_turn_top.png) · [perspective](WorldTree/Master/v01/WorldTree_Master_v01_turn_perspective.png) · [scale reference](WorldTree/Master/v01/WorldTree_Master_v01_scale_reference.png)
- Interchange: `WorldTree_Master_v01_LOD0.fbx/.glb`, `WorldTree_Master_v01_LOD1.fbx/.glb`, `WorldTree_Master_v01_CollisionProxies.fbx/.glb` (same folder).

Components are the authored **trunk**, **root flare** (9 major buttress roots, 5 secondary ground ridges) and **8 primary boughs** with secondary forks and tertiary twigs on LOD0. The trunk has a gently S-curved lean, basal fluting, burls/branch swellings and organic taper into an irregular living spire; the boughs use staggered heights/angles, curved sweeps, asymmetry and upturned tips. Bark grain is authored as named materials with packed albedo and height/bump texture maps and dedicated UV layers:

| Material | Role | UV layer | Albedo / height maps |
| --- | --- | --- | --- |
| `WT_Trunk_Bark` | trunk | `UV_TrunkBark` | `WorldTree_v01_WT_Trunk_Bark_Albedo.png` / `_Height.png` |
| `WT_Root_Bark` | root flare and ridges | `UV_RootBark` | `WorldTree_v01_WT_Root_Bark_Albedo.png` / `_Height.png` |
| `WT_Bough_Bark` | primary boughs and forks | `UV_BoughBark` | `WorldTree_v01_WT_Bough_Bark_Albedo.png` / `_Height.png` |
| `WT_Collision_Proxy` | collision proxy shells | `UV_CollisionProxy` | flat review material |

Measured authored geometry: **LOD0 37,432 triangles / 18,906 vertices**, **LOD1 4,768 triangles / 2,446 vertices**, **collision proxies 1,100 triangles**. LOD0 bounds are **92.38 × 76.29 × 127.87 m** including buried root margin below the ground plane; visible height to the trunk spire tip is **124.6 m**. The scale-reference PNG shows a **1.8 m human** silhouette against the full tree and a 10 m-banded ruler. Materials, UVs, bounds and file hashes are recorded in the metadata JSON.

The master `.blend` opens with `LOD0_Detail`, `RENDER_Stage` and the perspective camera active; `LOD1_Simplified`, `COLLISION_Proxies` and `RENDER_ScaleReference` are separated as collections. The generator uses Blender 4.5.3 LTS, Python 3.11, bpy and NumPy, is deterministic (`SEED=37301`), resets the current Blender scene, and writes only beside itself. Run `build_worldtree_master.py` in a dedicated process with the bundled art runtime.

Limitations: this is a Blender proposal, not a native Roblox import; no leaf canopy is included in v01 (the directed components are trunk, root flare and primary boughs); FBX/GLB carry geometry, UVs and base-color textures while the bump/height shading detail is authored for the `.blend`; the tiling bark maps are not unique baked wear and a second UV set remains future work; collision proxies are simplified shells for future review, not live Roblox collision. **Richard must review the `.blend` AND the preview screenshots before any upload, import or production replacement.**

## 2026-12-31 Creator review of HK373 World Tree — branch structure approved, composition rejected

**Reviewer: Richard Torres, Creator. Date: 2026-12-31. Subject: HK373 World Tree (in-engine Greatwood composition and Blender master v01).**

**Approved as the best element:** the **branch structure**.

**Rejected:**

- two large floating hoop/ring arcs around the canopy and around the base;
- flat shelf-like canopy top;
- stretched bark UVs;
- angular rod boughs;
- cluttered base shrubs;
- brown/snow setting instead of green.

**Status:** HK373 remains **provisional interim**. **No further procedural art iteration is authorized.** The in-engine Greatwood composition and the Blender master v01 proposal are not approved for production replacement, upload or import. No World Tree geometry, material, canopy, root or site change is authorized under this review; future art work requires a new explicit creator directive.

This review is recorded as documentation only. No asset was uploaded, no asset was imported into Roblox Studio, and no live presentation, save, terrain or canon was modified by recording it.

## 2027-01-02 Pending review - Props Batch 01 GLB prototypes (Art/Props_01_GLB/) and Roblox part-model rebuilds (Art/Props_01/, Art/Assets_HK047/, Art/Items_20/)

**Reviewer: Richard Torres, Creator. Status: PENDING - not approved.**

**Subject:** Props Batch 01 (trade crate, oak barrel, travel chest, amber lantern) GLB prototypes with manifest, verification log and generator (Art/Props_01_GLB/), plus the matching Roblox part-model rebuilds (HeelKawn_Props_01.rbxmx, HeelKawn_Assets.rbxmx, HeelKawn_Items_20.rbxmx) from Build 0.47 / bundle attachments.

**Verified so far (offline only):** GLBs exported/reimported programmatically with matching triangle counts (VERIFICATION.txt); Roblox part models built and stored as .rbxmx with previews; four git bundles verified and applied to the local checkout (Build 0.47, origin/main 8a523c9).

**Not verified:** native Blender/Roblox Studio appearance, scale vs. current avatar, collision, gameplay wiring. Not approved for production replacement. Do not wire into gameplay or place in the permanent world until Richard explicitly approves after inspection.

## 2027-01-02 - Props/item assets implemented as game items (Richard Torres creator approval: "implement these as items")

**Creator approval: Richard Torres, Creator. Date: 2027-01-02. Scope: implement the Props Batch 01, Assets_HK047, and Items_20 models as items in the game.**

- Generated `Game/Complete_Embedded_Source/ServerStorage/HeelKawn/ItemModels.luau` (38 items + 7 resident part-models, 1143 parts) from the three rbxmx files via `Art/build_item_models.py`. Model data is normalized to its own origin (x/z centered at 0, y base at 0); `ItemModels.spawn(id, parent, cframe)` builds plain-part models in Roblox (props and HK047 items fully render; Items_20 parts that carry custom meshes are skipped at spawn to avoid fake blocks, use the attached .rbxmx for Studio placement).
- New item ids registered in inventory: Person.luau `stackLimits` (38 entries) and HeelKawnPlayerUI.luau inventory row table (38 entries). CreatorBoard/stackItemProvider now accepts them automatically. Resident models (Forager, Builder, SanctuaryKeeper, Farmer, Fisher, Healer, Trader) are art only, not inventory items.
- Item id/model mapping: 4 Props_01 props (hk_trade_crate, hk_oak_barrel, hk_travel_chest, hk_amber_lantern), 14 Assets_HK047 items (hk_stone_axe, hk_heartwood_staff, hk_sunmoon_lantern, hk_taur_coin, hk_water_gourd, hk_harvest_basket, hk_stone_pickaxe, hk_bread, hk_clay_pot, hk_herb_bundle, hk_campfire, hk_bedroll, hk_water_bucket, hk_hand_cart), 20 Items_20 items (hk_waterskin ... hk_echo_memory_prism).
- Offline verification: 38/38 metadata entries, 38/38 Person.luau entries, 38/38 UI rows, braces balanced, part counts match the rbxmx files exactly.
- NOT verified: native Blender/Studio appearance, avatar scale, collision, world placement, item-spawned entity behavior. No world/place file was modified.
