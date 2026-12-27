from pathlib import Path
import hashlib,zipfile,json,sys
from verify_release import verify
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]);out=Path(sys.argv[2]);old='HeelKawn_260_Transfer_Evidence.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
with zipfile.ZipFile(base) as z:
 names={n for n in z.namelist() if not n.endswith('/') and n!=old}
 assert z.testzip() is None
 names.update(['HeelKawn_262_Residential_Continuity.rbxlx','CHANGES_262.patch','MANIFEST_262.json','BUILD_262_RESULTS.txt','START_HERE_262.md','FAMILY_HANDOFF_262.md','OFFICIAL_CORRESPONDENCE_262.md','VERIFICATION_262.md','TEST_262_NEW.txt','TEST_262_FINAL.txt','TEST_262_DURABLE.txt','TEST_262_LEDGER.txt','test262.py','upgrade262.py','build262.py','package262.py'])
 assert verify(P)==230
 names.add('SHA256SUMS.txt')
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names-{'SHA256SUMS.txt'})))
 with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None and set(z.namelist())==names
 checks=z.read('SHA256SUMS.txt').decode().splitlines()
 for row in checks:
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_262.json'));assert all(sha(z.read(n))==h for n,h in m['launch_sha256'].items())
 assert len([n for n in z.namelist() if n.endswith('.rbxlx')])==1
print(f'PASS: {out.name}; {len(names)} entries; {len(checks)} SHA-256 checks; CRC verified; {out.stat().st_size:,} bytes')
