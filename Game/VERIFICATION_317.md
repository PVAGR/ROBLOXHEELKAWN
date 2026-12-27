# HK317 verification

- TEST_AMARITH_317.py: 5/5 focused checks, including actual Lua-adapted palette, focus bounds, mock voxel repaint preserving occupancy and altered columns, idempotence and integration ordering. Initial mock omitted Color3; corrected and reran. Not native Roblox.
- AUDIT_AMARITH_317.py: decompressed all 229 original pages, verified hashes and all selected page indices. 513,310 land columns; 502,004 would change material under the runtime policy. Projection assumes matching original caps; actual migration may skip mismatches.
- TEST_QWEN_316.py: 10/10 inherited focused tests, mocked model metadata and local WebSocket. No actual Qwen generation.
- Portable Lua syntax adapter: 77/77 parsed. Native Studio not available.
- Rebuild and release integrity: see Results_317/Rebuild.log and Static.log.
- Native graphics, actual terrain repaint, waterfalls, forest appearance, frame performance and restored world gameplay remain unverified. No full historical regression sweep.
