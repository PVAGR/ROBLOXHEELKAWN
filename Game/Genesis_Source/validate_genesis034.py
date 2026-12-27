"""Native persistent pursuit validation, isolated DB, raw model results retained."""
import argparse,json,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
from app import idle_step
ROOT=Path(__file__).resolve().parent

def seed(m):
    m.converse('In a fictional hilltop seed nursery, two groups tried the same training method. One succeeded and one failed; their materials differed. What unanswered question is worth studying?')
    for verdict,obs in [('success','Synthetic report: group completed the seed nursery task.'),('failure','Synthetic report: group did not complete the nursery task; materials differed.')]:
        r=m.judgment.record('Fictional hilltop seed nursery','Guided practice','Bounded trial','Task completed');m.judgment.outcome(r['id'],verdict,obs)

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-034','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Bounded persistent model analysis; no claim of real-world experiments, independent agency or verified discoveries.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-034-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            path=Path(d)/'m.db';m=Mind(path,backend);m.choose_model(model)
            check('No pursuit without evidence; idle defaults off',m.agenda.advance()['status']=='insufficient_evidence' and m.config('agenda_idle')=='0' and not m.agenda.records(),{})
            seed(m);before=m.judgment.records();m.set_config('agenda_idle','1');now=time.time()+121;disabled=idle_step(m,now) is None;m.set_config('reflection','1');result=idle_step(m,now);p=(result or {}).get('pursuit');check('Opt-in idle chooses a sourced question and tentative competing hypotheses',disabled and bool(p and result['status']=='started' and p['plan']['source_refs'] and p['status']=='active') and m.judgment.records()==before,{'result':result,'disabled_before_reflection':disabled})
            if not p: r['diagnostics']=m.rows("SELECT * FROM events WHERE kind IN ('pursuit_invalid','reflection_error')");save();return r
            i=p['id'];check('Idle cooldown and explicit pause prevent additional work',idle_step(m,now+1) is None and m.agenda.control(i,'pause','Creator review')['status']=='paused' and m.agenda.advance()['status']=='awaiting_creator' and not m.agenda.get(i)['steps'],m.agenda.get(i))
            m=Mind(path,backend);restored=m.agenda.get(i);m.agenda.control(i,'resume','Continue the same investigation.');m.converse('Additional synthetic nursery observation: the groups also had different amounts of practice time. Neither difference establishes causation.');result=m.agenda.advance();q=result['pursuit'];steps=q['steps'];check('Restart resumes exact question and records a new analytical step with new evidence available',restored['raw']==p['raw'] and q['id']==i and q['question']==p['question'] and len(steps)==1 and result['status'] in ('active','blocked','concluded') and len(steps[0]['evidence'])>len(p['evidence']) and m.judgment.records()==before,{'result':result,'scope':'Structural persistence and provenance; qualitative reasoning requires review.'})
            check('Engineering correspondence receives attributed analysis, original outcomes unchanged',m.agenda.evidence()[0] in m.evolution.evidence() and m.judgment.records()==before and len(m.export()['pursuits'])==1,m.agenda.evidence())
            if q['status'] in ('active','blocked'):m.agenda.control(i,'abandon','End the bounded native validation pursuit.')
            m=Mind(path,backend);q=m.agenda.get(i);check('Stopping preserves full history; no further work on the ended pursuit',q['status'] in ('abandoned','concluded') and len(q['steps'])==1 and q['raw']==p['raw'] and q['steps'][0]['raw']==steps[0]['raw'],q)
        except Exception as e:
            r['checks'].append({'name':'Genesis 034 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind IN ('pursuit_invalid','reflection_error','model_error')") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
