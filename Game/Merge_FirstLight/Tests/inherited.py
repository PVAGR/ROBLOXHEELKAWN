"""Run selected historical regressions with this build's sources over the known HK285 fixture."""
from pathlib import Path
import hashlib,zipfile,sys,shutil,subprocess,tempfile
E=Path(__file__).resolve().parents[1]
def main(archive):
 if hashlib.sha256(archive.read_bytes()).hexdigest()!='f8bbc4b14cef337e5b98e319c23afbe0a78f4f6112406632fbcdc3589badef09':raise ValueError('Expected the original HK285 archive')
 with tempfile.TemporaryDirectory() as td:
  d=Path(td)
  with zipfile.ZipFile(archive) as z: z.extractall(d)
  shutil.copytree(E/'Source',d/'Complete_Embedded_Source',dirs_exist_ok=True)
  shutil.copy(E/'Source/ServerScriptService/HeelKawnWorld.luau',d/'host_candidate')
  success=True
  for args in [['RUN_280_REGRESSIONS.py'],['-m','unittest','test281','test282','test283','test284','test285']]:
   print('Historical fixture + HK286 staged sources |', ' '.join(args),flush=True)
   result=subprocess.run([sys.executable,*args],cwd=d)
   if result.returncode:success=False
  return int(not success)
if __name__=='__main__':sys.exit(main(Path(sys.argv[1])))
