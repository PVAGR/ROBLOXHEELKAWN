"""Native validation of reciprocal peer feedback, isolated temporary databases."""
import argparse,copy,json,tempfile,secrets
from pathlib import Path
from mind import Mind,LocalModel
from peer import pair_local,exchange,mac
from reciprocal import return_round,SCOPES
from validate_genesis030 import rejects
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-031','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Authorized reciprocal reconsideration of synthetic attributed reports, not verified truth or autonomous learning.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-031-') as d:
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            pa,pb,pc=[Path(d)/(s+'.db') for s in 'abc'];a,b,c=[Mind(p,backend) for p in (pa,pb,pc)]
            for m in (a,b):m.choose_model(model);m.add_message('human','PRIVATE '+secrets.token_hex(12))
            q='Fictional archive bookbinding trial';x=a.judgment.record(q,'method '+secrets.token_hex(5),'Try binding','Pages intact');y=b.judgment.record(q,'method '+secrets.token_hex(5),'Compare binding','Pages intact');a.judgment.outcome(x['id'],'success','Synthetic report: pages intact.');b.judgment.outcome(y['id'],'failure','Synthetic report: pages separated.');pair_local(a,b);original=[a.judgment.records(),b.judgment.records()];rr=exchange(a,b,x['id'],y['id']);p=b.reciprocal.seal(rr['b_critique']['id']);fake=copy.deepcopy(p);fake['critique']['test']='Tampered test';wrong=copy.deepcopy(p);wrong['recipient']=c.config('identity');unissued=copy.deepcopy(p);unissued['report_digest']='a'*64;unissued['tag']=mac(b.reciprocal.key(a.config('identity')),{k:v for k,v in unissued.items() if k!='tag'})
            check('Return envelope authenticates selected exact issued report; tampering and unissued references rejected',rejects(a.reciprocal.receive,fake) and rejects(c.reciprocal.receive,wrong) and rejects(a.reciprocal.receive,unissued) and not a.reciprocal.records(),{'report_digest':p['report_digest'],'critique':p['critique']})
            result=return_round(a,b,rr);r['round']=result;save()
            check('Both live minds reconsider their own reports using returned peer criticism',all(z['reply']['feedback_ref']=='peer_feedback:'+str(z['id']) and z['reply']['test_scope'] in SCOPES for z in (result['a_reconsidered'],result['b_reconsidered'])),result)
            check('Reconsideration does not modify reported outcomes or disclose private transcript',original==[a.judgment.records(),b.judgment.records()] and 'PRIVATE' not in json.dumps(result) and not a.lattice.packet(q) and not b.lattice.packet(q),{'outcomes_unchanged':original==[a.judgment.records(),b.judgment.records()],'scope':'Model test classification is not proof of feasibility.'})
            a,b=Mind(pa,backend),Mind(pb,backend);again=return_round(a,b,rr)
            check('Restart and replay preserve exact reconsiderations without regeneration',again['a_received']['duplicate'] and again['b_received']['duplicate'] and again['a_reconsidered']==result['a_reconsidered'] and again['b_reconsidered']==result['b_reconsidered'],{'a':again['a_received'],'b':again['b_received']})
            check('Reconsideration enters engineering evidence as attributed unverified knowledge',len(a.reciprocal.evidence())==len(b.reciprocal.evidence())==1 and a.reciprocal.evidence()[0] in a.evolution.evidence() and b.reciprocal.evidence()[0] in b.evolution.evidence(),{'a':a.reciprocal.evidence(),'b':b.reciprocal.evidence()})
            a.judgment.outcome(x['id'],'withdrawn','Synthetic correction: entry error.');a=Mind(pa,backend)
            check('Local revision invalidates returned critique for active use; historical record persists',not a.reciprocal.evidence() and len(a.reciprocal.records())==1 and not a.reciprocal.records()[0]['current'] and rejects(a.reciprocal.receive,p) and rejects(a.reciprocal.reconsider,1),a.reciprocal.records())
        except Exception as e:
            diagnostics=[]
            for m in (locals().get('a'),locals().get('b')):
                if m:diagnostics.extend(m.rows("SELECT * FROM events WHERE kind IN ('peer_critique_invalid','peer_reconsider_invalid') ORDER BY id"))
            r['checks'].append({'name':'Genesis 031 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':diagnostics}})
    r['complete']=len(r['checks'])==7 and not any(c['status']=='ERROR' for c in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
