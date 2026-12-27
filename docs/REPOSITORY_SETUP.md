# Permanent repository workflow

Remote: https://github.com/PVAGR/ROBLOXHEELKAWN.git

The creator's screenshot shows the remote is public and empty. Change visibility to Private in GitHub Settings before pushing. This full repository includes unpublished manuscripts, development discussions, artwork and game logic. No license grant is implied. No remote operation was performed in this consolidation.

1. Extract the single `ROBLOXHEELKAWN` folder once to a permanent local location. Keep previous folders and ZIPs as backups until native gameplay is verified. A location outside cloud-sync folders is preferable, but not required. Close existing Studio Play safely and its launcher before starting a different copy.
2. Double-click `SETUP_REPOSITORY.bat`. Git for Windows and Python 3.10+ must already be installed. If Git identity is missing, the script asks you to set it in Git or GitHub Desktop; it does not fabricate an author. The script never stages changes in an existing committed repository, never overwrites a different remote, and never pushes.
3. Once the repository is private and you have reviewed the staged/committed files, you may push from that folder with `git push -u origin main` (Git may prompt you to sign in). The empty remote shown in the screenshot is the expected initial state; if it is no longer empty, reconcile without force-pushing. GitHub Desktop can also add this existing local repository.
4. Future developers open this same root. Run `git status` first; never discard the creator's uncommitted changes. Edit the active source, verify candidate, promote through the existing pipeline, check the launcher, then make small local commits. Push only with creator approval. Do not commit secrets, world saves, generated private places or local session files. Never add `.git` to an export ZIP.

## Exact bytes matter

`.gitattributes` disables line-ending conversion for all files because the launcher hashes their exact bytes. Do not run mass formatters or renormalize line endings. The canonical place is generated from the active mirror, not the old Studio archive. `Game/PACKAGE_RELEASE.py` is for requested exports only, not normal updates.

## Verification and remaining work

`START_HEELKAWN.bat --check` verifies the immutable release without starting a world. Native tests require Windows Roblox Studio. Existing worlds are launcher-managed outside the repository; Git is not their backup. Use the world picker backup/recovery functionality separately. No model installation or existing world saves are in this repository.
