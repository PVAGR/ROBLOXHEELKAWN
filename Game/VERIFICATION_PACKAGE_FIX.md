# HK323 packaging correction

The original ZIP contained a root START_HEELKAWN.bat, but the user's extracted folder did not show it. The reported 3.99 MB folder is much smaller than the complete 89.5 MiB extraction. The precise cause on Windows is not established.

The new archive places the root launcher first, includes an identical launcher inside Game, uses DOS-compatible ZIP attributes and Windows CRLF batch text, and provides a short root guide. Both launchers locate the same Game directory. The launcher checks for the world and manifest and reports missing Python or failed startup. No gameplay source, world geometry, Qwen settings or save data changed.

Verification from a fresh extraction:
- 841 immutable release hashes verified.
- launch_unified.py --check and --list exited successfully.
- TEST_LAUNCH_319.py passed with simulated model readiness, actual local HTTP/WebSocket services and a retained checkpoint.
- TEST_INTEGRATION_323.py passed all 10 tests.
- An unrelated environment startup warning appeared; the commands completed successfully.
- Windows batch execution, Roblox Studio, actual Qwen generation and native gameplay remain unverified in this environment.
