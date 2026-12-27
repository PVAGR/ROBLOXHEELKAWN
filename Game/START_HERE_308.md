# HK308 — Civilizational evolution engineering candidate

Destination: Embodiment development. Not native-qualified. One place and one primary launcher, existing Qwen3.5:9b / 12 GPU layers. Do not publish private staged places. No model download or Windows modification.

## Named worlds (developer qualification)

The primary START_HEELKAWN.bat now asks for an explicit world name. Type `NEW MyWorld` to create a new slot, or `MyWorld` to resume it. Blank cancels. The collection is stored at `%LOCALAPPDATA%\HeelKawn\Worlds` (or the explicit `HEELKAWN_WORLD_ROOT` override). Keep the launcher open through Save & title and Studio Stop. The named slot and its resident ledger remain after launcher exit; resume from the latest confirmed checkpoint. The direct unconfigured place is still a disposable developer preview, not the persistence route.

Command-line operations use the same launcher: `START_HEELKAWN.bat --list`, `--new MyWorld`, `--world MyWorld`, `--backup MyWorld`, `--verify MyWorld` (read-only). Backups require a closed launcher and a committed checkpoint. To restore a backup or import a surviving closed legacy session directory, use `--import "C:\path\to\closed-session" --as Restored --closed-source`. Source must contain My_World/world.sqlite3 and local.key, and optionally Resident_Minds. Stop source Studio and launcher first. No automatic discovery or deletion of old sessions; no import if the old session was already deleted. No overwrite. A backup restored to a new slot is an independent copy, never merged into another world. It is not a multiplayer branch or resource transfer. Keep originals intact. If a database sidecar remains, retain it and resolve recovery before copying. The named collection lock prevents two cooperating launchers. Do not run a legacy launcher simultaneously. A model uncertainty marker in any named slot holds tutor startup; it is not bypassed by selecting another slot.

## Qualification priorities

Run the supplied portable checks and verify actual Studio save, exit, relaunch and Load & observe on authorized development hardware. Verify physical continuity, lineage, inventory and population. No claim of native GPU stability, native Qwen participation or permanent native restoration is made by this candidate. Keep the existing graphics safety behavior. See OFFICIAL_CORRESPONDENCE_308.md, VERIFICATION_308.md, NATIVE_CHECKS_308.md and PROMPT_TO_DEVELOPER_308.txt.
