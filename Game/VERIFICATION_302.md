# HK302 launch checks

TEST_START_302.py exercised the default sibling search with user-profile access and recursive traversal forbidden. It skipped an uncommitted HK301 database, copied HK300 with a resident ledger, and skipped a second import. It exercised direct import of an HK301 path containing spaces and the launch callback with simulated Studio and installed-model checks. A second test copied an HK300 controller fixture with matching checkpoint bytes. TEST_LOCAL_301.py passed checkpoint readback, duplicate prevention, compatibility and loopback checks. Logs are in Results_302.

The place file and all 63 embedded sources match the HK301 manifest. No changes were made to the simulation, world schema or inference engine. Windows batch drag-and-drop, Roblox Studio and live Qwen were not run here. Use the root launch steps for native verification. A healthy launch reaches My_World ready with the expected generation and tick. Do not select F to recover an earlier save.
