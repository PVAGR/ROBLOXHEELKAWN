# First Light terrain cache

The normal menu launcher streams the verified zlib-compressed SmoothGrid into the private place and omits the previous grid's physics cache. Studio builds collision data while opening the private place. The canonical place stays unchanged outside its scripts. The temporary place is larger and opening Studio can take longer. Time the full Play request and the interval from New Game separately.

Use the cache only for a fresh profile 371 slot with mainland half-extent 4200, sea level 40 and both seeds 4401. A restore follows its original generation and checkpoint replay paths. The fresh map ends before the outer streamed regions. It contains no resident history, structures, player edits, private launcher keys or save files.

## Rebuilding the cache after geography changes

1. In a disposable Studio edit session with the current modules, clone WorldGeo, GreatRange and TerrainStrips into a common folder. Use an isolated Terrain copy. Force a voxel read before clearing a deserialized terrain object. Verify empty space across the whole chart before starting. A template ridge at (400, 200, 0) can otherwise survive above the new surface.
2. Call GreatRange.setExpanded(true,371), then WorldGeo.init(4401,{worldSize=8400,mainlandHalf=4200,freshWorld=true}). Call TerrainStrips.apply with the isolated terrain, ServerStorage.HK294Terrain, a progress callback and preloaded=false. Do this before civic terrain, decoration and simulation.
3. Require all writes to finish. For this release they cover 765,673,360 voxels in 17,331 submissions. Verify air at (400, 200, 0). Copy the inclusive Region3int16 from (-2225,-28,-2891) through (2224,103,1049). Its size in cells is (4450,132,3941).
4. Export only this TerrainRegion from Studio. Extract its SmoothGrid binary property without the container or property length prefix. For an XML model, decode its BinaryString from base64. Compress the resulting bytes with Python zlib.compress(grid,6) into Game/WideTerrain/Fresh371.zlib. Confirm an exact decompression round trip.
5. Review the generator source fingerprints in REBUILD_CURRENT.py for compatibility. Rebuild, verify the candidate, promote and run the launcher's --check. Use an isolated collection and a new world to check HKStartupTerrainCached, HKStartupStages, avatar readiness and the geography audit in docs/EVIDENCE/SacredAlignmentAudit.luau. Confirm the plateau and distant islands are grounded. Never cache a running world.
