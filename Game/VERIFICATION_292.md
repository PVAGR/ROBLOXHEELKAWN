# HK292 verification

## What passed

The portable test played 522 simulated seconds through tick 1,305. A local WebSocket transferred the game snapshot to SQLite. Save & pause held generation 18 (294,268 bytes) still while the simulated clock continued pumping. A second process loaded that snapshot before the next tick, compared the player, ten residents and their recorded fields, and checked the placed step and world state. Removing the avatar before player departure produced generation 19. A third process loaded it, repeated the comparisons and verified the changed position. See Results_292/01_Play.txt through 03_Return.txt. These are simulated game seconds. The timing sample is from the fixture and says nothing about real GPU usage.

TEST_RETURN_292.py compares the saved values recursively for the listed fields, including needs, inventory, profession, skills, hotbar, family, memories, pending heritage, first journey, location, stockpile, weather, wildlife, terrain changes, construction, settlements, footpaths, active quests and the reasoning kernel. It also checks lineage and controls, including resuming, placing one paid-for step, preventing a second free placement, and lighting the store lantern. This does not check every possible event or character state. Transient animation, pathfinding and pending model calls can restart. Ground placement may adjust height.

TEST_HEARTH.py passed the separate game VM restore and the corrupt, stale, duplicate, rollback and branch checks. The HK291 test never supplied the saved object to its second game VM. A separate transport test now uses the actual checkpoint code on both ends. HEARTH_RESULTS.txt contains the updated run. Its unavailable DataStore warning is expected for that isolated fixture. Reports numbered 291 and earlier describe previous builds.

The loopback test passed key rejection, launcher staging, missing database protection, HK291 fixture import and duplicate refusal. The simulated model and bridge suite passed 88 checks. The terrain replay matched across 1,845 strips and 92,641,824 voxel positions. All 55 adapted chunks parsed. REBUILD_292.py compares all 55 sources to their place entries.

## Test scope

No native Roblox Studio, Luau compiler, Windows graphics driver, real Qwen inference or user save was available here. The game harness uses adapted Lua 5.4 with a flat terrain fixture, stationary actors and substituted engine services. The separate terrain replay checks the generated data stream. The launcher test simulates the installed model fingerprint and opening Studio. The crash after several minutes has no confirmed cause. The new load scheduling and memory reductions require a native run. No deployment or live service writes were performed.

## Reproduction

Run from Game in a clean extraction. The development simulations require a Lua 5.4 shared library accessible to the included Python harness. Rebuilding requires lxml. These are separate from playing.

    python launch_unified.py --check
    python TEST_LOCAL_292.py
    python TEST_HEARTH.py
    python TEST_RETURN_292.py
    python Merge_FirstLight/Tests/portable.py
    python Merge_FirstLight/Tests/check_terrain.py
    python -m unittest -v test_unified test252 test254.Bridge test255.Bridge test257j.Bridge test280.Reasoning test285 test286 test287 test288 test289

Set HK_STRESS=14 in the test environment before TEST_RETURN_292.py to reproduce the longer exercise. Use a disposable copy for tests. SHA256SUMS_292.txt uses paths relative to the extracted top folder. The manifest protects the launch files.

## Native acceptance still needed

Run solo for at least 15 minutes, including walking out of the village, gathering, construction and talking near residents. Watch for an increase in applied Qwen choices in Origins, check the console for committed generations and follow the return test in READ_ME.txt. Compare before and after a second ordinary departure. If Studio exits, preserve the Studio log, last console line and numeric checkpoint diagnostics. Keep the private world, its key and resident records local.
