# HK286 engineering guide

The root place is the complete test build. A player only needs Roblox Studio. Keep the HK285 qualification place, the HK275 installation and Genesis desktop data in their original locations. This branch has its own identity and never migrates those saves.

## Reproduce the place

Use a copy of this directory. The packaged source and terrain pages are authoritative. Python 3.10 or later and lxml are needed to rebuild. The examples assume the extracted root is the working directory. Replace the uppercase argument with the path to the supplied HK285 ZIP.

```sh
python3 Engineering/Build/build.py "ORIGINAL_HK285_ZIP"
python3 Engineering/Tests/verify.py
```

The builder requires the exact input digest, verifies the supplied checksums, matches every original script against the base XML, updates the sources and inserts six new scripts plus a server-only data folder. It sets HTTP off and reduces StreamingTargetRadius from 1536 to 768 studs. The minimum stays 256. A canonical XML comparison checks that the remaining world data matches the base. XML parsing and a source diff cannot certify Roblox loading. An edited rebuild needs its own manifest and distribution hashes.

`Source_changes.patch` is a unified diff against HK285's `Complete_Embedded_Source`. It is for source review or reconstruction. The builder already uses the resulting tree in `Source`. Applying it again to this build is unnecessary. The XML service setting changes and stored pages are handled by the builder.

## Test from the extracted root

```sh
python3 Engineering/Tests/verify.py
python3 Engineering/Tests/portable.py
python3 Engineering/Tests/boundaries.py
python3 Engineering/Tests/smoke.py
python3 Engineering/Tests/check_terrain.py
python3 Engineering/Tests/reference.py
python3 Engineering/Tests/inherited.py "ORIGINAL_HK285_ZIP"
```

The first check needs only Python. Run the simulation fixtures on Linux with liblua5.4. Terrain replay also requires libzstd. The inherited runner verifies the original archive before extracting its historical tests into a temporary directory and overlays the game source plus the host mirror. It exercises the original fixtures and selected current code. Treat results about older launchers as historical compatibility checks. The game runs independently of these tools.

To regenerate terrain after changing WorldGeo, use a development copy. Run `python3 Engineering/Build/bake.py`, then `python3 Engineering/Build/make_loader.py`, check the new statistics, run the terrain replay and rebuild. The current loader assumes seed 4401, world size 1200 and a revision 7 to 12 migration. New geography needs a separately reviewed cache schema, probes and statistics. Do not stamp the map as upgraded before all writes succeed.

## Boundaries

The optional model bridge, ledger reference and 161 game-side Genesis reference files under History/HK285 are preserved for comparison. They have no startup role. The 058 desktop application stays separate. The supplied 058 payload index, handoff and release evidence remain under History/Foundation058. History/inputs.json records the per-file digests of the three exact input archives. The preserved HK275 reports document a prior run and the prior graphics incident. Historical instructions and qualification settings apply to the versions named in those documents.

Do not publish this build as a live game. It contains a Studio-only world guard, no live persistence and development tools. Restore the original project from its separate copy if switching back to that line of development.
