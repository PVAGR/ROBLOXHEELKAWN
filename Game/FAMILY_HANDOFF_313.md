# Family handoff for HK313

The only place is HeelKawn_313_CommonGround.rbxlx. Start with the root launcher for private saves and optional local inference. The full source resides in Complete_Embedded_Source. The working tree recovered for this release grew out of GPT_HEELKAWN_311_TICK_ONE_HOTFIX.zip. The later HK312 logs showed an older letter format than the recovered council code. Preserve them as observations of that session. No old save or external HK312 installation was imported.

## Where to work

- Beasts owns the finite pasture herd. Its save rows store scalar state, owner identity, feeding times, coat timers, ride count and positions. Conclave owns separate road horses and the physical delegation. The two systems share no mount entitlement.
- CreatorBoard assembles turn observations. ResidentMind supplies local choices and project records. model_bridge validates Qwen replies against the available jobs or the recorded priority. The stored text always retains its source. Choices and model language are distinct. The game selects the concrete job from the register and vote.
- Conclave publishes the directive when the chair writes. Stewardship assigns a local job or a High Council compact. Township constructs the village buildings, locates benches and displays spare cases. The world controller executes work. ResidentMind records the event and attaches the outcome to the original letter.
- A failed order can trigger an inspection. Recovery is voluntary. The simulation may miss goals when actors cannot find supplies or safe routes. Do not credit a gathering trip as final output.
- FirstLight, FieldBook and CreatorBoardUI display the records. Keep technical IDs in Details and Show evidence. Do not edit old letters to make them agree with new events.

## Build and review

Use REBUILD_313.py with Python 3 and lxml from Game after a source edit. It checks the one-place layout, script correspondence, terrain and Genesis hashes and updates MANIFEST_UNIFIED.json. Release files are checked by CHECK_RELEASE.bat. CHANGES_313.patch records cumulative text changes against the verified HK311 tick-one archive. The regenerated place and checksums are delivered directly. Historical build scripts and test reports retain their original numbers. Never use an older rebuild script on this release.

For independent source inspection, REVIEW_PACKAGE_312.py accepts an archive path and output CSV path. The earlier included gameplay tests are optional developer tools. The launcher does not run them. The static checker STATIC_313.py needs the bundled syntax adapter and a Lua 5.4 shared library. Its compiler loads source without executing game code.
