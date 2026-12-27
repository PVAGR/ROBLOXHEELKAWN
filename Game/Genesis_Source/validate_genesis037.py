"""Isolated finite local collaboration with explicit negative-result acceptance."""
import argparse,copy,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from collective import authorize,advance,receive,verify_round,messages,SCOPE
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);report={'format':'heelkawn-native-validation-037','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def save():
        report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        report['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(report['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-037-') as d:
        a=b=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return report
            paths=[Path(d)/(n+'.db') for n in 'ab'];a,b=[Mind(p,backend) for p in paths]
            for m in (a,b):m.choose_model(model)
            a.add_message('human','Private transcript of mind A');b.add_message('human','Private transcript of mind B')
            try:advance(a,b,'unapproved');denied=False
            except ValueError:denied=True
            c=authorize(a,b,2);i=c['id'];check('Explicit finite authorization, separate identities, unauthorized advance denied',denied and c['a']!=c['b'] and a.collective.get(i)==b.collective.get(i) and c['rounds']==2,c)
            r=advance(a,b,i);first=r['session']['ledger'][0];fake=copy.deepcopy(first['packets']['b']);v=fake['counts']['site_1']['A'];v['successes']=(v['successes']+1)%9
            try:receive(a,fake,c['b'],i,1);tamper=False
            except ValueError:tamper=True
            try:receive(a,first['packets']['b'],c['b'],i,2);replay=False
            except ValueError:replay=True
            check('Distinct measured samples exchanged with recipient and round bound authentication',tamper and replay and first['counts']['a']!=first['counts']['b'] and receive(a,first['packets']['b'],c['b'],i,1)==first['counts']['b'] and 'Private transcript' not in json.dumps(first),{'packets':first['packets'],'tamper_rejected':tamper,'cross_round_replay_rejected':replay})
            check('Four raw model choices committed before fresh held-out evaluation',verify_round(first) and len(first['raw'])==4 and first['committed']>=c['created'] and all('test_seed' not in messages(x)[1]['content'] and 'held_out' not in messages(x)[1]['content'] for x in first['counts'].values()),first)
            a,b=[Mind(p,backend) for p in paths];r=advance(a,b,i);ledger=r['session']['ledger'];check('Restart continues authorized second round; exact replay and both ledgers agree',r['status']=='complete' and len(ledger)==2 and ledger[0]==first and all(verify_round(x) for x in ledger) and a.collective.get(i)==b.collective.get(i) and advance(a,b,i)==r,ledger)
            deltas=[x['result']['pooled_delta'] for x in ledger];totals={k:sum(x['result']['scores'][k] for x in ledger) for k in first['result']['scores']};check('Pooled evidence improves mean held-out score versus separate local decisions',sum(deltas)>0,{'per_round_delta':deltas,'scores':totals,'mean_pooled_gain':sum(deltas)/len(deltas),'pooled_mean_exceeds_best_local_total':(totals['a_pooled']+totals['b_pooled'])/2>max(totals['a_local'],totals['b_local']),'interpretation':'A tie or loss is a negative result, not an implementation error; no superiority assumed.'})
            stopped=authorize(a,b,1)['id'];b.collective.stop(stopped)
            try:advance(a,b,stopped);stop_ok=False
            except ValueError:stop_ok=True
            ev=a.collective.evidence();check('Either mind can stop further work; measured findings persist without sharing private history',stop_ok and not a.collective.get(stopped)['ledger'] and len(ev)==2 and all(x in a.evolution.evidence() for x in ev) and ev[0] in a.agenda.catalog() and len(b.collective.evidence())==2 and not a.judgment.records() and not b.judgment.records() and 'Private transcript' not in json.dumps(a.collective.records()) and 'Private transcript' not in json.dumps(b.collective.records()),ev)
        except Exception as e:report['checks'].append({'name':'Genesis 037 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':[m.rows("SELECT * FROM events WHERE kind='collective_invalid'") for m in (a,b) if m]}})
    report['complete']=len(report['checks'])==7 and not any(x['status']=='ERROR' for x in report['checks']);save();return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');x=p.parse_args();r=run(x.model,x.output);print('Report:',x.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
