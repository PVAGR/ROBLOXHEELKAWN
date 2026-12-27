# HK296 verification

This is a Windows Studio development build. Portable tests run adapted source in Lua 5.4 with simulated Roblox services and use Python for the real local database, loopback and bridge. Tests containing model responses use fixtures. Roblox physics, graphics, Windows startup, live Ollama inference and long native sessions remain unverified.

## Portable checks

Use Python from Game. The integration harness expects a Lua 5.4 shared library on Linux. Rebuilding the place requires lxml. Playing the packaged build does not require the portable harness.

| Command | Coverage |
| --- | --- |
| python launch_unified.py --check | Manifest and local checkpoint preflight |
| python TEST_LOCAL_296.py | Launch staging, WebSocket key, missing database refusal and imports 291 through 295 |
| python TEST_UPGRADE_296.py PATH | Copy a closed test fixture created by HK295 TEST_RETURN_295.py in play mode. Restore twice, check coordinates against that fixture and confirm the source is unchanged |
| python TEST_RETURN_296.py | Fresh play, UI and manual save followed by two separate restart processes with serialized state comparison |
| python TEST_KIN_296.py | 4,000 ticks plus three controlled trade visits. Checks saved construction, family plans, eight births including grandchildren, family visits, three building types, four customs, child-specific simulated inference and adaptive resource priority |
| python TEST_HALL_296.py | Four founding authors, individual sqlite files, exact targets, receipts, board matching and rejection of altered text |
| python TEST_REPORTS_296.py | Earlier reported material and route cases |
| python Merge_FirstLight/Tests/portable.py | Inherited portable world checks |

Results_296 contains logs. The 98-test Python regression run includes deliberate startup refusals for invalid configurations. Its final unittest status distinguishes expected refusals from failures. The long simulation uses local decisions for growth. A separate controlled test supplies trading partners with surplus to exercise Two Lamps. These outcomes do not predict a particular live playthrough.

## Native acceptance

1. Close HK295 after a confirmed save. Use the import instructions in READ_ME.txt. Confirm the correct world, account, player inventory and position before moving. Run the included --verify monitor in a second window.
2. Walk the entire lower road and check doors, overhead terrain, illumination, frames and newly opened rooms. Check each F8 page at the target display scale. Track a child and inspect the family links.
3. Save during construction, exit and reopen the same folder. Compare the construction stage, blocks and resident count. Repeat with an expected child. Watch for one birth and one home assignment.
4. Leave the monitor running across saves. Check QWEN, WARD, PROVEN and the individual board letters. A fresh run requires new evidence. Any current resident without an entered action and delivered model letter keeps the Hall pending.
5. Play beyond the prior crash window and monitor Studio Output, local logs, memory and GPU usage. If a crash occurs, retain the last committed world and private logs for diagnosis. The portable pass cannot establish driver stability or guarantee recovery of unsaved changes.

## Observed milestones

The longer UI run saved five Varkesh and five lots at tick 655. It selected the first child from the expanded roster and restored the saved lower-gallery position. The separate 4,000-tick test reached 12 residents, including grandchildren. It reconstructed a partly built room and an expected child from serialized state and checked stories exchanged on visits. The wide-map sample, seed 4401, measured a minimum surface height above 83 studs across the new underground footprint sampled at two-stud intervals. Verify terrain and character collisions in Studio.
