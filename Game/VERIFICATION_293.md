# HK293 test record

## Passed in this environment

- All 57 source files parsed through the Lua 5.4 adapter. The builder rereads the single Roblox XML place and compares every embedded script to its source.
- The loopback service tested the installed-world key, rejected an incorrect key, copied HK291 and HK292 fixture databases and refused overwrites. Launcher staging used simulated Studio and installed-model responses.
- Eighty-eight bridge and integration tests passed. The separate council tests cover conservation during trade, work costs, alliances, majority raids, a truce, defended stores, preference validation and expiry, and bounded histories. Model responses were fixtures.
- The in-game UI exercise used F7, three different board authors and three distinct village views. It rejected a distant deposit and a distant sighting, spent an item on a local watch, awarded a sighting once, and removed a distant creature rig. Three synthetic letters were used in the exercise. No fixture world is distributed.
- Each of the four routes had 401 water samples in the actual terrain function with seed 4401. This checks the head path against height and river proximity. It does not verify rendering or shoreline clearance of the full animated body.
- A previous one-village test checkpoint at tick 1305 kept its original ten residents and player, received six neighbors and reopened with sixteen residents. A separate portable restart used fresh processes for play, rejoin and ordinary departure. Compare the recorded results under Results_293.

## How to reproduce

Use a disposable copy. Run these commands in Game. The simulation tests require a Lua 5.4 shared library and the rebuild script uses lxml. Ordinary play uses the Windows launcher.

    python launch_unified.py --check
    python TEST_LOCAL_293.py
    python TEST_COUNCIL_293.py
    python TEST_REACHES_293.py
    python TEST_RETURN_293.py
    python TEST_HEARTH.py
    python Merge_FirstLight/Tests/portable.py
    python -m unittest -v test_unified test252 test254.Bridge test255.Bridge test257j.Bridge test280.Reasoning test285 test286 test287 test288 test289

## Native test outstanding

The portable game uses the actual scripts adapted for Lua 5.4, substitute engine services, simplified ground, stationary resident bodies, a real loopback WebSocket and a local SQLite database. Windows PowerShell, live Roblox Studio, the user's own HK291 database, GPU stability, natural resident behavior and actual Ollama generation were not available for verification. A model can give an inaccurate report. The evidence view exists so a developer can investigate. A missed final commit can lose changes since the previous successful checkpoint. In-flight movement, work reservations, model requests and animations restart.

For a native check, run the extracted batch file with --from-291, inspect the printed import source and generation, then run a 15-minute solo session. Visit all three settlements, contribute, inspect boards and record a creature. Check the local model status in Origins, pause and save, compare the next launch with the last saved tick. Verify one actual authored letter in Creator reports against its in-game evidence. Retain native logs if Studio exits unexpectedly.

## Final regression run

The longer exercise ran through 320 simulated seconds, 800 ticks and 13 confirmed generations. Reopening a group with no prior assistance reservations first added two empty fields. The restore path was corrected to preserve their absence. Replaying the same checkpoint passed the full recursive comparison twice, including the council, world, active work group, recent action proposal and letter archive. Generation 14 restored the changed departure position. The private text report contained all three expected test letters by village. LongReturn.txt combines the original save run and final replay.

Legacy.txt uses a test database shaped like HK291 with its absent-board sentinel and missing position, journey and hotbar data. The test preserved available legacy fields, added the neighboring villages, saved to the copy and reopened with 16 residents. It did not require a lantern or position that was never stored. The original fixture remained on generation 1.
