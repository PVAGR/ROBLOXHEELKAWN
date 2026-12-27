# HK307 verification
Executed four focused actual-source Lua 5.4 adapter checks, 11 inherited HK306 checks and four HK305 checks, all passed. The first focused run failed because the mock omitted Roblox table.clone; fixed the fixture and reran. Portable syntax adaptation: 64/64 source chunks parsed. These are isolated or mocked tests, not Roblox Studio or Qwen execution. No native qualification. Full historical suite not rerun. Rebuild verifies non-script XML, terrain page hashes and original Genesis hashes; see Results_307/rebuild.log. Launcher integrity result in Results_307/launcher.log.

Integrated mocked startup reached Kernel.init tick 0; command timed out before completion, not counted as passed.
