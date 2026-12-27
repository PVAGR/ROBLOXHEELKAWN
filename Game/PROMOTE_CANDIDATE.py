"""Promote a verified candidate to the active release. Atomic, backed up, reversible. Requires lxml-free stdlib only.

Usage: py -3 -B PROMOTE_CANDIDATE.py
Preconditions: MANIFEST_CANDIDATE.json exists and verify_release.verify(manifest='MANIFEST_CANDIDATE.json') passes.
Effect: canonical place  <- candidate place ; MANIFEST_UNIFIED.json <- MANIFEST_CANDIDATE.json ; candidate removed.
         previous release copied to .release_backup/<timestamp>/ first. Launcher --check must pass after, else rollback.
"""
import hashlib, json, shutil, sys, time
from pathlib import Path
import verify_release

base=Path(__file__).resolve().parent
cand_manifest=base/'MANIFEST_CANDIDATE.json'
if not cand_manifest.is_file():
    sys.exit('No candidate manifest. Run REBUILD_CURRENT.py first.')
meta=json.loads(cand_manifest.read_text(encoding='utf8'))
cand_place=base/meta['candidate_place']
canonical=base/meta['canonical_place']
unified=base/'MANIFEST_UNIFIED.json'
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()

assert cand_place.is_file(),'candidate place missing: '+str(cand_place)
assert sha(cand_place)==meta['candidate_sha256'],'candidate place hash != manifest'
n=verify_release.verify(manifest='MANIFEST_CANDIDATE.json')
print('Candidate verified:',n,'files')

backup=base/'.release_backup'/time.strftime('%Y%m%d-%H%M%S')
backup.mkdir(parents=True)
for f in (unified,canonical):
    if f.is_file():shutil.copy2(f,backup/f.name)
print('Backup:',backup)

# Atomic-ish swap: write manifest last so a crash leaves the old manifest + old place consistent.
tmp=canonical.with_suffix('.promoting')
shutil.copy2(cand_place,tmp);tmp.replace(canonical)
tmp_m=unified.with_suffix('.promoting')
promoted=dict(meta);promoted.pop('candidate_place',None)
promoted['launch_sha256']={k:v for k,v in promoted['launch_sha256'].items() if k!=cand_place.name}
promoted['candidate_sha256']=sha(canonical)
# The canonical place now holds the candidate bytes; its launch entry must reflect that, not the pre-promotion file.
promoted['launch_sha256'][canonical.name]=promoted['candidate_sha256']
tmp_m.write_text(json.dumps(promoted,indent=2),encoding='utf8');tmp_m.replace(unified)

try:
    k=verify_release.verify()
    print('Release integrity verified:',k,'files')
except Exception as e:
    print('PROMOTION FAILED integrity check, rolling back:',e)
    # Restore both the manifest and the place; source files on disk are the developer's working tree and are not touched.
    shutil.copy2(backup/unified.name,unified)
    if (backup/canonical.name).is_file():shutil.copy2(backup/canonical.name,canonical)
    print('Rolled back manifest and place. NOTE: source edits remain on disk and will fail --check until rebuilt+promoted.')
    sys.exit(1)

cand_place.unlink();cand_manifest.unlink()
print('Promoted',canonical.name,'from candidate. Backup retained at',backup)
