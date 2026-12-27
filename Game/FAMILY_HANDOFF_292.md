# HK292 developer handoff

The entry point is START_HEELKAWN.bat above Game. The only template is HeelKawn_292_Homecoming.rbxlx. REBUILD_292.py synchronizes Complete_Embedded_Source and the active manifest in a development copy. launch_unified.py runs the same model and local world. The staged private place contains its own checkpoint credential. Never ship it. The HK291 importer copies a closed committed database and resident history into an empty installation with a fresh key. Original files stay in place.

The local service enforces a branch and generation check, allows same-tick changes and retains two generations. Payloads are limited to 8 MiB. A failed write can fence the writer. Preserve the database on failure. There is no automatic rollback. The game captures the player before the character is torn down and holds simulation while paused. The bridge ledger is separate from physical snapshots. Back up both together when closed.

Compare the numeric timings in My_World/LAST_SESSION.jsonl with Studio Output and driver evidence. These samples are recorded at commits, so they cannot diagnose the cause by themselves. Existing model uncertainty holds remain in force. Use launch_unified.py --feedback only to review private evidence locally. Earlier reports and evidence are historical.
