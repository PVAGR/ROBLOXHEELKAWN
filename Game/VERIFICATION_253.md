# HK253 verification

- Executed `python test253.py`: 11 tests passed. Uses extracted actual Luau functions adapted for Lua 5.4 with fixture dependencies, static UI wiring and adapted UI syntax compile, actual Python bridge with a fake inference backend. The actual transfer fixture tests conservation and stale row revision rejection. One initial fixture failed because its stockQuantity dependency was missing; corrected the fixture, reran, all 11 passed.
- Executed `python -m unittest test252 -q`: 16 tests passed, including the exact-decision and local simulated WebSocket exchange. No native Roblox or real Qwen execution.
- `python build253.py`: pinned baseline SHA256, 46 embedded source scripts, 3 changed and 43 identical; non-source XML canonical equivalence; original Genesis source hash checks pass. Model weights, receipt protocol and physical checks unchanged.
- The legacy 252 broad historical suite had five failures or errors; its results remain in the archive. This release reran the specified selected suites, not that broad suite. No claim of zero failures across historical tests.
- No native claim about speed, physical movement, UI clipboard, persistence or long-term behavior. See NATIVE_253_CHECK.md.
