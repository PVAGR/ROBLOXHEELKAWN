# HK294 verification

The logs in Results_294 come from an isolated Linux test workspace. Engine tests use Lua 5.4 with syntax adaptations and Roblox service substitutes. WebSockets, HTTP loopback, SQLite and the archive checks use actual local implementations. No Windows shell, Roblox Studio rendering or live Ollama inference ran here. This release needs a native playtest, especially for memory use, cave collision and long sessions on the target GPU.

## What passed

- Return.txt covers a 550-tick simulation and two subsequent process starts. The manual save reached generation 10. On return the underground pose, chosen people and sale persisted. Character removal before player removal then produced generation 11. The next process restored the ordinary exit location at tick 550. The test compares selected persisted world and player state before the clock moves. Board letters in this test are fixtures.
- Upgrade.txt covers an HK293 fixture at tick 800 copied into an empty HK294 installation, committed and read again. The original remained unchanged. This does not test all legacy terrain edits or every possible save.
- Local.txt covers loopback authentication, key reuse, missing database protection, version discovery and copy refusal over existing progress.
- Verify.txt and Receipts.txt cover synthetic positives and failures including mismatched letter text, absent inference, unapplied decisions, stale run, missing vote and damaged digest. Deterministic replies pass through production response parsing and actual exact-entry receipts. The HTTP test uses an ephemeral port. Sample data is confined to temporary directories.
- Bridge.txt records 88 passing tests. Council.txt covers trade, collaboration, defense, raid, truce, preferences and expiration. Deep.txt covers the Varkesh and equal skill modifiers. Return.txt also covers distance checks and duplicate-sale refusal.
- Chart.txt covers 229 compressed pages, 3,677 writes to a test terrain receiver, 506 bulk fills and 7,354 surface comparisons. Rivers.txt covers 401 points per creature route. Parse.txt covers all 59 adapted sources. The rebuild verifies script and page hashes against the XML place.

## Local confirmation

Follow READ_ME.txt. Record two committed generations, a direct-parent relaunch, an action and a delivered report for each village. Compare the three F7 boards with the counts. Check qBallots separately for [Q] preferences in the most recent decisions. Inspect F8 before and after returning. Try leaving midway through rigging, then sell once, and confirm the silver and cooldown. For a performance check, cross the causeway into the hall, visit the dock, and play through several save cycles while watching Studio Output and memory. Preserve any first error and the last saved generation.

The monitor checks retained evidence for the latest saved run, grouped by current residence. It cannot prove mental independence, successful completion of every action, frame stability, continuity before the retained checkpoints or every unsaved in-flight change. A quiet model, rolled-off letter, changed residence or recent relaunch can leave a pending count. Use the default local launcher for monitoring. A secured relay has a separate authentication path.

## Reproduction in the engineering environment

Run inside Game with Python 3 and the included modules. The portable test harness needs the system Lua 5.4 shared library. Chart replay also needs libzstd. XML rebuilds need lxml.

    python launch_unified.py --check
    python TEST_LOCAL_294.py
    python TEST_VERIFY_294.py
    python TEST_RECEIPTS_294.py
    python TEST_COUNCIL_293.py
    python TEST_REACHES_293.py
    python TEST_DEEP_294.py
    python TEST_RETURN_294.py
    python TEST_CHART_294.py
    python Merge_FirstLight/Tests/portable.py
    python -m unittest -v test_unified test252 test254.Bridge test255.Bridge test257j.Bridge test280.Reasoning test285 test286 test287 test288 test289

For a cross-version fixture, run TEST_RETURN_293.py in a separate original HK293 engineering extraction with a temporary output folder and play as positional arguments. Run TEST_UPGRADE_294.py in HK294 with that fixture folder as the argument. Use disposable test copies only. Earlier numbered documents and manifests describe historical builds.
