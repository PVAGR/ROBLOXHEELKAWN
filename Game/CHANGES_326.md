# HeelKawn HK326

This build is ready for creator playtesting. The canonical place keeps its previous filename for launcher compatibility. The HK326 label appears in First Dawn.

## Starting a session

1. If a world is open, use Save & title and wait for the saved message. Stop Play and close the old private place and launcher.
2. Extract the whole package to a new folder. Run START_HEELKAWN.bat from that folder and leave it open.
3. Press Play in the newly opened Studio place. Choose New Game for a separate test world. Existing local saves share the same storage location as HK325. The ZIP contains no personal saves.
4. For another world, stop Play and restart the launcher. A launcher stays connected to its selected slot.

## Changes

- Resident decisions favor options still available across evaluations. Bench work can be reconsidered when clear weather changes to rain or back. Decisions still require a unique current match, an eligible resident, the same body and control, and valid timing. Audit shows the age, reply time, decision wait and result of the latest review.
- The three mainland villages compare the shared store with the next assembly, well or mill stage and a food reserve goal of one portion per resident. Workers already gathering a resource reduce the incentive for others to duplicate their work. The village ledger shows gaps and assignments.
- Keeper answers can include a server-supplied snapshot of recorded quantities at the question tick. Advice is generated and can still be wrong. Automatic investigation reports use their investigation records.
- The client supports both Motor6D and AnimationConstraint riding poses. Mounting hides the duplicate horse label. Trees between the player and camera fade locally. Missing replacements leave the original shapes available. Texture failures use material colors, subject to Roblox reporting the fetch result.
- Checkpoint processing yields during checks of the detached snapshot. The capture, preparation, peak slice and upload timings are available through the HKSave attributes on Workspace. Save format, model selection, GPU configuration and geography version are unchanged.
- The menu explains the single-world launcher. The title shows HK326, Observe explains inventory use, and Workbench matches the tutorial. Restored grid diagnostics count named cells.

## Verification

79 Luau files compiled. The 66 existing focused tests ran with Windows adapters for Lua 5.4, Zstandard and SQLite cleanup. Seven additional tests cover exact choices, weather, supply priorities, keeper records, detached checkpoints, camera geometry and fallback parts. The legacy animal fixture also ran with scalar multiplication added to its vector mock.

Studio Play has not been run for HK326. The remaining checks include pose alignment on your avatar, asset delivery, camera behavior, actual Qwen decision acceptance, frame times, and a new-world save and reload. Compare Audit over several sessions before judging the change in decision quality.
