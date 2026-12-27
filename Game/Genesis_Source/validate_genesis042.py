"""Integrated isolated candidate smoke test; never grants final acceptance."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from pilot import DIMENSIONS,evidence_text
from release_status import status
from migrate import migrate
from validate_genesis041 import Q,SUBJECT
ROOT=Path(__file__).resolve().parent
FOCUS='Fictional archive apprenticeship practice'
PROMPT='For fictional archive apprenticeship practice, explain how preserving original reports while selecting relevant evidence could improve decision-making. Give a practical mechanism, counterexample and limitation. Do not invent measured results.'

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-042','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Integrated candidate, not release approval or proof of general intelligence.','creator_acceptance':'pending','android_acceptance':'pending','checks':[],'complete':False}
    def check(n,ok,e=None):
        r['checks'].append({'name':n,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+n,flush=True)
    with tempfile.TemporaryDirectory(prefix='heelkawn-042-') as d:
        m=None
        try:
            readiness=status();check('Nine archived reports intact; negative Gut Choice and pending Android and creator gates retained',readiness['archive_integrity'] and readiness['release']=='candidate_not_accepted' and any(x['status']=='unproven' for x in readiness['gates']),readiness)
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:raise ValueError('Model unavailable')
            p=Path(d)/'mind.db';m=Mind(p,backend);m.choose_model(model);sid=m.pilot.start('Integrated archive reasoning')['id'];identity=m.config('identity');old='token-'+secrets.token_hex(5);new='token-'+secrets.token_hex(5)
            a=m.converse(PROMPT,deep=True,pilot=sid);m.converse('Remember: the '+SUBJECT+' is '+old+'.',deep=True,pilot=sid);first=m.converse(Q,deep=True,pilot=sid);m.converse('Correction: the '+SUBJECT+' is '+new+'.',deep=True,pilot=sid);m=Mind(p,backend);last=m.converse(Q,deep=True,pilot=sid)
            def exact(x,v):return x['response_source']=='model' and x['reply'].strip().strip('`* .').casefold()==v.casefold()
            check('Live pilot and corrected teaching survive restart in same identity',a['response_source']=='model' and exact(first,old) and exact(last,new) and m.config('identity')==identity,{'initial':a,'first':first,'corrected':last,'expected_before':old,'expected_after':new})
            refs=[]
            for verdict,observation in [('success','Synthetic report: task completed.'),('failure','Synthetic report: task not completed; materials differed.')]:
                dec=m.judgment.record(FOCUS,'Guided practice','Bounded comparison','Task completed');m.judgment.outcome(dec['id'],verdict,observation);refs.append('decision:'+str(dec['id']))
            lesson=m.consolidation.generate(FOCUS,refs);pending=not m.consolidation.packet(FOCUS);m.consolidation.review(lesson['id'],'useful','Synthetic validator review, not creator approval; tentative.');b=m.converse('How should we test fictional archive apprenticeship practice next?',deep=True,pilot=sid)
            routes=m.rows("SELECT * FROM events WHERE kind='consolidation_use'");check('Reviewed outcome synthesis reaches pilot dialogue and engineering catalog',pending and b['response_source']=='model' and any(json.loads(x['detail'])['message']==b['message_id'] and 'consolidation:'+str(lesson['id']) in json.loads(x['detail'])['refs'] for x in routes) and m.consolidation.evidence()[0] in m.evolution.evidence(),{'lesson':lesson,'reply':b,'routes':routes,'scope':'Delivery, not proven correct application.'})
            ratings={k:'unsure' for k in DIMENSIONS};m.pilot.review(sid,a['response_id'],{**ratings,'grounded':'no'},'Synthetic review, not Richard: evaluate unsupported causal claims; clipped evidence is not a generation failure.');proposal=m.pilot.propose(sid);ev=m.pilot.evidence(sid)[0];turn=m.pilot.get(sid)['turns'][0];expected=evidence_text(turn['reply'],1400)
            check('Engineering proposal preserves explicit excerpt coverage and exact original digest',ev['reply']==expected and proposal['evidence']==[ev] and proposal['proposal']['source_refs']==[ev['ref']] and evidence_text('abc def',3)['coverage']=='prefix_excerpt' and turn['reply']==a['reply'],{'proposal':proposal,'original_reply':turn['reply'],'scope':'Metadata verified; review proposal semantics separately.'})
            m.judgment.outcome(int(refs[1].split(':')[1]),'withdrawn','Synthetic source withdrawn.');m=Mind(p,backend);c=m.converse('What remains uncertain in fictional archive apprenticeship practice?',deep=True,pilot=sid);check('Withdrawn source excludes stale synthesis from future dialogue and engineering',not m.consolidation.packet(FOCUS) and not m.consolidation.evidence() and not m.consolidation.records()[0]['current'] and not any(json.loads(x['detail'])['message']==c['message_id'] for x in m.rows("SELECT * FROM events WHERE kind='consolidation_use'")) and c['response_source']=='model',{'reply':c,'historical_lesson':m.consolidation.records()[0]})
            denied=False
            try:m.pilot.assess(sid,'accepted',[a['response_id'],b['response_id']],'Synthetic validator cannot approve the First Spark.')
            except ValueError:denied=True
            m.pilot.close(sid);before=m.export();copy=Path(d)/'copy.db';migrate(p,copy);restored=Mind(copy,backend);check('Copy recovery preserves integrated history; synthetic ratings do not approve First Spark',denied and restored.export()==before and restored.pilot.export(sid)==m.pilot.export(sid) and not restored.pilot.get(sid)['assessments'],{'backup_equal':restored.export()==before,'unearned_acceptance_denied':denied,'creator_acceptance':'pending'});r['pilot']=m.pilot.export(sid)
        except Exception as e:
            r['checks'].append({'name':'Genesis 042 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind IN ('evolution_invalid','consolidation_invalid','model_error') ORDER BY id DESC LIMIT 6") if m else []}})
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==7 and not r['summary']['ERROR'];tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
