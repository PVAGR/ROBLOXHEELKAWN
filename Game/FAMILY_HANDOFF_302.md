# HK302 family handoff

Base HK301 ZIP SHA-256 a141b2c020469a8f3a5fa498e338a2271f378256adf6c4ad32318419b6d0d0aa. Apply no manual patches. Use the root launcher and the contained Game directory together. CHANGES_302.patch records the text delta. Use REBUILD_302.py to synchronize the manifest after a development edit.

The normal adoption logic lives in first_run_301.py. It probes fixed paths beside the extraction. Manual choices stay visible in the console. Dragging the previous folder onto the launcher takes the direct route through launch_unified.py and launch_heelkawn.py. The copy uses the existing staging checks in hearth.py. The HK301 model pin is rechecked after adoption. Keep the resident ledgers and old source intact. See FAMILY_HANDOFF_301.md for the game implementation.
