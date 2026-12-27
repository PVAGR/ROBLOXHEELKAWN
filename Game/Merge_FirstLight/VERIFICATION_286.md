# First Light verification record

**Status**   Local Studio test candidate, built and exercised offline. No native Roblox Studio session ran in this environment.

## What was verified

| Check | Result | Scope |
|---|---|---|
| Input archives | Three intact ZIPs with 930, 1,123 and 879 files | CRC checks and comparison with 929 HK275, 1,122 HK285 and 878 Foundation 058 payload hashes |
| Game assembly | 2,516 distinct instance references and 52 embedded scripts | Every source matched its packaged file. The original non-source XML matched after accounting for six new scripts, the server cache, the streaming target and HTTP setting. |
| Original scripts | 38 preserved byte for byte, eight revised, six added | The original WorldGeo, Celestial, GenesisBrain, Person and Construction scripts are unchanged. |
| Source patch | 52 of 52 reconstructed | Applied against the original Complete_Embedded_Source folder in a temporary directory with zero fuzz, then compared each file byte for byte |
| Portable syntax | 52 of 52 loaded by Lua 5.4 after mechanical syntax adaptation | No Studio compiler or native type checking |
| Inherited tests | 447 earlier and 54 recent checks passed | Selected fixtures from the verified HK285 ZIP with current source overlaid. Historical launcher and bridge fixtures are included in this count. |
| Focused behavior | 15 groups passed | Resident approaches, personal bench recall, material checks, agreements, guide evidence, workshop display, inventory conservation and layout math |
| Integrated exercise | Passed through sampled tick 175 | Both server entry scripts, 13 client entry scripts including the disabled board guard, game modules, event dispatch, avatar, controls and timed work in a host fixture |
| Terrain replay | 1,845 sections, 92,641,824 voxel slots, peak 135,168 per write | Every region, material, occupancy value and clipped-edge marker matched the offline generator recording. The decoder, wrong-seed and wrong-revision fallback checks passed. |
| Preserved reference | 161 original files, master handoff and contract hashes matched | 31 ledger and 25 evidence tests passed. Seven additional checks concern archived HK275 data only. |

## What happened in the integrated exercise

The server created eight founding residents and two travelers, registered the fixture player and supplied the HUD with live inventory state. Five distinct kinds of initial plan appeared, including exploration and work. Later, ten recorded resident decisions were visible in observer mode. At that observation two current task types were represented. These snapshots are specific to the fixture.

The test sent movement, key and GUI events. It took three wood from a real game resource record, stored one, gathered two stones, made a stone tool, collected berries, prepared a wooden step with the two remaining wood, selected it in Inventory and placed it. The test checked the resulting component count and kit consumption. An extra placement without a kit and an out-of-range stockpile action both failed. Journal, trade, settings, guide, resident view, compass and return to direct control were exercised. No data store was opened.

## Limits of the evidence

The harness loads adapted Lua source. It supplies a flat terrain plane, controlled ray hits, simplified instances, deterministic test inputs, a synthetic clock and service stand-ins. It positions the test avatar at interaction points. It never runs Studio physics or renders a frame. NPCs lack native movement and animation. The game’s existing fallback foliage was used in this fixture because it has no editable mesh API. The startup exercise begins with a terrain-revision-12 fixture. The separate terrain test records the revision-7 migration and uses libzstd to emulate decoding. A digest match establishes offline agreement, with no implied native timing or memory guarantee.

The large terrain workload still runs on each fresh Play. A full procedural fallback remains for incompatible caches. The lower streaming target is a resource-use choice and may reduce distant detail. There is no demonstrated graphics-driver fix. Roblox permissions, audio and animation asset access, actual character reach, path contacts, hardware performance, sustained autonomous workshop use and long-run survival require real Studio observation. Inference, persistent restores and public multiplayer were deliberately excluded.

See Results for output and Native for the optional read-only checks. Historical telemetry in inherited.txt comes from tests of the previous bridge, including intentionally rejected fixture input. The playable place never starts that bridge.
