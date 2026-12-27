"""Read every file of a HeelKawn archive, inventory content and validate the active place."""
from pathlib import Path
import json,xml.etree.ElementTree as E,zipfile,hashlib,sys,ast,collections,csv,re
def inspect(path,dest):
 with zipfile.ZipFile(path) as z,open(dest,'w',encoding='utf8',newline='') as f:
  keys=z.namelist()
  assert len(set(k.casefold() for k in keys))==len(keys) and z.testzip() is None
  place,=[k for k in keys if k.endswith('.rbxlx')]
  manifest=json.loads(z.read('Game/MANIFEST_UNIFIED.json'))
  active={k if k=='START_HEELKAWN.bat' else 'Game/'+k:v for k,v in manifest['launch_sha256'].items()}
  out=csv.writer(f);out.writerow(['path','area','bytes','sha256','lines','inspection','signals'])
  tally=collections.Counter();flags=[];hashes={}
  for k in keys:
   assert not k.startswith('/') and '..' not in Path(k).parts and '\\' not in k
   b=z.read(k);digest=hashlib.sha256(b).hexdigest()
   if k in active:assert active[k]==digest,k
   ext=Path(k).suffix
   area='embedded' if k.startswith('Game/Complete_Embedded_Source/') else 'place' if k==place else 'vendor' if '/vendor/' in k else 'terrain' if '/WideTerrain/' in k else 'manifest-listed' if k in active else 'support / history'
   results=[];s=''
   try:
    if ext=='.webp': assert b[:4]==b'RIFF' and b[8:12]==b'WEBP';test='WebP header'
    elif ext=='.wav':
     import io,wave
     with wave.open(io.BytesIO(b)) as w:
      assert (w.getnchannels(),w.getframerate(),w.getsampwidth())==(1,24000,2)
      assert len(w.readframes(w.getnframes()))==2*w.getnframes()
     test='PCM payload read'
    elif k==place:
     obj=E.fromstring(b)
     code=[n.text or '' for n in obj.iter('ProtectedString') if n.get('name')=='Source']
     assert sorted(hashlib.sha256(c.encode()).hexdigest() for c in code)==sorted(manifest['source_sha256'].values())
     test='XML parsed, script hashes checked'
    else:
     s=b.decode('utf-8-sig');test='text, content scan'
     if ext in ('.py','.pyi'):ast.parse(s);test='Python parse'
     elif ext in ('.json','.jsonl'):
      for v in s.splitlines() if ext=='.jsonl' else [s]:json.loads(v)
      test='JSON parse'
     elif ext in ('.lua','.luau'):
      test='Lua content scan'
      for word in ('horse','steed','hkMounted','courier','publicWorks','m.turns','councilDuty','203785492','No suitable furniture site','TODO','FIXME','MaxDistance','PivotTo(','HK304','HK305','T.state.horses','HK315','keeperProof','Amarith','Kharad','watcherPriority','ReviewID'):
       if word in s:results.append(word+'='+str(s.count(word)))
     if '\x00' in s:results.append('NUL')
     if '203785492' in s:results.append('asset')
   except Exception as ex:
    test=type(ex).__name__+' '+str(ex)[:120];flags.append((k,test))
   if digest in hashes:results.append('same as '+hashes[digest])
   else:hashes[digest]=k
   out.writerow([k,area,len(b),digest,b.count(b'\n'),test,', '.join(results)]);tally[area]+=1
  assert set(active)<=set(keys)
  print(len(keys),'files read, verified archive CRCs,',len(active),'launch hashes,',len(code),'script hashes',tally)
  print('Parser exceptions',len(flags),flags[:10])
  assert not flags,flags[:3]
if __name__=='__main__':inspect(sys.argv[1],sys.argv[2])
