# HK291 verification

- PASS server startup	10	45	68	162
- PASS player registered
- PASS field book	No site chosen
- PASS heartbeat	Running	1
- PASS HUD, state, splash dismissed
- PASS movement through tutorial
- PASS step kit placement and consumption
- PASS second placement rejected without a kit
- PASS out-of-range stock interaction rejected
- PASS first journey, inventory, build, resident list
- PASS observed resident choices	10
- PASS observer mode and return to play
- PASS journal, trade, settings, help, direct field book and compass
- PASS simulation completed through tick sample	50
- PASS selective and full previews, stale refusal, accept, keep, credit and inheritance
- PASS private lineage response
- PASS world projection incl pending draw	71
- Captured bytes 175301
- PASS duplicate, stale writer, same-tick change, damaged checksum, branch and rollback guards
- PASS new Python process reopened exact physical checkpoint

The full adapted restart check did not complete. See HEARTH_RESULTS.txt for the last step and any error. Do not treat the restore as verified.

The adapted fixture runs the game logic under Lua 5.4 with stationary bodies and substituted client and engine services. It supplies a storage-capable host marker and a JSON encoder. The SQLite restart uses a separate Python process. No native Studio launch, real Qwen request, graphics or production world was tested here. The WebSocket service test uses a temporary private directory. Historical evidence is unmodified.
