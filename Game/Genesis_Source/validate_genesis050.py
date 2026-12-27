"""Optional isolated Black Box run. Does not read personal memory."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from release_status import status050
from verify_black_box import verify
ROOT=Path(__file__).resolve().parent

def run(model,dest,backend=LocalModel):
    r={'format':'heelkawn-native-validation-050','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','creator_acceptance':'pending','checks':[],'trial':None}
    def check(name,ok):r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL'});print(r['checks'][-1]['status']+': '+name,flush=True)
    try:
        s=status050();check('Historical archive and proposal bytes',s['archive_integrity'] and s['black_box_correspondence']['verified_bytes'])
        check('Model available',model in backend.models())
        if model not in backend.models():raise ValueError('Local model not available')
        with tempfile.TemporaryDirectory(prefix='heelkawn-050-') as d:
            p=Path(d)/'isolated.db';m=Mind(p,backend);m.choose_model(model);x=m.black_box.create();i=x['id'];r['trial']=x
            check('Unrevealed initial world',not {'seed','rule'}&set(x) and x['result'] is None)
            for _ in range(24):
                x=m.black_box.advance(i);r['trial']=x
                # Verify restart on every step; no model state is silently retained.
                m=Mind(p,backend)
                if m.black_box.get(i)!=x:raise ValueError('Restart mismatch')
                if x['stage'] in ('complete','exhausted'):break
            check('Completed model protocol with six interventions',x['stage']=='complete' and len(x['observations'])==6)
            check('Independent evidence replay',x['stage']=='complete' and verify(x)==x['result'])
            check('Restart persistence',m.black_box.get(i)==x)
    except Exception as e:r['checks'].append({'name':'Exception','status':'ERROR','detail':str(e)})
    r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==6 and not r['summary']['ERROR'] and r['trial'] is not None and r['trial']['stage']=='complete';dest=Path(dest);tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==6 else 1)
