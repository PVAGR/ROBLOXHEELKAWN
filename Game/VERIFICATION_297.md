# HK297 verification

## Portable results

Tests use the game source adapted to Lua 5.4 with Roblox service doubles and real local Python, SQLite and loopback WebSocket code. Model tests substitute deterministic Ollama answers. Native Studio visuals, physical collision, mouse interaction, Windows file dialogs, GPU stability and live model latency have not been measured here.

| Test in Game | Result and scope |
| --- | --- |
| TEST_LOCAL_297.py | Launcher staging, database protection, HK291 through HK296 discovery, single-source copy, preserved ledgers, second launch and selection among multiple copies |
| TEST_UPGRADE_297.py | A generated HK296 tick 655 fixture with a child was copied, loaded, committed and read again. Source stayed unchanged. |
| TEST_RETURN_297.py | Title gate, free observer, Save, Save & title, direct play, village boards, birth and two restarts. The test saved at tick 658, compared serialized state, then checked a departure after character removal. |
| TEST_RETURN_297.py in watch mode | Generated HK296 world remained paused at the title. Load & observe, F7 camera jump to Emberfell, F8 camera jump underground and Save & title succeeded. |
| TEST_KIN_297.py | 28 residents and 36 lots at 6,000 ticks. A later 29-person roster completed controlled model choices, watch results and board correspondence with 29 individual ledgers. This test explicitly offers each individual a turn. |
| TEST_HALL_297.py | Model bridge, targeted trips, supply conservation, board delivery and mismatch refusal |
| TEST_VERIFY_294.py and populated checkpoint audit | Positive and negative monitor checks. A real portable checkpoint lacking inference records returned zero of fifteen with model evidence. |
| Python regression selection | 98 tests passed. Expected negative launcher cases deliberately print startup errors. |
| REBUILD_297.py | Single XML place with 59 embedded scripts checked against source |

## Reproduction

Run the named scripts with Python in Game. The portable engine tests use Linux with Lua 5.4 and the rebuild requires Python lxml. For the upgrade test generate an isolated fixture using the previous HK296 release with TEST_RETURN_296.py FOLDER play, then run TEST_UPGRADE_297.py FOLDER from HK297. For the camera check run TEST_RETURN_297.py COPY_OF_FIXTURE watch on a separate disposable copy. Never run these tests on your play folder. Results_297 contains the logs.

## Native checks

1. After a confirmed save, close the old Studio and launcher. Extract the new archive and launch it. Confirm the actual old generation and tick on the title. Open observation. Verify F7 and F8 views and camera collision.
2. Watch a birth and a new doorway. Check the specific failed MaxDistance case in Studio Output and verify that ticks keep advancing. Inspect a new eastern gallery and enter a home.
3. Save, then use Save & title and reopen the same folder. Compare the household, player, pending deliveries, buildings and food. Inspect the monitor across the session boundary.
4. Leave the game running past the previous failure window. Check WATCH_QWEN.bat, saved generations and per-person coverage. A single loaded model cannot answer every NPC simultaneously. Read these counters in the context of actual response time.
5. Preserve an untouched closed backup. Checkpoint size is bounded at 32 MiB. This limit was raised on both ends. A successful stress test at that size is still outstanding.
