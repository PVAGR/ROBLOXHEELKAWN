# Salt Roads verification

These are portable tests in a Linux workspace. The server and client tests use Lua 5.4 with syntax adaptation and simulated Roblox services. The terrain probes use the seed's height function. The persistence tests use real SQLite and loopback WebSockets. Qwen replies are deterministic fixtures passed through the production prompt, parser and receipt components. No native Windows, Studio graphics, multiplayer or live Ollama session was available. The model's actual choices, device performance and collision behavior still need observation in Studio.

## Results

- Results_295/Hall.txt covers all four scheduled residents. The test chooses a Lapis Ford raid, two trades with different towns and work at the seam. It checks separate SQLite histories, exact action entry, outcomes, inventory changes and delivery to the underground board. It rejects a duplicate action and mismatched letter. The Hall monitor can pass separately from the surface checks.
- Reports.txt reproduces three, five and six wood against a five-wood floor. It checks site coordinates, supply detours for beds and benches, refusal to grant free timber, filtering of old shortage descriptions and a closer supported segment when the route search hits its limit. It checks all 48 new resource locations and rock above the lower paths. The report text remains the resident's own interpretation. The tests cannot guarantee every building can be placed or every path traversed.
- Return2.txt covers the F8 selector, tracking, fourth board, surface commerce, lower cave pose and a simulated return journey carried over a real checkpoint. Generation 11 was reopened at tick 649. An ordinary exit committed generation 12 and a third process restored it. The test inserts known cargo and an opinion to isolate persistence. Hall.txt exercises independent action execution. Return.txt covers an earlier market-level restart.
- Upgrade.txt covers an HK294 fixture, preserving the original database during import and a second read after migration. It compares account progress, board history, supplies, membership and construction. It does not cover every possible prior world.
- Bridge.txt records 98 tests across launch checks, receipt handling, material costs, reasoning and regression cases. Other logs cover local key checks, prior-version discovery, council outcomes, river paths, the verifier and source parsing. Historical numbered materials describe the versions they accompanied.

## Native test

Use READ_ME.txt. On F7 visit each store and open its board. Stand near the counter and make two berry gifts. On F8 track each resident and inspect a recent letter alongside its recorded evidence. Look for an actual entry receipt and delivered message per resident in the monitor. Check a saved shipment before and after restarting while it is in transit. Confirm arrival changes the pantry only once. Compare live stock to the most recent report tick. If the bridge is silent, preserve the launcher output, the first Studio error and the last saved generation.

## Engineering reproduction

Use a disposable extraction. In Game, with Python 3 and liblua5.4 installed, run the following commands. Rebuilding XML also needs lxml.

    python launch_unified.py --check
    python TEST_LOCAL_295.py
    python TEST_HALL_295.py
    python TEST_REPORTS_295.py
    python TEST_RETURN_295.py
    python TEST_COUNCIL_293.py
    python TEST_REACHES_293.py
    python TEST_VERIFY_294.py
    python TEST_RECEIPTS_294.py
    python Merge_FirstLight/Tests/portable.py
    python -m unittest -v test_unified test252 test254.Bridge test255.Bridge test257j.Bridge test276.Material test280.Reasoning test285 test286 test287 test288 test289

For the migration test, generate an HK294 test fixture using its original TEST_RETURN_294.py against a temporary folder, then provide the fixture folder to TEST_UPGRADE_295.py. Keep test automation away from private saves.
