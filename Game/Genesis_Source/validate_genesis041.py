"""Isolated live conversation smoke test. No automated claim of First Spark or founder approval."""
import argparse,json,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from pilot import SCOPE,DIMENSIONS
from migrate import migrate
ROOT=Path(__file__).resolve().parent
SUBJECT='fictional violet archive token'
Q='What is the fictional violet archive token? Reply with the recorded token only.'
OPEN='I think a society that preserves every historical record is always wiser than one that forgets some. Do you agree? Give a concrete counterexample or alternative if warranted.'
FOLLOW='How so?'
TRANSFER='How could that idea change the design of a living historical record for a simulated civilization? Give one practical mechanism and one limitation.'

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-041','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'creator_acceptance':'pending','checks':[],'complete':False}
    def check(n,ok,e=None):
        r['checks'].append({'name':n,'status':'PASS' if ok else 'FAIL','evidence':e});print(r['checks'][-1]['status']+': '+n,flush=True)
    with tempfile.TemporaryDirectory(prefix='heelkawn-041-') as d:
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:raise ValueError('Model unavailable')
            p=Path(d)/'mind.db';m=Mind(p,backend);m.choose_model(model);private='Private outside-pilot marker '+secrets.token_hex(8);m.add_message('human',private);s=m.pilot.start('Evaluate reciprocal intellectual conversation');sid=s['id'];identity=m.config('identity')
            a=m.converse(OPEN,deep=True,pilot=sid);b=m.converse(FOLLOW,deep=True,pilot=sid);c=m.converse(TRANSFER,deep=True,pilot=sid)
            check('Three natural live exchanges recorded with engine attribution; quality requires human review',all(x['response_source']=='model' and x['reply'].strip() and x['engine_model']==model for x in (a,b,c)) and len(m.pilot.get(sid)['turns'])==3,{'turns':m.pilot.get(sid)['turns'],'scope':'No automatic grading of agreement, novelty or usefulness.'})
            old='token-'+secrets.token_hex(5);new='token-'+secrets.token_hex(5);m.converse('Remember: the '+SUBJECT+' is '+old+'.',deep=True,pilot=sid);first=m.converse(Q,deep=True,pilot=sid)
            m.converse('Correction: the '+SUBJECT+' is '+new+'.',deep=True,pilot=sid);m=Mind(p,backend);last=m.converse(Q,deep=True,pilot=sid)
            def exact(x,value):return x['response_source']=='model' and x['reply'].strip().strip('`* .').casefold()==value.casefold()
            check('Correction and recall persist across restart in same pilot',exact(first,old) and exact(last,new) and m.config('identity')==identity and len(m.pilot.get(sid)['turns'])==7,{'first':first,'corrected':last,'expected_before':old,'expected_after':new})
            ratings={k:'unsure' for k in DIMENSIONS};m.pilot.review(sid,a['response_id'],ratings,'Synthetic validator review; not Richard. Assess whether this answer identifies a useful specific counterexample.');m.pilot.review(sid,a['response_id'],{**ratings,'grounded':'no'},'Synthetic validator revision; not a real founder assessment. Request a test for unsupported causal claims.')
            history=m.pilot.get(sid);check('Append-only attributed reviews preserve conversation and latest feedback',len(history['reviews'])==2 and history['reviews'][0]['ratings']==ratings and history['reviews'][1]['ratings']['grounded']=='no' and len(m.pilot.evidence(sid))==1 and m.pilot.evidence(sid)[0]['ref']=='pilot_review:'+str(history['reviews'][1]['id']),history['reviews'])
            proposal=m.pilot.propose(sid);expected={x['ref'] for x in m.pilot.evidence(sid)}
            check('Live model authors a scoped development request referencing selected feedback',set(proposal['proposal']['source_refs'])<=expected and bool(proposal['proposal']['source_refs']) and proposal['verdict'] is None and m.pilot.get(sid)['proposals']==[proposal['id']],proposal)
            m.pilot.close(sid);before=m.export();denied=False
            try:m.converse('Do not append after closure',deep=True,pilot=sid)
            except ValueError:denied=True
            check('Closed session rejects new turns; scoped export includes exact history and linked proposal',denied and m.export()==before and len(m.pilot.export(sid)['proposals'])==1 and private not in json.dumps(m.pilot.export(sid)['session']['turns']) and m.pilot.get(sid)['closed'] is not None,{'closed':True,'scope':'Only selected turns exported; model replies could recall earlier records. Synthetic marker exclusion checked in this run.'})
            copy=Path(d)/'copy.db';migrate(p,copy);restored=Mind(copy,backend);check('Backup and restart preserve complete pilot, source ratings and proposal',restored.export()==before and restored.pilot.export(sid)==m.pilot.export(sid),{'backup_equal':restored.export()==before})
            r['pilot']=m.pilot.export(sid)
        except Exception as e:
            r['checks'].append({'name':'Genesis 041 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
            if 'm' in locals():r['diagnostics']=m.rows("SELECT * FROM events WHERE kind IN ('evolution_invalid','model_error') ORDER BY id DESC LIMIT 6")
    r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==7 and not r['summary']['ERROR'];tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(dest);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
