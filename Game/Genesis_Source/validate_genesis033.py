"""Native model-selected lesson; fresh isolated mind, no personal database."""
import argparse,json,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
from app import idle_step
ROOT=Path(__file__).resolve().parent

def seed(m):
    q='Fictional river lantern apprenticeship';ids=[]
    for ctx,verdict,observation in [(q,'success','Synthetic report: apprentices completed the lantern assembly.'),(q,'failure','Synthetic report: apprentices did not complete assembly; materials differed.'),('Fictional mountain census registry','mixed','Synthetic report: some registry entries remained incomplete.')]:
        r=m.judgment.record(ctx,'Guided practice' if ctx==q else 'Registry audit','Bounded trial','Complete task');m.judgment.outcome(r['id'],verdict,observation);ids.append(r['id'])
    return q,ids

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-033','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Model-selected consolidation from synthetic reports, human review retained; not autonomous truth verification or neural training.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-033-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            path=Path(d)/'m.db';m=Mind(path,backend);m.choose_model(model)
            check('Fresh mind does not invent lessons without eligible sources; idle default off',m.learning.advance()['status']=='insufficient_sources' and m.config('learning_idle')=='0' and not m.learning.records(),{})
            q,ids=seed(m);before=m.judgment.records();m.converse('What makes a useful apprenticeship experiment?');m.set_config('reflection','1');m.set_config('learning_idle','1');now=time.time()+121;result=idle_step(m,now);r['selection_result']=result;save()
            selection=m.learning.records();expected={'decision:'+str(i) for i in ids[:2]};selected=set(selection[0]['selection']['source_refs']) if selection else set();draft=result.get('consolidation') if isinstance(result,dict) else None
            check('Idle mind selects coherent contrasting records without founder-selected IDs',bool(draft and selected==expected and draft['verdict']=='pending' and m.judgment.records()==before),{'result':result,'selection':selection,'expected_refs':sorted(expected)})
            if not draft:
                r['complete']=False;r['diagnostics']=m.rows("SELECT * FROM events WHERE kind IN ('learning_selection_invalid','consolidation_invalid','reflection_error','model_error') ORDER BY id");save();return r
            check('Unreviewed synthesis excluded; repeat requests and immediate idle tick do not duplicate it',not m.consolidation.evidence() and m.learning.advance()['status']=='review_required' and idle_step(m,now+1) is None and len(m.learning.records())==1,{'pending':draft['id']})
            m.consolidation.review(draft['id'],'useful','Tentative: different materials may confound the comparison.');m=Mind(path,backend);q2=q+'; '+draft['focus'];reply=m.converse(q2+' How should the next trial be designed?',deep=True);routes=m.rows("SELECT * FROM events WHERE kind='consolidation_use'");check('Reviewed lesson persists and reaches ordinary dialogue and engineering evidence',reply['response_source']=='model' and bool(routes) and bool(m.consolidation.evidence()) and m.consolidation.evidence()[0] in m.evolution.evidence(),{'reply':reply,'routes':routes,'evidence':m.consolidation.evidence()})
            check('Unchanged catalog is not examined repeatedly after restart',m.learning.advance()['status']=='already_examined' and len(m.learning.records())==1 and len(m.export()['learning_selections'])==1, m.learning.records())
            # Source correction invalidates active memory; old selection remains auditable.
            if selected:
                ident=int(next(iter(sorted(selected))).split(':')[1]);m.judgment.outcome(ident,'withdrawn','Synthetic report entered in error.')
            m=Mind(path,backend);check('Withdrawn source invalidates learned lesson while keeping original selection',not m.consolidation.evidence() and not m.consolidation.records()[0]['current'] and len(m.learning.records())==1 and len(m.consolidation.records()[0]['sources'])==len(selected),{'selection':m.learning.records(),'lesson':m.consolidation.records()})
        except Exception as e:
            r['checks'].append({'name':'Genesis 033 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind IN ('learning_selection_invalid','consolidation_invalid','reflection_error','model_error') ORDER BY id") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
