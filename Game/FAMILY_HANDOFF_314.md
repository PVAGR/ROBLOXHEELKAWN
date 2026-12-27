# HK314 engineering handoff

## Baseline and entry points

The base is GPT_HEELKAWN_313_IMPLEMENTATION.zip, SHA-256 e0996c1f956d9b4d7ae5b9b70fe00de88d04f9bd6d33977cc3cf73d8fdbca211. Use a fresh extraction. The shipped place is HeelKawn_314_CommonGround.rbxlx. START_HEELKAWN.bat calls launch_unified.py and stages a private copy through launch_heelkawn.py. Do not publish a staged place or copy session credentials into source. Only use RESUME_WORLD.bat when you intend to open an existing named slot. Previous build logs, tests and patches are historical.

## What owns what

* Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau owns the scheduler, survival bridge, camera sound messages, travel observations, wildlife callbacks, terrain and saved footpaths. Occupancy still depends on physical evidence.
* Under ServerStorage/HeelKawn, Construction owns local routes, the door guide, automatic doors and the bounded learned walk cache. Route memory is a runtime hint. It must never replace collision checks.
* Conclave owns attendance, turn order, signing and the ballot handoff. ResidentMind selects concrete projects from the current brief, tracks claims and reviews outcomes. Stewardship maps completed work to those claims. The model_bridge.py process uses the existing local Qwen installation for eligible calls. Never accept generated prose as evidence of delivery.
* Township initializes the state and services. VillageLife takes the selected project, obtains a worker where appropriate, checks work at the site and supplies the interface. Council duties yield to survival. A site may have both a local directive and a High Council compact. The compact has first access to eligible workers. At signing, the work and review share a deadline. A withdrawn order receives no fabricated progress.
* Caravans tracks load, direction, segment and fraction in the township state. Supplies leave before departure. The other store pays at its gate. Only a paid return credits the specified partner. The Hall uses its salt porters for dispatch. The paired freight horses follow the road network as a team. They are separate from the pasture animals and the delegates' mounts.
* VillageKin tracks elected keepers, lessons, memorials, estate provenance, press research and transferred designs. Surface children need repeated nearby lessons in a supported trade. The Hall uses its existing Varkesh family and terrace systems. Only an actual estate transfer adds a holder.
* VillageArt supplies local geometry, clothing and working structures. Its decorative trim is separate from the physical envelope. Beasts maintains herd membership, tame owners, juveniles and hound behaviour.
* FirstLight under StarterPlayer/StarterPlayerScripts renders Village life and samples the camera for audio. Soundscape_314.py uses the Windows output device. local_checkpoint.py separates the private sound socket from checkpoint requests. The sound path sends four numeric gains and the private session credential over loopback. No external audio hosting or sound asset upload is required.

## Persistence and limits

The extra world data lives in the existing township, family, animals and path records. The daybook retains up to fourteen days and sixty-four entries per day. The recorded number of omitted earlier lines makes that limit visible. A resumed world reconstructs public works and pack teams and clears short-lived worker reservations and meal attendance. Live meetings, interrupted travel, named save restoration, multiplayer and old save compatibility have not been certified.

The available decisions are authored game actions with eligibility, evidence and resource rules. Which job gets selected depends on the world and the delegates. This release does not train or bundle model weights. The implemented collective structures are the well, mill and road station. There is no arbitrary bridge construction, open-ended invention engine, independent maritime migration, or guaranteed offline advancement. No adjustment to a locally installed Studio plugin can be made from this archive.

## Change and rebuild

The complete sources under Complete_Embedded_Source are authoritative. CHANGES_314.patch is a review diff of changed text against 313. Place XML, WAV files, generated manifests, inventories and logs are shipped directly. No patch application is needed. In an engineering copy, run REBUILD_314.py using Python with lxml to write the canonical place and renew MANIFEST_UNIFIED.json. Run STATIC_314.py with the portable harness dependencies in a developer environment. CHECK_RELEASE.bat only requires the launcher's Python and performs a read-only integrity check. Regenerate the release checksum list after any intentional edit before distribution.
