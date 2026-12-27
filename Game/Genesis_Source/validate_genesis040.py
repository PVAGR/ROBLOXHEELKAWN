"""Isolated desktop reconciliation and actual local model recall, never personal data."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from migrate import migrate
from device_sync import plan,reconcile,history,SCOPE
SUBJECT='fictional cedar archive seal code'
QUESTION='What is the fictional cedar archive seal code? Reply with the recorded code only, without explanation.'
ROOT=Path(__file__).resolve().parent

def setup(d,backend,model):
    d=Path(d);base=d/'base.db';target=d/'target.db';incoming=d/'incoming.db'
    m=Mind(base,backend);m.choose_model(model);codes=['seal-'+secrets.token_hex(4) for _ in range(3)]
    m.add_message('human','Remember: the '+SUBJECT+' is '+codes[0]+'.')
    m.add_message('human','Remember: the fictional shared archive color is blue.')
    for p in (target,incoming):migrate(base,p)
    t=Mind(target,backend);i=Mind(incoming,backend)
    t.add_message('human','Correction: the '+SUBJECT+' is '+codes[1]+'.');t.add_message('human','Remember: the fictional desktop archive key is desktop-only.')
    i.add_message('human','Correction: the '+SUBJECT+' is '+codes[2]+'.');i.add_message('human','Remember: the fictional mobile archive key is mobile-only.')
    i.add_message('human','Private unrelated mobile note '+secrets.token_hex(8));t.add_message('mind','Existing desktop response.')
    decision=t.judgment.record('Fictional archive','Preserve','Bounded trial','Intact');t.judgment.outcome(decision['id'],'success','Synthetic report.')
    return base,target,incoming,t,i,codes

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-040','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def check(n,ok,e=None):r['checks'].append({'name':n,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+n,flush=True)
    def denied(fn,exc=ValueError):
        try:fn();return False
        except exc:return True
    with tempfile.TemporaryDirectory(prefix='heelkawn-040-') as d:
        try:
            avail=backend.models();check('Local model installed',model in avail,{'available':avail})
            if model not in avail:raise ValueError('Model unavailable')
            base,target,incoming,t,i,codes=setup(d,backend,model);b=Mind(base,backend);before=[x.export() for x in (b,t,i)];p=plan(base,target,incoming);out=Path(d)/'merged.db'
            check('Same identity and shared baseline; disjoint teaching and competing corrections identified',p['identity']==t.config('identity')==i.config('identity') and p['entries'][SUBJECT]['status']=='conflict' and p['entries']['fictional mobile archive key']['status']=='incoming_only' and 'fictional desktop archive key' not in p['entries'],p)
            other=Path(d)/'other.db';Mind(other,backend)
            check('Different identity, missing authorization, unresolved conflict and stale reviewed plan denied',denied(lambda:plan(base,target,other)) and denied(lambda:reconcile(base,target,incoming,out,p,{},False)) and denied(lambda:reconcile(base,target,incoming,out,p,{},True)) and denied(lambda:reconcile(base,target,incoming,out,{**p,'plan_digest':'bad'},{SUBJECT:'incoming'},True)) and not out.exists())
            result=reconcile(base,target,incoming,out,p,{SUBJECT:'incoming'},True);m=Mind(out,backend);h=history(m)
            check('New reconciled copy preserves both original branches and target records; remaps source IDs with provenance',result['imported']==2 and [x.export() for x in (b,t,i)]==before and m.judgment.history()==t.judgment.history() and m.rows('SELECT * FROM messages ORDER BY id')[:len(before[1]['messages'])]==before[1]['messages'] and len(h['sources'])==2 and not any('Private unrelated mobile note' in x['text'] for x in m.rows('SELECT text FROM messages')),{'result':result,'history':h})
            recall=m.converse(QUESTION);active={x['subject']:x['value'] for x in m.lessons.records() if x['active']};check('Actual model recalls resolved teaching; both nonconflicting device teachings retained',recall['response_source']=='model' and recall['reply'].strip().strip('`* .').casefold()==codes[2].casefold() and active.get('fictional desktop archive key')=='desktop-only' and active.get('fictional mobile archive key')=='mobile-only',{'reply':recall,'expected':codes[2],'active':active})
            copy=Path(d)/'backup.db';snapshot=m.export();migrate(out,copy);restored=Mind(copy,backend);replay=plan(base,out,incoming)
            check('Restart and recovery retain exact history; replay has no new incoming changes; overwrite denied',restored.export()==snapshot and Mind(out,backend).export()==snapshot and not replay['entries'] and denied(lambda:reconcile(base,target,incoming,out,p,{SUBJECT:'incoming'},True),FileExistsError),{'replay_entries':replay['entries'],'backup_equal':restored.export()==snapshot})
            keep=Path(d)/'keep.db';reconcile(base,target,incoming,keep,p,{SUBJECT:'target'},True);k=Mind(keep,backend);check('Alternative explicit resolution retains target correction while importing disjoint lesson',k.lessons.packet(QUESTION)[0]['value']==codes[1] and len(history(k)['sources'])==1 and [x.export() for x in (b,t,i)]==before,{'active':k.lessons.packet(QUESTION),'history':history(k)})
        except Exception as e:r['checks'].append({'name':'Genesis 040 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==7 and not r['summary']['ERROR'];tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
