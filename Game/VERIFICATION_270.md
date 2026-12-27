# Verification HK270
- 7 new offline tests passed, including real loopback HTTP fixture for CPU request options. Fixture is not Qwen.
- 9 HK269 hold regression tests passed (Lua excerpts and launch guard checks). No Roblox, Ollama, Windows GPU test or driver change was executed. Prior HK269 408 selected checks are historical, not rerun or included in the new count.
- All 161 original Genesis hashes and exact HK269 place bytes are checked by packaging.
- CPU server environment helper and CPU residency check are staged, not connected to a real running Ollama server. The bridge uses the dedicated CPU endpoint and request overrides when eventually enabled. All ordinary launchers remain on hold. Native stability, current temperature, peak VRAM, fault initiation, and driver/hardware remediation are not established. No claim of permanent fix.
- Historical test241 expectations for 30m keepalive differ from the new 5m policy, and old version-specific tests remain historical; broader suites not rerun.
