# Permanent repository verification (HK364 internal development revision)

Baseline: ROBLOXHEELKAWN_HK363.zip. The distributed name is now ROBLOXHEELKAWN.zip, with one permanent root. No changes to canon or artwork. Exact gameplay edits are in FINAL_REPOSITORY_CHANGES.patch.

## Changes
- Autonomous workshops use the existing local construction planner and paid, incarnation-bound physical component executor, not the Township whole-building installer. A workshop project is distinct from personal shelter; construction requires current reservation and payment authority. A completed covered bench, with a valid approach and recorded floor/roof/bench incarnations, is required before workshop registration. Work use validates physical contact; registration does not imply actual production. Existing modular workplace repair can resume its own site; legacy workshop records and explicit player commissions are retained.
- Removed fixed 16-wood autonomous workshop/civic housing prerequisites and workshop delivery reserve. Actual pending component costs drive gathering/reservation. Founder relocation no longer zeros personally allocated inventory. Existing saved worlds are not changed by this offline build.

## Executed verification
- 72 selected regression cases passed (7 new workshop cases; 65 earlier cases, including HK363's original failure comparison against the HK362 repository). See FINAL_REPOSITORY_TEST_RESULTS.txt. Tests exercise real extracted source functions with controlled Roblox geometry, contact and payment substitutes. Not a complete historical test sweep.
- REBUILD_CURRENT.py checked non-script XML structure, 80 embedded scripts and all 229 terrain pages. PROMOTE_CANDIDATE.py verified 897 candidate entries and 896 final runtime files. launch_unified.py --check returned Verified 896 runtime files.
- All 65 art files and 230 WideTerrain files (including index) byte-identical to HK363.

## Limits and acceptance
Native Windows Roblox Studio/Luau compilation, long-run simulation, actual route/physical construction and save migration were not executable here. The workshop still uses the bounded habitation envelope planner and a finite furniture placement search; neither is unrestricted invention. Authored civic halls still have scripted staged assembly, some specialized legacy construction/furnishing behaviors and player-requested commissions remain, and no exhaustive guarantee against predetermined behavior is made. The current workshop is individually initiated and funded; generalized multi-owner workshops and succession/repair after the builder dies need further design. The legacy workshop replacement procedure is preserved for legacy buildings; modular repairs use the owner's project. Do not interpret geometry as evidence of occupancy or production. Test a disposable fresh world and copied existing save before trusting this revision with the sole persistent civilization. Keep the GitHub repository private. No remote publication performed.
