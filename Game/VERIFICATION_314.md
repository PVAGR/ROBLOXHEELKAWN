# Verification record for HK314

## Checks completed here

* The rebuild read back the place XML and matched all 70 embedded scripts to the source tree. Its non-source XML comparison protects the existing place around the script changes. The rebuild checked 229 terrain pages and 161 preserved Genesis source hashes.
* A compile-only pass used the existing portability adapter and Lua parser on all 70 scripts and three optional Studio probes. The harness ran with execution disabled. This is a preliminary syntax check. Native Luau compilation and Roblox API semantics can differ.
* Python source parsing, the single canonical place check, the four bundled mono 24 kHz 16-bit WAV headers, and the targeted asset URL check passed. The numeric asset identifier remains in a diagnostic matcher. No resource request for rbxassetid://203785492 was found in the shipped place.
* Source checks matched eight project actions to their work category and connected four daybook commands on both sides. They also checked the partner, beneficiary, deadline, withdrawal and model agenda wiring. These are static checks.
* The launcher's read-only check verified 792 release files. Results_314 contains the rebuild, static and launcher logs. MANIFEST_UNIFIED.json contains the canonical place and source hashes. SHA256SUMS_314.txt covers the delivered members except the checksum list itself and uses paths relative to the extraction root.

## Archive checks

The packaging check reads the saved ZIP, checks for duplicate names and unsafe paths, reads the member CRCs, verifies checksums and launch hashes, extracts to a temporary folder, and compares the result byte for byte. REVIEW_PACKAGE_314.py can inventory a ZIP again using a path to the archive and a new output CSV path. It reads all members, including the uncompressed PCM payloads. It does not open a world.

## Native status

No simulation, playtest, live model inference, Windows audio playback or checkpoint round trip was run for HK314. There are no measured improvements in door success, frame time or meeting results to report yet. Native behaviour, visuals, timing, sound, Qwen attribution and saving need the checks in NATIVE_CHECKS_314.md. A green integrity check says the files match this release. Older test records do not establish results for HK314.

The exact Studio warning also appears in the Rojo issue tracker at https://github.com/rojo-rbx/rojo/issues/1342. That upstream fix shipped with Rojo 7.8.0. The user's local plugin version and the source of their particular Studio message could not be inspected here.
