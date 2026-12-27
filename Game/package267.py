from pathlib import Path
import hashlib,zipfile,json,sys
from verify_release import verify
P=Path(__file__).resolve().parent;base=Path(sys.argv[1]);out=Path(sys.argv[2]);old='HeelKawn_266_Settlement_Hearths.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
with zipfile.ZipFile(base) as z:
 names={n for n in z.namelist() if not n.endswith('/') and n!=old}
 assert z.testzip() is None
 names.update(['HeelKawn_267_Grounded_Settlements.rbxlx','CHANGES_267.patch','MANIFEST_267.json','BUILD_267_RESULTS.txt','START_HERE_267.md','FAMILY_HANDOFF_267.md','OFFICIAL_CORRESPONDENCE_267.md','VERIFICATION_267.md','NATIVE_267_CHECK.md','TEST_267_INITIAL.txt','TEST_267_RECHECK.txt','TEST_267_NEW.txt','TEST_267_FINAL.txt','TEST_267_REFERENCE.txt','test267.py','build267.py','package267.py','PIPELINE_AUDIT_267.md'])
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
 m=json.loads(z.read('MANIFEST_267.json'));assert all(sha(z.read(n))==h for n,h in m['launch_sha256'].items())
 assert len([n for n in z.namelist() if n.endswith('.rbxlx')])==1
print(f'PASS: {out.name}; {len(names)} entries; {len(checks)} SHA-256 checks; CRC verified; {out.stat().st_size:,} bytes')
