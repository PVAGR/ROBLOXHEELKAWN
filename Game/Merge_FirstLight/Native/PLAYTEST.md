# Studio verification

Use a new local copy and one player in Studio Play. Keep the default clock at 1x and the model bridge off. No external setup or existing saves are needed. The following are proposed checks. They have not been run in Studio here.

## Entry and play

1. Wait for the island progress, landscape, population and player stages. Confirm the avatar is controllable, the camera follows it, the loading screen disappears and only one navigation bar remains. Check that chat and the Studio top bar leave the guide usable.
2. Walk eight studs. Aim at a trunk and press E. Check that the inventory, the actual resource and the marker agree. Stand near the stockpile. Shift plus E should move exactly one wood, leaving berries and stone unchanged. The same attempt outside reach should fail.
3. Mine twice by hand. Open Craft and select Stone tool. Watch the progress, wait for the final result and check balances. A blocked or unsuccessful experiment should retain materials. One successful stone tool uses two stones.
4. Use two wood for a step block. Select it in Inventory, press X and aim at level ground. Verify preview rotation, rejection on invalid ground, one accepted placement and consumption of one kit. Check that repeat clicks cannot create free pieces.
5. Check H, N, B, C, I, K, M, O and X at ordinary and smaller window sizes. Follow a living resident using N. Switch to F, observe independent tasks and return with F. Direct mode should hide private decision details. A dead, depleted or distant target should stop giving a live position.
6. Let ordinary choices run. Record ground contact, blocked approaches and physical changes. Look for autonomous resource trips, a paid workshop, real labor and a later paid bench use. A choice, approach, finished building and verified use are separate events. Never force the outcome for a screenshot.

## Optional inspection

Paste the contents of Server_check.luau in Studio's Command Bar in the server view during Play. Use Client_check.luau in the client view. They only read state and print diagnostic summaries. The server check compares samples 16 seconds apart. The completed-tick attribute updates at tick 1 and every 25 ticks. Slow, paused or stalled worlds require inspection of the scheduler and Output. No player names are included.

## Performance and release limits

Record device, resolution, graphics level, first controllable frame, simulation timing and resource pressure. Watch for missing assets, blocked input, lost terrain, advancing clock without movement and any red errors. The ancestry of this branch includes a graphics-device hang. Stop on instability and avoid repeating it deliberately. No model workloads, operating-system changes or data-store permissions are required. Native graphics, realistic movement, audio, persistent saves, networked multiplayer and long-run settlement outcomes remain separate qualifications.
