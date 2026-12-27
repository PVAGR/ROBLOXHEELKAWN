# HK299 verification

This build is a local Studio test candidate. The portable harness runs adapted server and client code under Lua 5.4, with simulated Roblox services. World writes use the real loopback WebSocket path and SQLite. Tests use temporary profiles and controlled replies or disabled inference. No live Qwen, native Roblox renderer, Windows installation or player save was available here.

## What ran

| Test and retained result | Check |
| --- | --- |
| TEST_RETURN_299.py, Results_299/world.txt | Seven paid placements across four reported inventories. The first candidate plot was reserved for a workshop. All fixtures had overhead cover and a calculated standing point. All repeat requests reused a fixture without charging again. Four prices, workshop, insufficient funds, client purchase, staged halls, board locks, four local exchanges, one joint exchange, taming, silver, dismount and repeat loot refusal ran. The second process reopened generation 2 at tick 12 with 121 components. |
| TEST_VARIANTS_299.py, Results_299/variants.txt | All 12 combinations of size and trim, three workshops, gardens, hearths, exact payments and clearance between all 18 occupied building plots. The test checks generated parts and coordinates. |
| TEST_RETURN_299.py with HK_SOAK_299 set to 1, Results_299/observe.txt | The portable clock reached tick 678 without intervention. Six autonomous orders were recorded, two per town. Five halls opened. The next process recovered generation 9, six orders and 58 components. This run preceded final menu and Field book cleanup. |
| TEST_UPGRADE_299.py, Results_299/migration.txt | An HK298 test database with 37 components was copied at tick 687. The copy advanced, committed and reopened at tick 690. The source checkpoint was unchanged. |
| TEST_DELEGATES_299.py, TEST_RECEIPTS_299.py, TEST_HALL_299.py, TEST_KIN_299.py and local checks, Results_299/subsystems.txt | Model transport doubles exercised separate actor stores, four-party transcript validation, refusal of changed testimony, action receipts, trips to all three stores, raid defence, migration discovery and readback failures. The isolated ward reached tick 12000. A separate 29-actor fixture checked individual entries, results and letters. |

The restart tests compare selected player values, construction, the Varkesh state, town districts, correspondence, store and clock. They do not compare every ephemeral runtime object. The controlled meeting test in world.txt uses a separate temporary mail state. The stored letter path is covered by the bridge tests. Historical tests in earlier numbered folders correspond to older builds.

## Reproduction

From Game in an environment with Python 3, the included modules, Lua 5.4 and lxml, run python REBUILD_299.py to synchronize the source and place. For a read-only launch check use python launch_unified.py --check. Execute the test files named above with Python individually. The upgrade script takes the path to a disposable HK298 My_World fixture. No test needs to run before ordinary play. The final archive is checked in a separate extraction for unique paths, CRCs, file checksums, launcher manifest and one template. SHA256SUMS_299.txt covers all entries except itself.

## Outstanding native checks

Check the camera angle, foliage clearance, actual standing access, collision, doorway traversal, walking interpolation, mount positioning and readability under Studio lighting. An actor can still be blocked by full lots, later terrain edits, lack of resources or a genuinely unreachable object. The old no-site search has been removed from new furniture orders. Prior letters remain as observations. Live Qwen coverage depends on inference throughput. Meetings queue one speaker at a time and may end without a report. Local movement and work can occur between model decisions.

This run cannot establish indefinite uptime. Checkpoints have a 32 MiB payload ceiling, game histories are bounded and plot and component capacity are finite. A native crash may lose changes since the last confirmed checkpoint. The archive includes no private database, model weights or login details.
