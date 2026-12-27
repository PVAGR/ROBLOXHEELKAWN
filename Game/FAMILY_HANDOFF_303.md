# HK303 First Dawn

This is a launch change based on HK302. The root batch file takes no migration arguments. launch_unified.py allocates an empty temporary directory per process. launch_heelkawn.py points the Studio template and Qwen bridge at that same session. The shared model identity pin, live bridge collision check and in-flight job protection remain active. There is no startup path to the previous import menu. Earlier release tools are included for reference only.

Snapshots and per-resident SQLite records support this running session only. A normal exit attempts to remove its own temporary folder unless an inference marker remains. A force-close or file lock can leave temporary files. Later launches never search them. Previous installations are left alone. The temporary directory is private and must not be published.

Use REBUILD_303.py to synchronize the full embedded source, template and manifest after development changes. CHANGES_303.patch is the text delta against 302. The root launcher is the only supported game entry point for this release.
