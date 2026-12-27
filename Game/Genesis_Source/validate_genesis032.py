"""Isolated native consolidation workflow; semantic quality is separately inspectable."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis030 import rejects
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-032','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Version-bound reviewed synthesis of human-reported synthetic outcomes and model hypotheses, not independently verified knowledge or neural training.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-032-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            path=Path(d)/'mind.db';m=Mind(path,backend);m.choose_model(model)
            focus='Apprenticeship garden practice';m.converse('How could supervised garden apprenticeship practice balance freedom and safety?');ex=m.experience.generate(focus);m.experience.review(ex['id'],'useful','Tentative teaching hypothesis only, no measured effect.')
            a=m.judgment.record(focus,'Guided exploration','Test a bounded choice','Apprentices complete a task');b=m.judgment.record(focus,'Guided exploration','Repeat with a different group','Apprentices complete a task');m.judgment.outcome(a['id'],'success','Synthetic report: group completed the task.');m.judgment.outcome(b['id'],'failure','Synthetic report: group did not complete the task; materials differed.')
            refs=['experience:'+str(ex['id']),'decision:'+str(a['id']),'decision:'+str(b['id'])];orig=m.judgment.records();record=m.consolidation.generate(focus,refs);r['original_synthesis']=record;save()
            check('Model consolidates contrasting outcomes and reviewed hypothesis with exact sources; pending excluded',set(record['lesson']['source_refs'])==set(refs) and {x.get('verdict') for x in record['sources']} >= {'success','failure'} and not m.consolidation.packet(focus) and not m.consolidation.evidence() and m.judgment.records()==orig,record)
            m.consolidation.review(record['id'],'useful','Tentative; different materials may confound comparison.');m=Mind(path,backend);before=m.rows("SELECT * FROM events WHERE kind='consolidation_use'");reply=m.converse('For apprenticeship garden practice, how could we design the next trial?',deep=True);routes=m.rows("SELECT * FROM events WHERE kind='consolidation_use'");check('Reviewed synthesis survives restart and reaches relevant ordinary dialogue',reply['response_source']=='model' and len(routes)==len(before)+1 and m.consolidation.packet(focus)[0]['ref']=='consolidation:'+str(record['id']),{'reply':reply,'routes':routes,'scope':'Routing proves delivery, not correct use.'})
            reply2=m.converse('What color is a clear daytime sky?',deep=True);check('Unrelated dialogue receives no new consolidation routing',reply2['response_source']=='model' and m.rows("SELECT * FROM events WHERE kind='consolidation_use'")==routes,reply2)
            ev=m.consolidation.evidence();check('Engineering evidence retains lesson, counterevidence and attribution',len(ev)==1 and ev[0] in m.evolution.evidence() and bool(ev[0]['lesson']['counterevidence']) and set(x['ref'] for x in ev[0]['sources'])==set(refs),ev)
            m.judgment.outcome(b['id'],'withdrawn','Synthetic report entered in error.');m=Mind(path,backend);check('Correction invalidates synthesis but preserves original source snapshot and review history',not m.consolidation.packet(focus) and not m.consolidation.evidence() and not m.consolidation.records()[0]['current'] and m.consolidation.records()[0]['sources']==record['sources'] and len(m.export()['consolidation_reviews'])==1 and rejects(m.consolidation.review,record['id'],'useful','Try to restore stale synthesis.'),m.consolidation.records())
            m.judgment.outcome(b['id'],'failure','Synthetic replacement report, not the original revision.');m=Mind(path,backend);replacement=m.consolidation.generate(focus,refs);check('New source revision requires fresh synthesis and review; original remains stale',replacement['id']!=record['id'] and replacement['current'] and replacement['verdict']=='pending' and not m.consolidation.evidence() and not m.consolidation.records()[1]['current'],replacement)
        except Exception as e:
            r['checks'].append({'name':'Genesis 032 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind IN ('consolidation_invalid','experience_invalid','model_error') ORDER BY id") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(c['status']=='ERROR' for c in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
