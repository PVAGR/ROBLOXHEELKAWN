from pathlib import Path
import hashlib,zipfile,json,sys
from verify_release import verify
P=Path(__file__).resolve().parent;base=Path(sys.argv[1]);out=Path(sys.argv[2]);old='HeelKawn_268_Local_Hearths.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
with zipfile.ZipFile(base) as z:
 names={n for n in z.namelist() if not n.endswith('/') and n!=old};assert z.testzip() is None
 names.update(['DO_NOT_OPEN_HK269_STABILITY_DIAGNOSTIC.rbxlx','CHANGES_269.patch','MANIFEST_269.json','BUILD_269_RESULTS.txt','START_HERE_269.md','FAMILY_HANDOFF_269.md','OFFICIAL_CORRESPONDENCE_269.md','VERIFICATION_269.md','NATIVE_269_CHECK.md','TEST_269_NEW.txt','TEST_269_INHERITED.txt','TEST_269_REFERENCE.txt','test269.py','build269.py','upgrade269.py','package269.py','COLLECT_CRASH_EVIDENCE.py','COLLECT_CRASH_EVIDENCE.bat'])
 print('Verified launch files:',verify(P));names.add('SHA256SUMS.txt')
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names-{'SHA256SUMS.txt'})))
 with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None and set(z.namelist())==names
 checks=z.read('SHA256SUMS.txt').decode().splitlines()
 for row in checks:
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_269.json'));assert all(sha(z.read(n))==h for n,h in m['launch_sha256'].items());assert len([n for n in z.namelist() if n.endswith('.rbxlx')])==1
print(f'PASS: {out.name}; {len(names)} entries; {len(checks)} SHA-256 checks; CRC verified; {out.stat().st_size:,} bytes')
