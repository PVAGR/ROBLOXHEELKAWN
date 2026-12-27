"""Reapply only the source diff to the pinned input. Requires GNU patch."""
import subprocess,tempfile,sys,zipfile,hashlib
from pathlib import Path
E=Path(__file__).resolve().parents[1]
base=Path(sys.argv[1])
assert hashlib.sha256(base.read_bytes()).hexdigest()=='f8bbc4b14cef337e5b98e319c23afbe0a78f4f6112406632fbcdc3589badef09'
with tempfile.TemporaryDirectory() as d:
 with zipfile.ZipFile(base) as z:
  for k in z.namelist():
   if k.startswith('Complete_Embedded_Source/'):z.extract(k,d)
 subprocess.run(['patch','--batch','--fuzz=0','-p1','-i',str(E/'Source_changes.patch')],cwd=d,check=True)
 def read(folder):return {p.relative_to(folder):p.read_bytes() for p in folder.rglob('*.luau')}
 out=read(Path(d)/'Complete_Embedded_Source')
 assert len(out)==52 and out==read(E/'Source')
 print('PASS',len(out),'of 52 scripts reproduced exactly from HK285 by patch')
