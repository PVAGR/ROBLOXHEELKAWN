"""Read-only local integrity check for immutable release files; no model or world writes."""
import hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parent

def verify(root=ROOT,manifest='MANIFEST_UNIFIED.json'):
    root=Path(root);manifest=json.loads((root/manifest).read_text(encoding='utf-8'))
    failures=[]
    for name,expected in manifest['launch_sha256'].items():
        path=root/name
        if name=='START_HEELKAWN.bat' and not path.exists() and root.name=='Game':
            path=root.parent/name
        try:
            h=hashlib.sha256(path.read_bytes()).hexdigest()
        except OSError as exc:
            failures.append(f'{name}: {exc}');continue
        if h!=expected:failures.append(f'{name}: content differs from release')
    if failures:raise RuntimeError('Release integrity check failed: '+ '; '.join(failures[:5]))
    return len(manifest['launch_sha256'])

if __name__=='__main__':print(f'Integrity verified: {verify()} immutable files')
