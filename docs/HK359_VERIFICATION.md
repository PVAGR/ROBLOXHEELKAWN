# HK359 — Grounded social exchange

Baseline: verified HK358 package. Only HeelKawnWorld live script changed. No artwork, geometry, world save, external model or canon changes. Existing identity, physical contact, trust and reciprocal task checks remain in force.

## Corrections and scope
- `Survival.socialTopic`: additional evidence-based topics drawn from a resident's own recent project record (active, blocked, paused or completed) and immediate hunger, energy or warmth. Old and future project records excluded; deterministic tie-breaking; bounded text. Existing topic rotation remains. These are deterministic state-grounded sentences, not unrestricted natural language or private thoughts.
- `Survival.socialRespond`: both participants remember the other's actual statement and associated evidence; the existing factual event retains transcript and evidence, and an invalidated trust check closes the invitation as a failure rather than leaving it unresolved until expiry. Neither speaking nor listening creates obligations, grants resources or transfers a technique.
- `Survival.studyRequestAllowed`: player-initiated lessons honor a matching intent cooldown or witness cooldown; other known teachers are not blocked by an unrelated intent. Existing physical contact and independent teacher consent still required.
- TEST_EVOLUTION_306: original failures caused by missing Guilds module fixture and missing studyTeacher / witness identity fixtures. Loaded the actual Guilds source with narrow engine-value stubs and supplied the previously missing teacher fixture. No gameplay logic changed to force these tests to pass.

## Executed checks
- HK359: 7/7 source-connected tests; HK358 comparison gave six assertion failures and one missing-helper error. The latter is an absent interface, not independent reproduction of the full player interaction.
- HK358 11/11; HK357 10/10; HK356 14/14; world menu 324 7/7; recovery 325 9/9; evolution 306 11/11. Total 69 passing cases across seven suites. Controlled fixtures exercise actual source excerpts; no native physics or scheduler is emulated.
- Entire modified world script parsed after existing Luau-to-Lua 5.4 mechanical syntax adaptation. This is not a native Luau compiler check.
- Rebuild and promotion verified 80 embedded scripts, unchanged non-script XML structure, 229 terrain page digests and 896 runtime file hashes. Actual launcher --check passed. All 65 art files byte-identical against HK358.

## Pending native checks
Play through the existing launcher, observe real invitation/response and project-related conversation, inspect recorded participant history and Chronicle, verify no speech during an invalidated offer, and test a refused player lesson before and after its cooldown. Restore a disposable copy of a saved world and inspect the retained transcript. Compare equal-length native runs for behavior, not counter inflation. No evidence yet that dialogue frequency, learning rate, frame rate, or save reliability have improved in native Studio. Conversation reports are not yet connected to a new autonomous aid decision. Qwen recovery, full historical retention, family lifecycle and performance remain open.
