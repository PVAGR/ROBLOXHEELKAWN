from pathlib import Path
import hashlib,zipfile,json,sys
from verify_release import verify
P=Path(__file__).resolve().parent;base=Path(sys.argv[1]);out=Path(sys.argv[2]);old='DO_NOT_OPEN_HK269_STABILITY_DIAGNOSTIC.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
with zipfile.ZipFile(base) as z:
 names={n for n in z.namelist() if not n.endswith('/') and n!=old}
 assert z.testzip() is None
 names.update(['HeelKawn_272_Controlled_Recovery.rbxlx','CHANGES_272.patch','MANIFEST_272.json','BUILD_272_RESULTS.txt','START_HERE_272.md','FAMILY_HANDOFF_272.md','OFFICIAL_CORRESPONDENCE_272.md','VERIFICATION_272.md','NATIVE_272_CHECK.md','TEST_272_RESULTS.txt','TEST_272_GAMEPLAY_REGRESSION.txt','test272.py','build272.py','upgrade272.py','package272.py','controlled_launch.py'])
 print('Verified launch files:',verify(P));names.add('SHA256SUMS.txt')
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names-{'SHA256SUMS.txt'})))
 with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None and set(z.namelist())==names
 checks=z.read('SHA256SUMS.txt').decode().splitlines()
 for row in checks:
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_272.json'));assert all(sha(z.read(n))==h for n,h in m['launch_sha256'].items());assert len([n for n in z.namelist() if n.endswith('.rbxlx')])==1
 print(f'PASS: {out.name}; {len(names)} entries; {len(checks)} SHA-256 checks; CRC verified; {out.stat().st_size:,} bytes')
