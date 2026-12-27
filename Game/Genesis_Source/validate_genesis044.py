"""Isolated live experience-transfer test. No personal mind access."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from practical_gut import ARMS,ROUNDS,SCOPE,parse
from release_status import latest_status as current_status
from migrate import migrate
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-044','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,e=None):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-044-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:raise ValueError('Model unavailable')
            path=Path(d)/'mind.db';m=Mind(path,backend);m.choose_model(model);p=m.practical_gut.create(protocol=2);matched=True;prompts=[]
            for x in p['rounds']:
                c,e=[m.practical_gut.messages(x,a) for a in ARMS];cd,ed=[json.loads(y[1]['content']) for y in (c,e)];matched=matched and c[0]==e[0] and cd.pop('prior_observations')=={} and ed.pop('prior_observations')==x['training'] and cd==ed and x['test_seed'] is None and x['result'] is None;prompts.append({'control':c,'experience':e})
            check('Two unfamiliar environments; matched arms differ only in prior measured observations',matched and len(prompts)==ROUNDS,prompts)
            p=m.practical_gut.decide(p['id']);check('All four raw choices committed before held-out seeds',p['committed']>=p['created'] and all(set(x['choices'])==set(ARMS) and all(parse(x['raw'][a],2)==x['choices'][a] for a in ARMS) and x['test_seed'] is None for x in p['rounds']),p)
            m=Mind(path,backend);x=m.practical_gut.execute(p['id']);check('Fresh held-out net utility and exact expected utility independently computed with empirical comparator',m.practical_gut.verify(x),x)
            summary=m.practical_gut.summary(x);check('Experience-informed decisions improve both aggregate held-out and expected net utility',summary['held_out_delta']>0 and summary['expected_delta_hundredths']>0,{**summary,'interpretation':'Ties or losses are informative negative results; no reroll or forced gain. Positive result is bounded evidence of information access, not general superiority.'})
            m=Mind(path,backend);copy=Path(d)/'copy.db';migrate(path,copy);restored=Mind(copy,backend);check('Restart and copy preserve exact choices, seeds and results; replay unchanged',m.practical_gut.decide(x['id'])==x and m.practical_gut.execute(x['id'])==x and restored.export()==m.export() and restored.practical_gut.verify(x),{'id':x['id'],'backup_equal':restored.export()==m.export()})
            status=current_status();ev=m.practical_gut.evidence();check('Measured positive or negative findings enter engineering and pursuit evidence; historical open gates retained',len(ev)==1 and ev[0] in m.evolution.evidence() and ev[0] in m.agenda.catalog() and not m.judgment.records() and status['archive_integrity'] and len(status['reports'])==11 and status['release']=='candidate_not_accepted',{'measured':ev,'readiness':status})
        except Exception as e:r['checks'].append({'name':'Genesis 044 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'partial_trials':m.practical_gut.records() if m else [],'diagnostics':m.rows("SELECT * FROM events WHERE kind='practical_gut_invalid'") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
