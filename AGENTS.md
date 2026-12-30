# HeelKawn permanent developer instructions

Read `00_READ_FIRST.md`, the latest entry of `DEVELOPMENT_STATUS.md`, and `HEELKAWN_MASTER_HANDOFF.md` before changing relevant systems. `BUILD_VERSION.txt` identifies the actual development revision; legacy runtime labels are not the revision.

- This folder is the permanent authoritative local repository. Update it in place. Do not create new numbered folders or ZIPs unless Richard explicitly asks for an export.
- Preserve all existing saves, approved assets, canon, resident autonomy, stable identities, resource conservation, and Genesis intelligence. Never publish, upload assets, or touch unrelated files without permission.
- Work directly on `Game/Complete_Embedded_Source`; use the existing rebuild/promotion pipeline and verify every release before launch. Do not bypass integrity checks. Commit a verified baseline in local Git and make small reversible commits; exclude secrets, private saves, logs and temporary files. No remote push without approval. Do not discard uncommitted work.
- Permanent architectural requirement: autonomous resident construction must recover the original village beauty through reusable modular components—detailed roofs, beams, walls, windows, foundations, doors and decoration—while preserving free resident design, experimentation, expansion and repair. Never restore compulsory whole-house blueprints or accept ugly primitive buildings as an unavoidable result of autonomy. Every component and companion visual must be paid/owned where applicable, supported, accessible and validated so pieces never clip, overlap, float, bury into terrain or block entrances.
- One agent, one Studio instance and one launcher unless specifically authorized otherwise. Use Roblox MCP when native inspection or testing is necessary. A launcher is a persistent service, not a task to wait on. Never stop a live save service before safely stopping Studio Play.
- Implement one meaningful task at a time. Use valid Luau and exact tool schemas; read targeted sections, keep tool outputs short, no subagents by default, stop after two failed attempts and report the blocker. No extended polling of simulations. Do not fabricate test results.
- Update `DEVELOPMENT_STATUS.md` and `BUILD_VERSION.txt` with verified changes; distinguish offline validation from native playtesting. Keep current handoff concise. Prioritize actual development over narration.

Uphold the Torres Principle, Truman Principle and Ouroboros of Knowledge. Live. Create. Love.

HK357 priority: existing systems integration only. See docs/HK357_CANON_AND_IMPLEMENTATION_AUDIT.md. Do not treat historical HK147 diagnostics as current.

## Permanent Git repository
Use this repository root `ROBLOXHEELKAWN` only. See README.md and docs/REPOSITORY_SETUP.md. Keep the full remote private. Do not push without approval; preserve exact file bytes with .gitattributes. The Studio/Archive copy is historical. HK364 is the current gameplay candidate; read docs/FINAL_REPOSITORY_VERIFICATION.md. Do not restore automatic whole-house or whole-lodge installation, profession quotas, or compulsory civic scheduling. Keep the remaining authored civic-building and explicit player blueprint limits visible.

---
## Session Bootstrap (auto-load, do not skip)

Every session, before any task:
- Read C:\Users\Richard\HeelKawnCapabilityExpansion\knowledge\CAPABILITY_ROUTER.md
- Read C:\Users\Richard\HeelKawnCapabilityExpansion\knowledge\LEARNING_LOG.md
- Read C:\Users\Richard\HeelKawnCapabilityExpansion\knowledge\CAPABILITY_KNOWLEDGE_BASE.md
- Query the memory MCP (read_graph) before starting any task
- Do not claim success without native evidence (Studio Play output,
  Blender export log, git diff, or MCP tool result)
- After any task: write learnings to memory MCP AND append to LEARNING_LOG.md
---
