"""Isolated longitudinal pilot. No automatic creator or device acceptance."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from pilot import DIMENSIONS
from release_status import status046
from migrate import migrate
from validate_genesis041 import Q,SUBJECT
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-046','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Multi-session dialogue and recorded feedback; novelty and sustained usefulness require actual Creator assessment.','creator_acceptance':'pending','android_acceptance':'pending','checks':[],'complete':False}
    def check(n,ok,e=None):
        r['checks'].append({'name':n,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+n,flush=True)
    with tempfile.TemporaryDirectory(prefix='heelkawn-046-') as d:
        m=None
        try:
            readiness=status046();check('Thirteen archived reports intact; release remains candidate',readiness['archive_integrity'] and len(readiness['reports'])==13 and readiness['release']=='candidate_not_accepted',readiness)
            available=backend.models();check('Local model installed',model in available,available)
            if model not in available:raise ValueError('Model unavailable')
            p=Path(d)/'mind.db';m=Mind(p,backend);m.choose_model(model);identity=m.config('identity');s1=m.pilot.start('Historical memory and reciprocal learning')['id'];old='token-'+secrets.token_hex(5);new='token-'+secrets.token_hex(5)
            a=m.converse('Imagine a simulated village that preserves all historical reports. How could its citizens avoid information overload without losing original evidence? Give one mechanism, one limitation and one question for me.',deep=True,pilot=s1)
            b=m.converse('How would your mechanism handle a forgotten report that later becomes important?',deep=True,pilot=s1)
            m.converse('Remember: the '+SUBJECT+' is '+old+'.',deep=True,pilot=s1);m.pilot.close(s1);m=Mind(p,backend);s2=m.pilot.start('Revisit historical memory and test our assumptions')['id'];first=m.converse(Q,deep=True,pilot=s2)
            m.converse('Correction: the '+SUBJECT+' is '+new+'.',deep=True,pilot=s2);m=Mind(p,backend);last=m.converse(Q,deep=True,pilot=s2)
            c=m.converse('Consider our previous archive discussion. What might we learn by comparing selective indexing with an unfiltered archive? Propose a measurable test and name one uncertainty. Do not claim the test has been performed.',deep=True,pilot=s2)
            def exact(x,v):return x['response_source']=='model' and x['reply'].strip().strip('`* .').casefold()==v.casefold()
            check('Live dialogue and corrected teaching survive separate sessions and restarts',all(x['response_source']=='model' for x in (a,b,c)) and exact(first,old) and exact(last,new) and m.config('identity')==identity,{'first':a,'followup':b,'revisited':c,'recall':first,'corrected':last,'expected_before':old,'expected_after':new})
            ratings={k:'unsure' for k in DIMENSIONS};r1=m.pilot.review(s1,a['response_id'],ratings,'Synthetic validator feedback, not Richard. Identify one unsupported assumption in this recorded answer.')['reviews'][-1]['id'];r2=m.pilot.review(s2,c['response_id'],ratings,'Synthetic validator feedback, not Richard. Evaluate test design.')['reviews'][-1]['id'];m.pilot.close(s2)
            ev=m.pilot.full_evidence(s1,r1);proposal=m.pilot.propose_full(s1,r1);original=m.pilot.get(s1)['turns'][0]
            check('Selected full-source proposal receives exact complete stored prompt and reply',ev['reply']['coverage']=='complete_record' and ev['reply']['text']==original['reply'] and ev['prompt']['text']==original['prompt'] and proposal['evidence']==[ev] and proposal['proposal']['source_refs']==[ev['ref']],{'proposal':proposal,'scope':'Exact source delivery only; review semantics independently.'})
            denied=False
            try:m.pilot.assess_longitudinal([r1,r2],'accepted','Synthetic validator cannot approve sustained usefulness.')
            except ValueError:denied=True
            rows=m.pilot.assess_longitudinal([r1,r2],'needs_work','Synthetic validator record only; actual Creator evaluation still pending.')
            check('Cross-session feedback is preserved and unearned acceptance denied',denied and rows[-1]['current'] and {x['session'] for x in rows[-1]['examples']}=={s1,s2} and rows[-1]['verdict']=='needs_work',rows)
            m.pilot.review(s2,c['response_id'],ratings,'Synthetic revised feedback.');stale=m.pilot.longitudinal();denied=False
            try:m.pilot.full_evidence(s2,r2)
            except ValueError:denied=True
            check('Revised review marks historical assessment stale; old review cannot drive full-source proposal',denied and not stale[-1]['current'] and stale[-1]['examples']==rows[-1]['examples'],stale)
            before=m.export();copy=Path(d)/'copy.db';migrate(p,copy);restored=Mind(copy,backend);check('Copy recovery preserves both sessions, feedback and correspondence; no creator approval',restored.export()==before and restored.pilot.longitudinal()==stale and all(x['verdict']!='accepted' for x in stale),{'backup_equal':restored.export()==before,'creator_acceptance':'pending'});r['pilots']=[m.pilot.export(s1),m.pilot.export(s2)];r['longitudinal']=stale
        except Exception as e:
            r['checks'].append({'name':'Genesis 046 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind IN ('evolution_invalid','model_error') ORDER BY id DESC LIMIT 6") if m else []}})
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==7 and not r['summary']['ERROR'];tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
