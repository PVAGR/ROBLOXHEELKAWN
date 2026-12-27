# HK311 tick-one hotfix

Native user evidence: startup completes, then the simulation pauses at tick 1 with Person:136 attempt to index nil with 'trust' in adjustStress. The existing HK311 change accidentally inserted a trust audit statement into adjustStress, where rel is undefined. Move that statement into adjustTrust immediately after its clamped trust assignment; preserve stress accounting and trust history. No catch-and-ignore, no removal of relationships, no model or launcher changes.

Executed on Linux with the supplied adapted Lua 5.4 fixture, not Roblox Studio:
- Original hotfix source: opened observer world and pumped the real scheduler; reproduced tick-one error at Person:136 in updatePsych (Before.txt).
- Corrected source: verified stress changes with no relationship, trust change reason and delta, no-op trust, and stress not mutating trust records.
- Corrected source: initialized all animals and prompts, registered player, opened observer world and pumped 880 frames; completed tick marker 100 with no startup error.
- Corrected source: repeated in active player mode; completed tick marker 100 with no startup error.
- Rebuilt canonical place with only Person source changed; verified all 66 embedded scripts match source, unchanged non-script canonical XML, 229 terrain cache page hashes, 161 Genesis hashes, and 760 release hashes.

Native Studio physics, rendering, real Qwen and long-duration gameplay were not executed. The prior field-book fixture failure is not resolved by this hotfix. The original fresh-world launcher, optional named worlds, model settings, landscape and previous animal prompt correction remain unchanged. This is a targeted correction, not a new feature release.
