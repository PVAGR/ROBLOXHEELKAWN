# HK356 release verification

Inputs: the two creator-supplied HK354 ZIPs (identical SHA-256 ad4a2b70bf2a766637ba53b99396ed85eb3c51bfaf8e0863f0304a09040969e2) and the previous permanent HK355 reconstruction. The two new archives are identical to the prior HK354 backup, so no older files were substituted over HK355.

## Changes
- `named_worlds.py`, `world_menu.py`, `session_bridge_325.py`: recoverable removal of invalid inactive slots; preserved save and uncertain-inference guards; title-menu recovery and retired-session protection.
- `FirstLight.luau`: shows unavailable save slots and uses a persistent, explicit two-click delete confirmation.
- `WorldSave.luau`, `HeelKawnWorld.luau`: prevent a private launcher from silently entering an unsaved temporary world when its service is unavailable. Longer bounded initial probe.
- `HeelKawnWorld.luau`: bounded expanded World Tree site search, actual ramp radius, non-destructive scenic fallback, and persistent canopy-only streaming; existing full design kept.
- `HeelKawnPlayerUI.luau`: actual generated World Tree location and status in World Overview; existing observer camera only.
- `TEST_HK356.py`: source-connected and temporary-directory regressions. Lua selection tests require system Lua 5.4 on Linux; they are not native Roblox tests.

## Results
28 tests passed across the new tests, existing menu/session suite and selected recovery suite. Tests include a real loopback WebSocket with throwaway checkpoint database, readback of exact bytes, corrupt/missing save removal, confirmed archival, refusal of linked and active saves, uncertain-turn protection, deterministic expanded tree search, scenic-only and no-site behavior. One ResourceWarning in the older session tests did not fail the tests. See the included test transcript. The pre-existing test harness does not provide native Roblox terrain, physics or Windows process evidence.

Candidate rebuild and promotion passed. All 896 manifest-listed runtime files match; all 80 embedded scripts match normalized editable sources. All existing Art, Studio asset and WideTerrain files preserved byte-for-byte. No save files were transferred or modified. The full World Tree may remain scenic-only if no safe ascent site exists; the code does not overwrite settlements to force placement. Native gameplay, Windows locking/recovery, actual save restoration and performance require Studio review. The compatibility runtime identity remains HK347; new revision marker is HK356. No publication or external uploads performed.
