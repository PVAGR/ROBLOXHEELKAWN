# Verification HK252
- `python test252.py`: 16 passed; actual isolated Lua functions and a real loopback WebSocket with fixture model, not Roblox or actual Qwen.
- `python Review/HK250E/test_stage2.py`: 31 passed; original ledger/evidence fixtures.
- Selected reporting/UI and preflight/timeout regressions: 13 passed; REGRESSION_252_RESULTS.txt.
- Broad historical suite: 24 run, 19 passed, 2 failures and 3 errors. See HISTORICAL_SUITE_252_RESULTS.txt. The handshake now includes exactDecision; old silence expectations and missing HK247 place are not valid current release acceptance tests. The older retry-think expectation is retained as historical evidence, not claimed passed.
- XML: 46 scripts, exactly 3 changed; non-source canonical XML equal. 161 original Genesis Python hashes unchanged. All embedded source copies verified. Build manifest and patch supplied.
- No native Studio, actual Qwen, long run, Windows launcher, physical construction, or crash-recovery validation available here. Default activation verified in source and fixture flow only. See native probe and startup guide.
