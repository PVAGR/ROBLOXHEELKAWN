from pathlib import Path
import hashlib,zipfile,json,sys
from verify_release import verify
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]);out=Path(sys.argv[2]);old='HeelKawn_262_Residential_Continuity.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
with zipfile.ZipFile(base) as z:
 names={n for n in z.namelist() if not n.endswith('/') and n!=old}
 assert z.testzip() is None
 names.update(['HeelKawn_263_Phase_Continuity.rbxlx','CHANGES_263.patch','MANIFEST_263.json','BUILD_263_RESULTS.txt','START_HERE_263.md','FAMILY_HANDOFF_263.md','OFFICIAL_CORRESPONDENCE_263.md','VERIFICATION_263.md','TEST_263_NEW.txt','TEST_263_FINAL.txt','TEST_263_REGRESSION.txt','TEST_263_REFERENCE.txt','test263.py','build263.py','package263.py','Evidence_263/HK262_tick4171_settlement.txt','Evidence_263/HK262_tick4171_infrastructure.txt'])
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
 m=json.loads(z.read('MANIFEST_263.json'));assert all(sha(z.read(n))==h for n,h in m['launch_sha256'].items())
 assert len([n for n in z.namelist() if n.endswith('.rbxlx')])==1
print(f'PASS: {out.name}; {len(names)} entries; {len(checks)} SHA-256 checks; CRC verified; {out.stat().st_size:,} bytes')
