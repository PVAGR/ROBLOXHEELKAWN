# HeelKawn | 20 item prototypes

Creator review edition. These are new proposed art assets, not approved canon or installed game content. No existing repository, world, or save has been changed.

## View in Blender
Extract the archive. In Blender, File > Import > glTF 2.0, choose Collection.glb, then press Home and use Material Preview. Each item is also available separately in models/. The geometry is grouped by material per item, not rigged or animated. The source generator is included (Python, numpy, trimesh, matplotlib). No paid generation service is required.

## Roblox integration (after approval)
1. Keep the GLBs and source in the permanent art library, in a new review folder. Do not replace existing approved art automatically.
2. Import individual GLBs via Studio's 3D Importer or open in Blender and export FBX if the local importer requires it. Verify orientation, material colors, dimensions and avatar scale. GLB uses Y-up; source and preview use Z-up. The manifest provides proposed studs-per-model-unit scaling; calibrate against the actual avatar and existing tools. The combined GLB is for inspection, not for importing all items into the game.
3. Reuse existing authoritative item IDs, recipes, resource conservation, ownership, durability, permissions and save schemas when an equivalent item already exists. Otherwise propose an ID and gameplay contract for creator approval. Attach cosmetic meshes to existing tools or validated station models; create simple appropriate collision proxies, tool handles and interaction anchors separately. Keep decorative meshes non-colliding unless needed. The assets do not contain Luau, animations, collision proxies, attachments, textures, sounds, or functional effects.
4. For stations, verify accessible work area and placement. For held props, verify grip and pivot. For mythical items, preserve the Veil and Amarith access rules; do not implement new magic, knowledge grants or political authority merely from an art asset. No automatic powers are authorized by this package.
5. Capture actual Blender and Roblox screenshots for review before integrating. Preserve approved originals, record versions, and test in a disposable launcher-managed world. No change to the live game is authorized by this draft alone.

## Verification
All 20 individual GLBs were exported and reloaded with trimesh. Geometry counts and triangle counts matched; bounds were finite. Preview.png is a software projection of the actual meshes, not an AI concept render. Native Blender and Roblox import, material appearance, collision, animation and gameplay have not been tested. Proposed names, scale and item uses are design decisions for review.
