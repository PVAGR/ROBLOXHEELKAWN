"""Package the current verified release as a downloadable ZIP. Excludes developer working artifacts
(.release_backup, logs, __pycache__, candidate files, .xkcode) so the archive matches the shipped
layout. Verifies every manifest-hashed file inside the ZIP before reporting success.
Usage: py -3 -B PACKAGE_RELEASE.py [output_name]
"""
import hashlib, json, sys, zipfile
from pathlib import Path
import verify_release

game=Path(__file__).resolve().parent
root=game.parent  # permanent repository root
# Integrity first: never package an unverified release.
n=verify_release.verify(); print('Release integrity verified:',n,'files')
manifest=json.loads((game/'MANIFEST_UNIFIED.json').read_text(encoding='utf8'))
build=manifest.get('development_revision', 'HK'+str(manifest['correspondence']))

EXCLUDE_DIRS={'.release_backup','__pycache__','.xkcode','.git','.xkiro','.kiro','.vscode','.idea','Worlds','.Removed','Backups','Resident_Minds'}
EXCLUDE_SUFFIX=('.log','.pyc','.tmp','.building','.promoting','.lock','.zip','.pem','.key','.pfx','.p12','.db','.sqlite','.sqlite3','.db-wal','.db-shm','.blend1','.blend2')
EXCLUDE_NAMES={'MANIFEST_CANDIDATE.json','STARTUP_ERROR.txt'}
def excluded(p:Path)->bool:
    if any(part in EXCLUDE_DIRS for part in p.parts): return True
    if p.name in EXCLUDE_NAMES or p.name == '.env' or p.name.startswith('.env.'): return True
    if p.suffix in EXCLUDE_SUFFIX: return True
    if p.name.endswith(('_CANDIDATE.rbxlx','_PRIVATE.rbxlx')): return True
    return False

out=root.parent/(sys.argv[1] if len(sys.argv)>1 else f'HEELKAWN_{build}_COMPLETE.zip')
files=[p for p in root.rglob('*') if p.is_file() and not excluded(p)]
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    for p in sorted(files):
        z.write(p, Path(root.name)/p.relative_to(root))
# Verify: every file the manifest hashes must be byte-identical inside the archive.
# Manifest keys are Game-relative; START_HEELKAWN.bat lives at the package root.
failures=[]
with zipfile.ZipFile(out) as z:
    names=set(z.namelist())
    for rel,expected in manifest['launch_sha256'].items():
        arc=f'{root.name}/{rel}' if rel=='START_HEELKAWN.bat' else f'{root.name}/Game/{rel}'
        if arc not in names: failures.append(f'missing {rel}'); continue
        if hashlib.sha256(z.read(arc)).hexdigest()!=expected: failures.append(f'hash {rel}')
if failures: sys.exit('PACKAGE VERIFY FAILED: '+'; '.join(failures[:5]))
print(f'PACKAGED {out.name}  {len(files)} files  {out.stat().st_size/1048576:.1f} MB  ->  {out}')
