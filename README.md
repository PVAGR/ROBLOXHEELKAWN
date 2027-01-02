# HeelKawn — All Existence

[Development checklist and next increment](docs/ROADMAP.md)

[The Art of Living - five priorities, first playable village and session handoff](docs/ART_OF_LIVING.md)

**Permanent Roblox development repository | HeelKawn Build 0.45 | Richard Torres**

This repository is private development material, not a published Roblox experience or an open-source license. The goal is a persistent living universe driven by independent inhabitants, physical consequences, knowledge and history. They are all Truman.

## Start here

- **Recommended daily play:** double-click `HEELKAWN_LIVE.bat` on the Desktop. It points to the one permanent checkout, refuses to overwrite local work, runs `git pull --ff-only origin main`, verifies the release, and starts the existing launcher. It does not create a new folder or ZIP. Always keep `HEELKAWN_LIVE.bat` -> `UPDATE_AND_START_HEELKAWN.bat` -> `START_HEELKAWN.bat` connected, verified, and ready to test at any time.
- **From the repository:** run `UPDATE_AND_START_HEELKAWN.bat` once per play session. Keep the launcher open, then press Play in the Studio window it opens. Existing saves remain outside this repository.
- **Manual start without updating:** run `START_HEELKAWN.bat` when you intentionally want the currently checked-out commit only.
- **Git:** run `SETUP_REPOSITORY.bat` once for an initial checkout.
- **Develop:** use this same root for every update. Read `AGENTS.md`, `00_READ_FIRST.md`, `BUILD_VERSION.txt` and `DEVELOPMENT_STATUS.md`. Do not clone/copy a different working folder each revision.

### Keeping one installation current

The Desktop `HEELKAWN_LIVE.bat` is the permanent entrypoint. It updates the same folder before every start. A ZIP is only a snapshot and never updates itself. Do not extract future ZIPs over this checkout. If the updater reports local changes, preserve or commit them before pulling; it will not overwrite them.

## Authoritative layout

| Path | Purpose |
|---|---|
| `Game/HeelKawn_315_BeyondTheVeil.rbxlx` | Current canonical place. Legacy filename is intentional. |
| `Game/Complete_Embedded_Source/` | Editable Luau source mirror (80 scripts). |
| `Game/Genesis_Source/` | Resident intelligence source. |
| `Game/MANIFEST_UNIFIED.json` | Byte-level runtime integrity authority. |
| `Game/WideTerrain/` | Existing terrain data. |
| `Art/` | Editable Blender masters, exports, review records and original art briefs. |
| `docs/Creator_Notes/` | Creative history and original project manuscripts. |
| `Studio/Archive/` | Historical place only; never launch it as current. |
| `docs/FINAL_REPOSITORY_VERIFICATION.md` | Latest gameplay candidate evidence and limitations. |
| `docs/REPOSITORY_SETUP.md` | Local Git setup, backups, and safe update procedure. |

Current gameplay candidate is HK364, with internal compatibility correspondence 347. Autonomous housing and ordinary furnishings now use modular planning and paid local work. Autonomous workshops also use modular planning and paid local work. Explicit player blueprints and legacy saved structures remain. Native Roblox Studio acceptance remains outstanding. The source includes earlier prototypes and historical tests; their existence is not proof of active functionality.

**Live. Create. Love.**
