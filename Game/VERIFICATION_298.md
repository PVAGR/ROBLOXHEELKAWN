# Verification of HK298 Homesteads

## Portable results

See Results_298. The scripts run through a Lua adaptation with simulated Roblox services. WebSocket transfer, SQLite, identity checks, byte comparison and checkpoint restore use the implementation shipped here. The service doubles supply synthetic terrain and model outputs. No private player data was used.

- final-return.txt covers a new game, title, observer, direct play, autosaves, ordinary departure, a returning trader, family state and three separate processes. At tick 658 the restart comparisons included inventory, position, resident relationships, construction, weather, settlements, resources, creator reports and the lower ward.
- upgrade.txt verifies an HK297 fixture copied into an empty installation, opened twice and compared with its untouched source. watch.txt checks observer camera travel and title hold.
- finalplans.txt covers the six plans, zero coverage with inference disabled, blocked overlap, insufficient funds, actual charge, readback and restart with 37 components at tick 687.
- proof.txt adds the in-game Verify save check on a disposable My_World installation with inference disabled. An offline runner must never be shown as verified.
- npc.txt covers the replacement private site, a full backpack, stone supply selection and complete workshop references. It exercises the executor directly. It cannot measure how often live villagers will finish a project.
- kin2.txt covers a lower ward through 12,000 ticks including restoration with 42 residents and 55 lots. A separate phase gave each of 29 residents a controlled model choice, entry, outcome and delivered letter. This is an isolated ward test.
- receipts.txt exercises successful attempts and exact entries for three synthetic villages. One withheld receipt lowers coverage to two of three. A matching receipt restores three of three. local.txt injects a wrong disk readback, confirms refusal, then verifies the retry. The simulated pause in that log is intentional.
- bridge.txt covers 98 regression tests. The archive builder checks CRCs, unique filenames, hashes, a single place, and launch checks in a clean extraction.

## Local qualification

Follow READ_ME.txt. Confirm HK298 on the title and use the same Roblox account. Save before checking the bridge. Verify that each resident with a start has a real task name in Audit. A Qwen response can expire or become invalid. Wait for outstanding receipts and another save before judging a gap. A single model serves the population in turn. Compare the last title tick with a cold restart, then inspect a house, a trader and a family. Record the first error and approximate tick if Studio quits.

This environment cannot run Windows Studio, the user's GPU or their installed Qwen. Unlimited runtime, long-run frame rate, live inference for every NPC, and recovery after abrupt native process loss are unverified. Local checkpoints retain two generations, with a 32 MiB transfer limit. The simulator retains bounded histories and has a finite construction budget. Late changes since a commit can be lost.

## Repeatable tests

From Game with the portable harness dependencies installed, run python TEST_RETURN_298.py, python TEST_LOCAL_298.py, python TEST_KIN_298.py and python TEST_RECEIPTS_298.py. TEST_UPGRADE_298.py accepts a test-only HK297 directory containing world.sqlite3. Use a disposable copy of the returned HK297 test database for each of the watch, plans and npc modes of TEST_RETURN_298.py. The plans test must use a directory named My_World under a disposable installation so the ledger reader can locate the database. Run reopen on the plans copy. These developer tests do not need to run to play.
