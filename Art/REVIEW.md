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
